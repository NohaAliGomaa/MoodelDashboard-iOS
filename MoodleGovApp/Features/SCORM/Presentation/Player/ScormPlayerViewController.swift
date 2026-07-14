import UIKit
import WebKit
import SwiftUI

/// Native SCORM player for both online and offline Enter/Preview flows.
///
/// Important behavior:
/// - Injects SCORM 1.2 and SCORM 2004 APIs at document start in every frame.
/// - Persists incremental LMSSetValue updates.
/// - Maintains a complete in-memory snapshot for the whole active session.
/// - Serializes saves so an older partial save cannot overwrite the final save.
/// - Before final dismissal, commits and dumps the runtime state from the WebView,
///   awaits persistence, and only then detaches the player.
final class ScormPlayerViewController: UIViewController, WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler {

    private let session: ScormNativeSession
    private let onSave: (_ scoid: Int, _ attempt: Int, _ tracks: [String: String]) async -> Void

    private var webView: WKWebView!

    /// Values received since the last commit-like bridge message.
    private var pendingTracks: [String: String] = [:]

    /// Complete latest state for the active session. This is never cleared while
    /// the player is active, even when dirty/pending values are committed.
    private var latestTracks: [String: String]

    /// Protects the final close flow from viewWillDisappear + SwiftUI dismantle
    /// + page lifecycle events triggering competing final saves.
    private var isClosing = false

    /// Tail of the serialized save chain. Every save waits for the previous one.
    private var saveTail: Task<Void, Never>?

    private var fullScreenContainer: UIViewController?
    private var fullScreenButton: UIButton!

    /// Prevents repeated navigation failures from starting multiple local fallbacks.
    private var didAttemptOfflineFallback = false

    /// Tracks the URL currently requested by the player for diagnostics/fallback.
    private var lastRequestedURL: URL?

    var onWillDismiss: (() -> Void)?

    override var supportedInterfaceOrientations: UIInterfaceOrientationMask {
        fullScreenContainer == nil ? .portrait : .landscape
    }

    override var preferredInterfaceOrientationForPresentation: UIInterfaceOrientation {
        fullScreenContainer == nil ? .portrait : .landscapeRight
    }

    override var shouldAutorotate: Bool { true }

    init(
        session: ScormNativeSession,
        onSave: @escaping (_ scoid: Int, _ attempt: Int, _ tracks: [String: String]) async -> Void
    ) {
        self.session = session
        self.onSave = onSave
        self.latestTracks = session.initialTracks
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .white

        let contentController = WKUserContentController()
        contentController.add(self, name: "scormNative")
        contentController.addUserScript(
            WKUserScript(
                source: makeScormBridgeScript(),
                injectionTime: .atDocumentStart,
                forMainFrameOnly: false
            )
        )

        let config = WKWebViewConfiguration()
        config.userContentController = contentController
        config.preferences.javaScriptEnabled = true
        config.defaultWebpagePreferences.allowsContentJavaScript = true
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        config.allowsAirPlayForMediaPlayback = true
        config.allowsPictureInPictureMediaPlayback = false

        webView = WKWebView(frame: view.bounds, configuration: config)
        webView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.allowsBackForwardNavigationGestures = true
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.scrollView.bounces = true
        webView.scrollView.alwaysBounceVertical = true
        view.addSubview(webView)

        configureFullScreenButton()

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(appWillResignActive),
            name: UIApplication.willResignActiveNotification,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(appWillTerminate),
            name: UIApplication.willTerminateNotification,
            object: nil
        )

        loadScormContent(session.contentURL, reason: "initial")
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
        webView?.configuration.userContentController.removeScriptMessageHandler(forName: "scormNative")
    }


    // MARK: - Content loading / offline fallback

    /// Loads HTTP/localhost URLs normally and file URLs with explicit read access
    /// to the complete extracted package directory. The latter is required for
    /// relative JavaScript, CSS, image, audio, and video resources to work.
    private func loadScormContent(_ url: URL, reason: String) {
        lastRequestedURL = url

        #if DEBUG
        print(
            "🟡 [SCORM native] loading content_url reason=\(reason) " +
            "url=\(url.absoluteString)"
        )
        #endif

        if url.isFileURL {
            let packageDirectory = url.deletingLastPathComponent()
            webView.loadFileURL(
                url,
                allowingReadAccessTo: packageDirectory
            )
        } else {
            webView.load(URLRequest(url: url))
        }
    }

    /// Defensive fallback for a stale/wrong connectivity state. The session
    /// builder should normally supply the local URL while offline, but the log
    /// can report offline=false even when every request fails with -1009.
    private func attemptOfflineFallback(
        from failingURL: URL?,
        error: Error
    ) -> Bool {
        guard !isClosing, !didAttemptOfflineFallback else { return false }

        let nsError = error as NSError
        let recoverableCodes: Set<Int> = [
            NSURLErrorNotConnectedToInternet,
            NSURLErrorCannotConnectToHost,
            NSURLErrorCannotFindHost,
            NSURLErrorNetworkConnectionLost,
            NSURLErrorTimedOut,
            NSURLErrorDNSLookupFailed
        ]

        guard
            nsError.domain == NSURLErrorDomain,
            recoverableCodes.contains(nsError.code)
        else {
            return false
        }

        let sourceURL = failingURL ?? lastRequestedURL ?? session.contentURL
        guard
            let cmid = resolvedCourseModuleID(from: sourceURL),
            let localURL = cachedLocalLaunchURL(cmid: cmid)
        else {
            #if DEBUG
            print(
                "🔴 [SCORM native] OFFLINE FALLBACK unavailable " +
                "source=\(sourceURL.absoluteString) error=\(nsError.code)"
            )
            #endif
            return false
        }

        didAttemptOfflineFallback = true

        #if DEBUG
        print(
            "🟢 [SCORM native] OFFLINE FALLBACK " +
            "cmid=\(cmid) local=\(localURL.path)"
        )
        #endif

        loadScormContent(localURL, reason: "navigation_error_\(nsError.code)")
        return true
    }

    /// Uses the same local player shell generated by OfflineWebContentStore.
    /// The extracted launch file can live in a nested ZIP directory, so checking
    /// only package/index_lms.html here incorrectly rejected valid cached packages.
    private func cachedLocalLaunchURL(cmid: Int) -> URL? {
        let remoteURL = session.remoteContentURLString.flatMap(URL.init(string:))
            ?? lastRequestedURL
            ?? session.contentURL

        return OfflineWebContentStore.shared.cachedScormPlayerURL(
            cmid: cmid,
            remotePlayerURL: remoteURL,
            scoid: session.scoid,
            attempt: session.attempt
        ) ?? OfflineWebContentStore.shared.offlineScormFallbackURL(
            cmid: cmid,
            title: session.title,
            remotePlayerURL: remoteURL,
            scoid: session.scoid,
            attempt: session.attempt
        )
    }

    private func resolvedCourseModuleID(from url: URL) -> Int? {
        if let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
           let value = components.queryItems?
            .first(where: { $0.name.lowercased() == "cmid" })?
            .value,
           let cmid = Int(value) {
            return cmid
        }

        // Supports localhost shell paths such as /scorm_62/player.html and
        // direct cache paths containing /scorm_62/package/index_lms.html.
        let path = url.path
        let pattern = #"scorm_(\d+)"#

        guard
            let regex = try? NSRegularExpression(pattern: pattern),
            let match = regex.firstMatch(
                in: path,
                range: NSRange(path.startIndex..., in: path)
            ),
            let range = Range(match.range(at: 1), in: path)
        else {
            return nil
        }

        return Int(path[range])
    }

    private func showLoadFailure(_ error: Error) {
        let label = UILabel()
        label.numberOfLines = 0
        label.textAlignment = .center
        label.textColor = .secondaryLabel
        label.font = .systemFont(ofSize: 15, weight: .medium)
        label.text = String(
            localized: "The offline SCORM package is not fully available on this device."
        )
        label.frame = view.bounds.insetBy(dx: 24, dy: 24)
        label.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        label.accessibilityIdentifier = "scormOfflineLoadError"

        view.subviews
            .filter { $0.accessibilityIdentifier == "scormOfflineLoadError" }
            .forEach { $0.removeFromSuperview() }

        view.addSubview(label)
        view.bringSubviewToFront(label)
        if let fullScreenButton {
            view.bringSubviewToFront(fullScreenButton)
        }

        #if DEBUG
        print(
            "🔴 [SCORM native] content load failed without local fallback: " +
            error.localizedDescription
        )
        #endif
    }

    // MARK: - JavaScript bridge

    func userContentController(
        _ userContentController: WKUserContentController,
        didReceive message: WKScriptMessage
    ) {
        guard
            message.name == "scormNative",
            let body = message.body as? [String: Any]
        else {
            return
        }

        let type = body["type"] as? String ?? ""
        let tracks = normalizedTracks(from: body["tracks"])
        guard !tracks.isEmpty else { return }

        // Always merge bridge updates into the complete active snapshot first.
        // Even when a partial save is skipped during final closing, these values
        // remain available to the awaited final save.
        for (key, value) in tracks {
            pendingTracks[key] = value
            latestTracks[key] = value
        }

        #if DEBUG
        print(
            "🟣 [SCORM native] JS bridge message " +
            "type=\(type) keys=\(tracks.keys.sorted()) tracks=\(tracks)"
        )
        #endif

        // Once final closing starts, do not enqueue commit/pagehide saves that
        // could compete with the complete final snapshot. Their values are
        // already merged above and will be included in the final save.
        if isClosing {
            #if DEBUG
            print("🟠 [SCORM native] merged bridge message during final close type=\(type)")
            #endif
            return
        }

        switch type {
        case "setValue", "commit", "finish", "pagehide":
            enqueueSave(tracks)

            // pendingTracks is only the current dirty batch. latestTracks remains
            // complete and must never be cleared during the session.
            if type == "commit" || type == "finish" || type == "pagehide" {
                pendingTracks.removeAll()
            }

        case "nativeDump":
            // Already merged into latestTracks. The native final-flush callback
            // performs the awaited save using the returned dump.
            break

        default:
            break
        }
    }

    private func normalizedTracks(from rawValue: Any?) -> [String: String] {
        var result: [String: String] = [:]

        if let dictionary = rawValue as? [String: String] {
            return dictionary
        }

        if let dictionary = rawValue as? [String: Any] {
            for (key, value) in dictionary {
                result[key] = normalizedString(value)
            }
            return result
        }

        if let dictionary = rawValue as? NSDictionary {
            for (rawKey, rawItem) in dictionary {
                result[String(describing: rawKey)] = normalizedString(rawItem)
            }
        }

        return result
    }

    private func normalizedString(_ value: Any) -> String {
        if value is NSNull { return "" }
        if let string = value as? String { return string }
        return String(describing: value)
    }

    // MARK: - Layout / full screen

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        guard fullScreenContainer == nil else { return }
        webView?.frame = view.bounds
        fullScreenButton?.frame = CGRect(
            x: view.bounds.maxX - 58,
            y: view.safeAreaInsets.top + 12,
            width: 44,
            height: 44
        )
    }

    private func configureFullScreenButton() {
        let button = UIButton(type: .system)
        button.tintColor = .white
        button.backgroundColor = UIColor.black.withAlphaComponent(0.34)
        button.layer.cornerRadius = 22
        button.clipsToBounds = true
        button.setImage(
            UIImage(systemName: "arrow.up.left.and.arrow.down.right"),
            for: .normal
        )
        button.addTarget(self, action: #selector(toggleFullScreen), for: .touchUpInside)
        button.accessibilityLabel = String(localized: "Full Screen")
        fullScreenButton = button
        view.addSubview(button)
        view.bringSubviewToFront(button)
    }

    @objc private func toggleFullScreen() {
        if fullScreenContainer == nil {
            enterFullScreen()
        } else {
            exitFullScreen()
        }
    }

    private func enterFullScreen() {
        guard fullScreenContainer == nil else { return }

        let container = LandscapeScormFullScreenController()
        container.modalPresentationStyle = .fullScreen
        container.view.backgroundColor = .black

        webView.removeFromSuperview()
        webView.frame = container.view.bounds
        webView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        container.view.addSubview(webView)

        let closeButton = UIButton(type: .system)
        closeButton.tintColor = .white
        closeButton.backgroundColor = UIColor.black.withAlphaComponent(0.45)
        closeButton.layer.cornerRadius = 22
        closeButton.clipsToBounds = true
        closeButton.setImage(
            UIImage(systemName: "arrow.down.right.and.arrow.up.left"),
            for: .normal
        )
        closeButton.addTarget(self, action: #selector(exitFullScreen), for: .touchUpInside)
        closeButton.accessibilityLabel = String(localized: "Exit Full Screen")
        closeButton.frame = CGRect(
            x: container.view.bounds.maxX - 58,
            y: 20,
            width: 44,
            height: 44
        )
        closeButton.autoresizingMask = [.flexibleLeftMargin, .flexibleBottomMargin]
        container.view.addSubview(closeButton)

        fullScreenContainer = container
        AppOrientationLock.lockLandscape()
        present(container, animated: true) { [weak self] in
            self?.webView.evaluateJavaScript(
                "try{window.dispatchEvent(new Event('resize'));}catch(e){}",
                completionHandler: nil
            )
        }
    }

    @objc private func exitFullScreen() {
        guard let container = fullScreenContainer else { return }
        fullScreenContainer = nil

        webView.removeFromSuperview()
        webView.frame = view.bounds
        webView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.insertSubview(webView, at: 0)
        view.addSubview(fullScreenButton)
        view.bringSubviewToFront(fullScreenButton)
        view.setNeedsLayout()

        container.dismiss(animated: true) { [weak self] in
            AppOrientationLock.lockPortrait()
            self?.webView.evaluateJavaScript(
                "try{window.dispatchEvent(new Event('resize'));}catch(e){}",
                completionHandler: nil
            )
        }
    }

    // MARK: - WKNavigationDelegate / lifecycle

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        #if DEBUG
        webView.evaluateJavaScript("typeof window.API !== 'undefined'") { hasAPI, _ in
            print(
                ((hasAPI as? Bool) == true)
                    ? "🟢 [SCORM native] window.API injected"
                    : "🔴 [SCORM native] window.API missing"
            )
        }
        #endif
    }


    func webView(
        _ webView: WKWebView,
        didFailProvisionalNavigation navigation: WKNavigation!,
        withError error: Error
    ) {
        let failingURL = (error as NSError).userInfo[
            NSURLErrorFailingURLErrorKey
        ] as? URL ?? lastRequestedURL

        guard attemptOfflineFallback(from: failingURL, error: error) else {
            showLoadFailure(error)
            return
        }
    }

    func webView(
        _ webView: WKWebView,
        didFail navigation: WKNavigation!,
        withError error: Error
    ) {
        let failingURL = (error as NSError).userInfo[
            NSURLErrorFailingURLErrorKey
        ] as? URL ?? lastRequestedURL

        guard attemptOfflineFallback(from: failingURL, error: error) else {
            showLoadFailure(error)
            return
        }
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)

        // Moving the same WebView into the landscape full-screen controller also
        // triggers viewWillDisappear. The SCORM session is still active then.
        guard fullScreenContainer == nil else { return }
        commitAndFlushBeforeLeaving(final: true)
    }

    @objc private func appWillResignActive() {
        commitAndFlushBeforeLeaving(final: false)
    }

    @objc private func appWillTerminate() {
        commitAndFlushBeforeLeaving(final: true)
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        commitAndFlushBeforeLeaving(final: false)
    }

    func webView(
        _ webView: WKWebView,
        createWebViewWith configuration: WKWebViewConfiguration,
        for navigationAction: WKNavigationAction,
        windowFeatures: WKWindowFeatures
    ) -> WKWebView? {
        if navigationAction.targetFrame == nil {
            webView.load(navigationAction.request)
        }
        return nil
    }

    // MARK: - Saving

    /// Adds a save to a single serialized chain. This prevents an older partial
    /// save from completing after and overwriting a newer/final snapshot.
    private func enqueueSave(_ tracks: [String: String]) {
        guard !tracks.isEmpty else { return }

        let previousSave = saveTail
        let saveHandler = onSave
        let scoid = session.scoid
        let attempt = session.attempt

        let task = Task {
            if let previousSave {
                await previousSave.value
            }
            await saveHandler(scoid, attempt, tracks)
        }

        saveTail = task
    }

    private func commitAndFlushBeforeLeaving(final: Bool) {
        if final {
            guard !isClosing else {
                #if DEBUG
                print("🟠 [SCORM native] duplicate final close ignored")
                #endif
                return
            }
            isClosing = true
        } else if isClosing {
            // A final close is already collecting and persisting the complete
            // snapshot. Do not start another background flush in parallel.
            return
        }

        let pendingBeforeJS = pendingTracks
        pendingTracks.removeAll()

        #if DEBUG
        print(
            "🟡 [SCORM native] FINAL FLUSH START " +
            "final=\(final) scoid=\(session.scoid) attempt=\(session.attempt)"
        )
        #endif

        // Offline SCORM packages commonly run inside one or more iframes. Commit
        // and collect runtime state from every same-origin frame that has an
        // active injected SCORM API. Untouched frames return an empty dictionary.
        let js = """
        (function() {
          var merged = {};

          function mergeTracks(source) {
            if (!source || typeof source !== 'object') return;
            try {
              Object.keys(source).forEach(function(key) {
                var value = source[key];
                merged[String(key)] = String(value == null ? '' : value);
              });
            } catch (e) {}
          }

          function walkFrame(frameWindow) {
            if (!frameWindow) return;

            var bridgeIsActive = true;
            try {
              if (typeof frameWindow.__scormNativeIsActive === 'function') {
                bridgeIsActive = !!frameWindow.__scormNativeIsActive();
              }
            } catch (e) {}

            if (bridgeIsActive) {
              try {
                if (frameWindow.API && typeof frameWindow.API.LMSCommit === 'function') {
                  frameWindow.API.LMSCommit('');
                }
              } catch (e) {}

              try {
                if (frameWindow.API_1484_11 && typeof frameWindow.API_1484_11.Commit === 'function') {
                  frameWindow.API_1484_11.Commit('');
                }
              } catch (e) {}

              try {
                if (typeof frameWindow.__scormNativeDump === 'function') {
                  mergeTracks(frameWindow.__scormNativeDump());
                }
              } catch (e) {}
            }

            try {
              for (var index = 0; index < frameWindow.frames.length; index++) {
                walkFrame(frameWindow.frames[index]);
              }
            } catch (e) {}
          }

          walkFrame(window);

          merged['cmi.core.exit'] = merged['cmi.core.exit'] || 'suspend';
          merged['cmi.exit'] = merged['cmi.exit'] || 'suspend';
          return merged;
        })();
        """

        guard let webView else {
            finishFlush(
                final: final,
                pendingBeforeJS: pendingBeforeJS,
                jsSnapshot: [:],
                javascriptError: nil
            )
            return
        }

        // Capture self strongly until JavaScript evaluation has returned. During
        // SwiftUI dismantle this keeps the controller alive long enough to finish
        // the required final persistence.
        webView.evaluateJavaScript(js) { [self] result, error in
            let jsSnapshot = normalizedTracks(from: result)
            finishFlush(
                final: final,
                pendingBeforeJS: pendingBeforeJS,
                jsSnapshot: jsSnapshot,
                javascriptError: error
            )
        }
    }

    private func finishFlush(
        final: Bool,
        pendingBeforeJS: [String: String],
        jsSnapshot: [String: String],
        javascriptError: Error?
    ) {
        #if DEBUG
        if let javascriptError {
            print(
                "🔴 [SCORM native] FINAL JS DUMP failed: " +
                javascriptError.localizedDescription
            )
        }
        print("🟡 [SCORM native] FINAL JS DUMP keys=\(jsSnapshot.keys.sorted())")
        #endif

        // Merge all known sources. latestTracks is applied after the frame dump
        // so stale initial values from an untouched frame cannot overwrite newer
        // bridge updates. pendingBeforeJS is applied last for the same reason.
        var finalSnapshot = session.initialTracks

        for (key, value) in jsSnapshot {
            finalSnapshot[key] = value
        }

        for (key, value) in latestTracks {
            finalSnapshot[key] = value
        }

        for (key, value) in pendingBeforeJS {
            finalSnapshot[key] = value
        }

        finalSnapshot["cmi.core.exit"] = "suspend"
        finalSnapshot["cmi.exit"] = "suspend"
        latestTracks = finalSnapshot

        #if DEBUG
        print(
            "🟢 [SCORM native] FINAL MERGED SNAPSHOT " +
            "scoid=\(session.scoid) attempt=\(session.attempt) " +
            "keys=\(finalSnapshot.keys.sorted()) tracks=\(finalSnapshot)"
        )
        #endif

        // Put this full snapshot onto the same serial save chain used by all
        // incremental updates, then await it before detaching the player.
        let previousSave = saveTail
        let saveHandler = onSave
        let scoid = session.scoid
        let attempt = session.attempt

        let fullSnapshotSave = Task {
            if let previousSave {
                await previousSave.value
            }
            await saveHandler(scoid, attempt, finalSnapshot)
        }
        saveTail = fullSnapshotSave

        Task { @MainActor [self] in
            await fullSnapshotSave.value

            #if DEBUG
            print(
                "🟢 [SCORM native] FINAL FLUSH COMPLETED " +
                "scoid=\(session.scoid) attempt=\(session.attempt)"
            )
            #endif

            if final {
                stopMediaPlaybackAndDetach()
                onWillDismiss?()
            }
        }
    }

    func forceCloseFromSwiftUI() {
        // SwiftUI may dismantle the representable without firing the normal back
        // path. Reuse the exact same awaited final save used by viewWillDisappear.
        commitAndFlushBeforeLeaving(final: true)
    }

    private func stopMediaPlaybackAndDetach() {
        let stopJS = """
        (function() {
          try {
            document.querySelectorAll('video,audio').forEach(function(media) {
              try { media.pause(); } catch(e) {}
              try { media.removeAttribute('src'); } catch(e) {}
              try { media.load(); } catch(e) {}
            });
          } catch(e) {}
          try { window.stop(); } catch(e) {}
          return 'stopped';
        })();
        """

        webView?.evaluateJavaScript(stopJS, completionHandler: nil)
        webView?.stopLoading()
        webView?.scrollView.delegate = nil
        webView?.navigationDelegate = nil
        webView?.uiDelegate = nil
        webView?.loadHTMLString("<html><body></body></html>", baseURL: nil)
    }

    // MARK: - Injected SCORM API

    private func makeScormBridgeScript() -> String {
        let jsonData = (
            try? JSONSerialization.data(
                withJSONObject: session.initialTracks,
                options: []
            )
        ) ?? Data("{}".utf8)

        let json = String(data: jsonData, encoding: .utf8) ?? "{}"
        let tracksEnabled = session.canSaveTrack ? "true" : "false"

        return """
        (function() {
          var values = \(json) || {};
          var tracksEnabled = \(tracksEnabled);
          var dirty = {};
          var lastError = '0';
          var didFlushPageHide = false;
          var runtimeWasUsed = false;

          function post(type, tracks) {
            if (!tracksEnabled) return;
            try {
              window.webkit.messageHandlers.scormNative.postMessage({
                type: type,
                tracks: tracks || {}
              });
            } catch(e) {}
          }

          function getValue(k) {
            runtimeWasUsed = true;
            lastError = '0';
            k = String(k || '');
            return Object.prototype.hasOwnProperty.call(values, k)
              ? String(values[k] == null ? '' : values[k])
              : '';
          }

          function setValue(k, v) {
            runtimeWasUsed = true;
            k = String(k || '');
            v = String(v == null ? '' : v);

            if (k) {
              values[k] = v;

              if (tracksEnabled) {
                dirty[k] = v;
                var one = {};
                one[k] = v;
                post('setValue', one);
              }
            }

            lastError = '0';
            return 'true';
          }

          function flush(type) {
            runtimeWasUsed = true;

            if (!tracksEnabled) {
              lastError = '0';
              return 'true';
            }

            values['cmi.core.exit'] = values['cmi.core.exit'] || 'suspend';
            values['cmi.exit'] = values['cmi.exit'] || 'suspend';
            dirty['cmi.core.exit'] = dirty['cmi.core.exit'] || values['cmi.core.exit'];
            dirty['cmi.exit'] = dirty['cmi.exit'] || values['cmi.exit'];

            var snapshot = {};
            for (var key in dirty) {
              if (Object.prototype.hasOwnProperty.call(dirty, key)) {
                snapshot[key] = String(dirty[key] == null ? '' : dirty[key]);
              }
            }

            dirty = {};
            post(type || 'commit', snapshot);
            lastError = '0';
            return 'true';
          }

          function initialize(_) {
            runtimeWasUsed = true;
            didFlushPageHide = false;
            lastError = '0';
            return 'true';
          }

          var API = {
            LMSInitialize: initialize,
            LMSGetValue: getValue,
            LMSSetValue: setValue,
            LMSCommit: function(_) { return flush('commit'); },
            LMSFinish: function(_) {
              values['cmi.core.exit'] = values['cmi.core.exit'] || 'suspend';
              values['cmi.exit'] = values['cmi.exit'] || 'suspend';
              dirty['cmi.core.exit'] = dirty['cmi.core.exit'] || values['cmi.core.exit'];
              dirty['cmi.exit'] = dirty['cmi.exit'] || values['cmi.exit'];
              return flush('finish');
            },
            LMSGetLastError: function() { return lastError; },
            LMSGetErrorString: function(code) {
              return code === '0' ? 'No error' : 'SCORM error';
            },
            LMSGetDiagnostic: function(code) {
              return code === '0' ? 'No error' : 'SCORM diagnostic';
            }
          };

          var API2004 = {
            Initialize: initialize,
            GetValue: API.LMSGetValue,
            SetValue: API.LMSSetValue,
            Commit: API.LMSCommit,
            Terminate: API.LMSFinish,
            GetLastError: API.LMSGetLastError,
            GetErrorString: API.LMSGetErrorString,
            GetDiagnostic: API.LMSGetDiagnostic
          };

          function install(target) {
            try {
              Object.defineProperty(target, 'API', {
                configurable: true,
                enumerable: true,
                get: function() { return API; },
                set: function() { return true; }
              });
            } catch(e) {
              try { target.API = API; } catch(_) {}
            }

            try {
              Object.defineProperty(target, 'API_1484_11', {
                configurable: true,
                enumerable: true,
                get: function() { return API2004; },
                set: function() { return true; }
              });
            } catch(e) {
              try { target.API_1484_11 = API2004; } catch(_) {}
            }
          }

          install(window);
          try {
            if (window.parent && window.parent !== window) {
              install(window.parent);
            }
          } catch(e) {}
          try {
            if (window.top && window.top !== window) {
              install(window.top);
            }
          } catch(e) {}

          var count = 0;
          var timer = setInterval(function() {
            install(window);
            try {
              if (window.parent && window.parent !== window) {
                install(window.parent);
              }
            } catch(e) {}

            if (++count > 80) {
              clearInterval(timer);
            }
          }, 250);

          window.__scormNativeIsActive = function() {
            return runtimeWasUsed || Object.keys(dirty).length > 0;
          };

          window.__scormNativeDump = function() {
            // Because the user script is injected into every frame, ignore frames
            // whose SCORM API was never used. This avoids an untouched iframe's
            // initial values overwriting the active frame's latest runtime data.
            if (!window.__scormNativeIsActive()) {
              return {};
            }

            var snapshot = {};

            try {
              for (var key in values) {
                if (Object.prototype.hasOwnProperty.call(values, key)) {
                  snapshot[key] = String(values[key] == null ? '' : values[key]);
                }
              }

              for (var dirtyKey in dirty) {
                if (Object.prototype.hasOwnProperty.call(dirty, dirtyKey)) {
                  snapshot[dirtyKey] = String(
                    dirty[dirtyKey] == null ? '' : dirty[dirtyKey]
                  );
                }
              }

              snapshot['cmi.core.exit'] =
                snapshot['cmi.core.exit'] || values['cmi.core.exit'] || 'suspend';
              snapshot['cmi.exit'] =
                snapshot['cmi.exit'] || values['cmi.exit'] || 'suspend';
            } catch(e) {
              snapshot['cmi.core.exit'] = 'suspend';
              snapshot['cmi.exit'] = 'suspend';
            }

            post('nativeDump', snapshot);
            return snapshot;
          };

          function flushPageHideOnce() {
            if (didFlushPageHide) return;
            didFlushPageHide = true;

            try {
              flush('pagehide');
            } catch(e) {}
          }

          window.addEventListener('pagehide', flushPageHideOnce);
          window.addEventListener('beforeunload', flushPageHideOnce);
        })();
        """
    }
}
