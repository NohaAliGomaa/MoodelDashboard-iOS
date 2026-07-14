import Foundation
#if canImport(ZIPFoundation)
import ZIPFoundation
#endif
#if canImport(CryptoKit)
import CryptoKit
#endif

/// Caches WebView URLs and exposes them through OfflineHTMLServer.
///
/// Important limitation: SCORM/forum/activity URLs are not direct videos. They
/// are HTML + JavaScript pages. Offline playback therefore still uses WebView,
/// but this store makes the offline state look like the app video player instead
/// of leaving WKWebView on a white/black failed-load screen.
final class OfflineWebContentStore {
    static let shared = OfflineWebContentStore()

    private let server = OfflineHTMLServer.shared
    private let fileManager = FileManager.default

    private init() {}

    // MARK: - Generic activity/forum pages

    func cachedActivityURL(remoteURL: URL) -> URL? {
        let file = activityFolder(remoteURL: remoteURL).appendingPathComponent("index.html")
        guard fileManager.fileExists(atPath: file.path) else { return nil }
        return server.localURL(for: file)
    }

    func offlineActivityFallbackURL(remoteURL: URL, title: String? = nil) -> URL? {
        let folder = activityFolder(remoteURL: remoteURL)
        try? fileManager.createDirectory(at: folder, withIntermediateDirectories: true)
        let file = folder.appendingPathComponent("offline.html")
        if !fileManager.fileExists(atPath: file.path) {
            let page = makeOfflinePlayerPage(
                title: title ?? "Offline activity",
                subtitle: "This activity needs an internet connection the first time it opens.",
                details: remoteURL.absoluteString,
                icon: "▶"
            )
            try? Data(page.utf8).write(to: file, options: .atomic)
        }
        return server.localURL(for: file)
    }

    func cacheActivity(remoteURL: URL) async {
        guard ConnectivityMonitor.shared.isOnline else { return }
        guard let (data, response) = try? await URLSession.shared.data(from: remoteURL), !data.isEmpty else { return }
        let mime = (response as? HTTPURLResponse)?.value(forHTTPHeaderField: "Content-Type")?.lowercased() ?? ""
        let folder = activityFolder(remoteURL: remoteURL)
        try? fileManager.createDirectory(at: folder, withIntermediateDirectories: true)

        if mime.contains("text/html") || mime.contains("application/xhtml") || looksLikeHTML(data) {
            let html = String(data: data, encoding: .utf8) ?? String(decoding: data, as: UTF8.self)
            let prepared = injectBaseTagIfNeeded(html: html, baseURL: remoteURL)
            try? Data(prepared.utf8).write(to: folder.appendingPathComponent("index.html"), options: .atomic)
        } else {
            // For non-HTML protected responses, keep a friendly offline page
            // rather than showing a blank WebView.
            let page = makeOfflinePlayerPage(
                title: "Offline activity",
                subtitle: "This activity was saved, but its protected content must be opened online.",
                details: remoteURL.absoluteString,
                icon: "▶"
            )
            try? Data(page.utf8).write(to: folder.appendingPathComponent("index.html"), options: .atomic)
        }

        try? Data(remoteURL.absoluteString.utf8).write(to: folder.appendingPathComponent("remote.url"), options: .atomic)
    }

    // MARK: - SCORM


    func cacheScormMediaFiles(cmid: Int, title: String?, remotePlayerURL: URL?, mediaFiles: [LessonMediaFile], scoLaunchPath: String? = nil, scormContentBaseURLString: String? = nil, scoid: Int = 0, attempt: Int = 0) async {
        let folder = scormFolder(cmid: cmid)
        let packageDir = folder.appendingPathComponent("package", isDirectory: true)
        try? fileManager.createDirectory(at: packageDir, withIntermediateDirectories: true)

        await withTaskGroup(of: Void.self) { group in
            for file in mediaFiles {
                guard let urlText = file.url, let url = URL(string: urlText) else { continue }
                let relativePath = relativeScormAssetPath(from: url, fallbackFilename: file.filename, contentBaseURLString: scormContentBaseURLString)
                let destination = packageDir.appendingPathComponent(relativePath)
                if fileManager.fileExists(atPath: destination.path) { continue }
                group.addTask { [fileManager] in
                    guard ConnectivityMonitor.shared.isOnline else { return }
                    #if DEBUG
                    print("🔵 [OfflineWebContentStore] Downloading media file for cmid=\(cmid): \(url.absoluteString) -> \(destination.path)")
                    #endif
                    guard let (temp, response) = try? await URLSession.shared.download(from: url) else {
                        #if DEBUG
                        print("🔴 [OfflineWebContentStore] Download failed (network) for cmid=\(cmid): \(url.absoluteString)")
                        #endif
                        return
                    }
                    if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
                        #if DEBUG
                        print("🔴 [OfflineWebContentStore] HTTP \(http.statusCode) for cmid=\(cmid): \(url.absoluteString)")
                        #endif
                        return
                    }
                    do {
                        try fileManager.createDirectory(at: destination.deletingLastPathComponent(), withIntermediateDirectories: true)
                        try? fileManager.removeItem(at: destination)
                        try fileManager.moveItem(at: temp, to: destination)
                        #if DEBUG
                        print("🟢 [OfflineWebContentStore] Saved media file for cmid=\(cmid): \(destination.path)")
                        #endif
                    } catch {
                        #if DEBUG
                        print("🔴 [OfflineWebContentStore] Failed to move downloaded file for cmid=\(cmid): \(error)")
                        #endif
                    }
                }
            }
        }

        let localLaunch = localScormLaunchFile(cmid: cmid, launchPath: scoLaunchPath)
        #if DEBUG
        if let localLaunch {
            print("🟢 [OfflineWebContentStore] local launch resolved for cmid=\(cmid): \(localLaunch.path)")
        } else {
            print("⚠️ [OfflineWebContentStore] no local launch found for cmid=\(cmid) after mediaFiles download")
            // List package contents for diagnostics
            let files = packageDir.allFiles.map { $0.path }
            print("⚠️ [OfflineWebContentStore] package dir contents for cmid=\(cmid): \(files)")
        }
        #endif
        let page: String
        if let localLaunch, let src = server.localURL(for: localLaunch)?.absoluteString {
            page = makeScormOfflineShell(title: title ?? "SCORM", iframeSource: src)
        } else {
            page = makeOfflinePlayerPage(
                title: title ?? "SCORM",
                subtitle: "SCORM assets were saved, but no local launch HTML file was found. Ask the API to include the package ZIP/packageurl or index_lms.html in media_files.",
                details: "Attempt \(attempt) • SCO \(scoid)",
                icon: "▶"
            )
        }
        try? Data(page.utf8).write(to: folder.appendingPathComponent("player.html"), options: .atomic)
        if let remotePlayerURL {
            try? Data(remotePlayerURL.absoluteString.utf8).write(to: folder.appendingPathComponent("remote_player.url"), options: .atomic)
        }
    }

    func cachedScormPlayerURL(cmid: Int, remotePlayerURL: URL, scoid: Int, attempt: Int) -> URL? {
        let file = scormFolder(cmid: cmid).appendingPathComponent("player.html")
        guard fileManager.fileExists(atPath: file.path) else { return nil }
        return server.localURL(for: file)
    }

    func offlineScormFallbackURL(cmid: Int, title: String?, remotePlayerURL: URL, scoid: Int, attempt: Int) -> URL? {
        let folder = scormFolder(cmid: cmid)
        try? fileManager.createDirectory(at: folder, withIntermediateDirectories: true)
        let file = folder.appendingPathComponent("player.html")
        if !fileManager.fileExists(atPath: file.path) {
            let page = makeOfflinePlayerPage(
                title: title ?? "SCORM",
                subtitle: "SCORM content must be opened online once before it can play offline.",
                details: "Attempt \(attempt) • SCO \(scoid)",
                icon: "▶"
            )
            try? Data(page.utf8).write(to: file, options: .atomic)
            try? Data(remotePlayerURL.absoluteString.utf8).write(to: folder.appendingPathComponent("remote_player.url"), options: .atomic)
        }
        return server.localURL(for: file)
    }

    func cacheScormPlayerShell(cmid: Int, title: String?, remotePlayerURL: URL, packageURL: URL?, scormLaunchHTMLURL: URL?, scormLaunchFilename: String?, scormContentBaseURL: URL?, scoLaunchPath: String?, scoid: Int, attempt: Int) async {
        let folder = scormFolder(cmid: cmid)
        try? fileManager.createDirectory(at: folder, withIntermediateDirectories: true)

        if let packageURL {
            #if DEBUG
            print("🔵 [OfflineWebContentStore] cacheScormPlayerShell: will fetch package.zip for cmid=\(cmid): \(packageURL.absoluteString)")
            #endif
            await downloadPackageZipIfNeeded(packageURL: packageURL, cmid: cmid)
        }

        if let scormLaunchHTMLURL {
            #if DEBUG
            print("🔵 [OfflineWebContentStore] cacheScormPlayerShell: will fetch launch HTML for cmid=\(cmid): \(scormLaunchHTMLURL.absoluteString)")
            #endif
            await downloadLaunchHTMLIfNeeded(launchHTMLURL: scormLaunchHTMLURL, launchFilename: scormLaunchFilename ?? scoLaunchPath, scormContentBaseURL: scormContentBaseURL, cmid: cmid)
        }

        let localLaunch = localScormLaunchFile(cmid: cmid, launchPath: scormLaunchFilename ?? scoLaunchPath)
        let page: String
        if let localLaunch, let src = server.localURL(for: localLaunch)?.absoluteString {
            page = makeScormOfflineShell(title: title ?? "SCORM", iframeSource: src)
        } else {
            // We may have the package zip but cannot execute the remote Moodle
            // scorm_player.php while offline. Show a video-like player state
            // instead of a black WKWebView.
            page = makeOfflinePlayerPage(
                title: title ?? "SCORM",
                subtitle: "Saved SCORM player shell. Open once online to refresh package assets and progress.",
                details: "Attempt \(attempt) • SCO \(scoid)",
                icon: "▶"
            )
        }

        try? Data(page.utf8).write(to: folder.appendingPathComponent("player.html"), options: .atomic)
        try? Data(remotePlayerURL.absoluteString.utf8).write(to: folder.appendingPathComponent("remote_player.url"), options: .atomic)
    }

    private func downloadLaunchHTMLIfNeeded(launchHTMLURL: URL, launchFilename: String?, scormContentBaseURL: URL?, cmid: Int) async {
        let packageDir = scormFolder(cmid: cmid).appendingPathComponent("package", isDirectory: true)
        try? fileManager.createDirectory(at: packageDir, withIntermediateDirectories: true)
        let filename = launchFilename?.nilIfEmptyForOffline ?? launchHTMLURL.lastPathComponent.nilIfEmptyForOffline ?? "index_lms.html"
        let destination = packageDir.appendingPathComponent(filename)

        #if DEBUG
        print("🔵 [OfflineWebContentStore] downloadLaunchHTMLIfNeeded: fetching \(launchHTMLURL.absoluteString) for cmid=\(cmid)")
        #endif
        guard ConnectivityMonitor.shared.isOnline else { return }
        guard let (data, response) = try? await URLSession.shared.data(from: launchHTMLURL), !data.isEmpty else {
            #if DEBUG
            print("🔴 [OfflineWebContentStore] downloadLaunchHTMLIfNeeded: failed to fetch launch HTML for cmid=\(cmid): \(launchHTMLURL.absoluteString)")
            #endif
            return
        }
        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            #if DEBUG
            print("🔴 [OfflineWebContentStore] downloadLaunchHTMLIfNeeded: HTTP \(http.statusCode) for cmid=\(cmid) url=\(launchHTMLURL.absoluteString)")
            #endif
            return
        }
        let html = String(data: data, encoding: .utf8) ?? String(decoding: data, as: UTF8.self)
        let localBase = server.localURL(for: packageDir)?.absoluteString ?? scormContentBaseURL?.absoluteString ?? launchHTMLURL.deletingLastPathComponent().absoluteString
        let prepared = injectOrReplaceBaseTag(html: html, baseURLString: localBase.hasSuffix("/") ? localBase : localBase + "/")
        do {
            try Data(prepared.utf8).write(to: destination, options: .atomic)
            #if DEBUG
            print("🟢 [OfflineWebContentStore] downloadLaunchHTMLIfNeeded: wrote launch HTML for cmid=\(cmid) to \(destination.path)")
            #endif
        } catch {
            #if DEBUG
            print("🔴 [OfflineWebContentStore] downloadLaunchHTMLIfNeeded: failed writing launch HTML for cmid=\(cmid): \(error)")
            #endif
        }
    }

    private func downloadPackageZipIfNeeded(packageURL: URL, cmid: Int) async {
        let folder = scormFolder(cmid: cmid)
        try? fileManager.createDirectory(at: folder, withIntermediateDirectories: true)
        let zip = folder.appendingPathComponent("package.zip")
        let extractDir = folder.appendingPathComponent("package", isDirectory: true)

        // Do not trust an old package.zip blindly. The previous build could save
        // an HTML/login/error response as package.zip, then ZIPFoundation fails
        // with missingEndOfCentralDirectoryRecord forever because the app keeps
        // reusing that broken file. Validate it first and force a fresh download
        // when it is not a real ZIP.
        if fileManager.fileExists(atPath: zip.path), !isProbablyZipFile(zip) {
            #if DEBUG
            print("🟠 [OfflineWebContentStore] downloadPackageZipIfNeeded: existing package.zip is invalid, deleting for cmid=\(cmid): \(zip.path)")
            #endif
            try? fileManager.removeItem(at: zip)
        }

        if !fileManager.fileExists(atPath: zip.path) {
            #if DEBUG
            print("🔵 [OfflineWebContentStore] downloadPackageZipIfNeeded: downloading package.zip for cmid=\(cmid) from \(packageURL.absoluteString)")
            #endif
            guard ConnectivityMonitor.shared.isOnline else { return }
            guard let (temp, response) = try? await URLSession.shared.download(from: packageURL) else {
                #if DEBUG
                print("🔴 [OfflineWebContentStore] downloadPackageZipIfNeeded: download failed for cmid=\(cmid)")
                #endif
                return
            }
            if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
                #if DEBUG
                print("🔴 [OfflineWebContentStore] downloadPackageZipIfNeeded: HTTP \(http.statusCode) for cmid=\(cmid) url=\(packageURL.absoluteString)")
                #endif
                try? fileManager.removeItem(at: temp)
                return
            }
            guard isProbablyZipFile(temp) else {
                #if DEBUG
                let preview = (try? Data(contentsOf: temp, options: .mappedIfSafe).prefix(120)).flatMap { String(data: Data($0), encoding: .utf8) } ?? ""
                print("🔴 [OfflineWebContentStore] downloadPackageZipIfNeeded: downloaded file is not ZIP for cmid=\(cmid). preview=\(preview)")
                #endif
                try? fileManager.removeItem(at: temp)
                return
            }
            try? fileManager.removeItem(at: zip)
            do {
                try fileManager.moveItem(at: temp, to: zip)
                #if DEBUG
                print("🟢 [OfflineWebContentStore] downloadPackageZipIfNeeded: saved package.zip for cmid=\(cmid) to \(zip.path)")
                #endif
            } catch {
                #if DEBUG
                print("🔴 [OfflineWebContentStore] downloadPackageZipIfNeeded: failed to move zip for cmid=\(cmid): \(error)")
                #endif
            }
        } else {
            #if DEBUG
            print("ℹ️ [OfflineWebContentStore] downloadPackageZipIfNeeded: valid package.zip already exists for cmid=\(cmid) at \(zip.path)")
            #endif
        }

        // Same idea as the working Android project:
        // download the SCORM zip, extract it under app storage, then load the
        // package launch HTML locally through OfflineHTMLServer. Caching only
        // scorm_player.php is not enough; offline must run the package files.
        await extractScormPackageIfNeeded(zip: zip, extractDir: extractDir)
    }

    private func extractScormPackageIfNeeded(zip: URL, extractDir: URL) async {
        guard fileManager.fileExists(atPath: zip.path), isProbablyZipFile(zip) else { return }
        if fileManager.fileExists(atPath: extractDir.path),
           fileManager.fileExists(atPath: extractDir.appendingPathComponent(".extracted").path),
           localScormLaunchFileInPackageDir(extractDir, launchPath: nil) != nil {
            return
        }

        // Never delete the current working package until the new extraction is
        // confirmed. The old code removed /package first; if unzip then failed,
        // offline WebView was left with no index_lms.html and showed black/error.
        let tempExtractDir = extractDir.deletingLastPathComponent().appendingPathComponent("package_unzipping_\(UUID().uuidString)", isDirectory: true)
        try? fileManager.removeItem(at: tempExtractDir)
        try? fileManager.createDirectory(at: tempExtractDir, withIntermediateDirectories: true)

        #if canImport(ZIPFoundation)
        do {
            #if DEBUG
            print("🔵 [OfflineWebContentStore] extractScormPackageIfNeeded: extracting zip \(zip.path) -> \(tempExtractDir.path)")
            #endif
            try fileManager.unzipItem(at: zip, to: tempExtractDir)
            guard localScormLaunchFileInPackageDir(tempExtractDir, launchPath: nil) != nil else {
                #if DEBUG
                let files = tempExtractDir.allFiles.map { $0.path }
                print("🔴 [OfflineWebContentStore] extractScormPackageIfNeeded: extracted ZIP has no launch HTML. files=\(files)")
                #endif
                try? fileManager.removeItem(at: tempExtractDir)
                return
            }
            try? Data("ok".utf8).write(to: tempExtractDir.appendingPathComponent(".extracted"), options: .atomic)
            try? fileManager.removeItem(at: extractDir)
            try fileManager.moveItem(at: tempExtractDir, to: extractDir)
            #if DEBUG
            let files = extractDir.allFiles.map { $0.path }
            print("🟢 [OfflineWebContentStore] extractScormPackageIfNeeded: extracted files for zip=\(zip.path): \(files)")
            #endif
        } catch {
            #if DEBUG
            print("🔴 [OfflineWebContentStore] extractScormPackageIfNeeded: extraction failed for zip=\(zip.path): \(error)")
            #endif
            try? fileManager.removeItem(at: tempExtractDir)
            // Keep any previously downloaded media_files / launch HTML in extractDir.
            // Delete only the bad zip so the next online pass can download it again.
            try? fileManager.removeItem(at: zip)
        }
        #else
        // Add ZIPFoundation to the iOS target to enable real offline SCORM
        // extraction. Without extracting the Moodle package zip, WebView has
        // no local index_lms.html/assets to load and will show black/blank.
        #endif
    }



    private func isProbablyZipFile(_ url: URL) -> Bool {
        guard let handle = try? FileHandle(forReadingFrom: url) else { return false }
        defer { try? handle.close() }
        let header = handle.readData(ofLength: 4)
        guard header.count == 4 else { return false }
        let bytes = [UInt8](header)
        // ZIP local file header, empty archive, or spanned archive signatures.
        return bytes == [0x50, 0x4B, 0x03, 0x04] || bytes == [0x50, 0x4B, 0x05, 0x06] || bytes == [0x50, 0x4B, 0x07, 0x08]
    }

    private func localScormLaunchFileInPackageDir(_ packageDir: URL, launchPath: String?) -> URL? {
        guard fileManager.fileExists(atPath: packageDir.path) else { return nil }

        let cleanedLaunch = launchPath?
            .components(separatedBy: "?").first?
            .components(separatedBy: "#").first?
            .trimmingCharacters(in: CharacterSet(charactersIn: "/ ")) ?? ""

        if !cleanedLaunch.isEmpty {
            let direct = packageDir.appendingPathComponent(cleanedLaunch)
            if fileManager.fileExists(atPath: direct.path) { return direct }

            let launchName = URL(fileURLWithPath: cleanedLaunch).lastPathComponent.lowercased()
            if let byName = packageDir.allFiles.first(where: { $0.lastPathComponent.lowercased() == launchName }) {
                return byName
            }
        }

        if let indexLms = packageDir.allFiles.first(where: { $0.lastPathComponent.lowercased() == "index_lms.html" }) { return indexLms }
        if let index = packageDir.allFiles.first(where: { $0.lastPathComponent.lowercased() == "index.html" }) { return index }
        return packageDir.allFiles.first(where: { ["html", "htm"].contains($0.pathExtension.lowercased()) })
    }

    private func relativeScormAssetPath(from url: URL, fallbackFilename: String?, contentBaseURLString: String? = nil) -> String {
        if let contentBaseURLString, let base = URL(string: contentBaseURLString) {
            let absolute = url.absoluteString
            let baseText = base.absoluteString.hasSuffix("/") ? base.absoluteString : base.absoluteString + "/"
            if absolute.hasPrefix(baseText) {
                let suffix = String(absolute.dropFirst(baseText.count)).components(separatedBy: "?").first ?? ""
                if !suffix.isEmpty { return suffix.removingPercentEncoding ?? suffix }
            }
        }

        let path = url.path
        if let range = path.range(of: "/mod_scorm/content/", options: .caseInsensitive) {
            let afterContent = String(path[range.upperBound...])
            let pieces = afterContent.split(separator: "/", omittingEmptySubsequences: true)
            if pieces.count >= 2 {
                let suffix = pieces.dropFirst().joined(separator: "/")
                if !suffix.isEmpty { return suffix.removingPercentEncoding ?? suffix }
            }
        }
        if let range = path.range(of: "/content/", options: .caseInsensitive) {
            let afterContent = String(path[range.upperBound...])
            let pieces = afterContent.split(separator: "/", omittingEmptySubsequences: true)
            if pieces.count >= 2 {
                let suffix = pieces.dropFirst().joined(separator: "/")
                if !suffix.isEmpty { return suffix.removingPercentEncoding ?? suffix }
            }
        }
        return fallbackFilename?.nilIfEmptyForOffline ?? url.lastPathComponent
    }

    private func localScormLaunchFile(cmid: Int, launchPath: String?) -> URL? {
        let packageDir = scormFolder(cmid: cmid).appendingPathComponent("package", isDirectory: true)
        return localScormLaunchFileInPackageDir(packageDir, launchPath: launchPath)
    }

    private func makeScormOfflineShell(title: String, iframeSource: String) -> String {
        """
        <!doctype html>
        <html>
        <head>
          <meta charset="utf-8">
          <meta name="viewport" content="width=device-width,initial-scale=1">
          <title>\(escapeHTML(title))</title>
          <style>html,body{margin:0;padding:0;width:100%;height:100%;overflow:hidden;background:#000}iframe{border:0;width:100%;height:100%;display:block}</style>
          <script>
            (function(){
              // Support multiple attempts offline: include both pathname and query params (attempt number) in the key
              var key='offline_scorm_'+location.pathname+(location.search ? location.search.replace(/[&?]/g,'_') : '');
              var store={};
              try{store=JSON.parse(localStorage.getItem(key)||'{}')||{};}catch(e){store={};}
              function save(){try{localStorage.setItem(key,JSON.stringify(store));}catch(e){}}
              function ok(){return 'true';} function err0(){return '0';} function empty(){return '';}
              function getVal(element){
                if(Object.prototype.hasOwnProperty.call(store,element)){return store[element];}
                switch(element){
                  case 'cmi.core.entry': case 'cmi.entry': return store['cmi.suspend_data']?'resume':'ab-initio';
                  case 'cmi.core.credit': case 'cmi.credit': return 'credit';
                  case 'cmi.core.lesson_mode': case 'cmi.mode': return 'normal';
                  case 'cmi.core.lesson_status': case 'cmi.completion_status': return store['cmi.core.lesson_status']||'not attempted';
                  default: return '';
                }
              }
              function setVal(element,value){ if(element){store[element]=String(value||''); save();} return 'true'; }
              function commit(){save(); return 'true';}
              function init(){bridgeAllFrames(); return 'true';}
              function finish(){commit(); return 'true';}
              window.API={LMSInitialize:init,LMSFinish:finish,LMSGetValue:getVal,LMSSetValue:setVal,LMSCommit:commit,LMSGetLastError:err0,LMSGetErrorString:empty,LMSGetDiagnostic:empty};
              window.API_1484_11={Initialize:init,Terminate:finish,GetValue:getVal,SetValue:setVal,Commit:commit,GetLastError:err0,GetErrorString:empty,GetDiagnostic:empty};
              window.GetAPI=function(){return window.API;}; window.GetAPIHandle=function(){return window.API;};
              function propagateApi(win){try{win.API=window.API;win.API_1484_11=window.API_1484_11;win.GetAPI=window.GetAPI;win.GetAPIHandle=window.GetAPIHandle;for(var i=0;i<(win.frames?win.frames.length:0);i++){propagateApi(win.frames[i]);}}catch(e){}}
              function bridgeAllFrames(){var f=document.getElementById('scormcontent'); if(f&&f.contentWindow){propagateApi(f.contentWindow);}}
              window.addEventListener('load',function(){var f=document.getElementById('scormcontent'); if(f){f.addEventListener('load',bridgeAllFrames);} bridgeAllFrames(); var t=setInterval(bridgeAllFrames,500); setTimeout(function(){clearInterval(t);},120000);});
              window.addEventListener('pagehide',commit);
            })();
          </script>
        </head>
        <body><iframe id="scormcontent" title="\(escapeHTML(title))" src="\(escapeHTML(iframeSource))" allow="autoplay; fullscreen *"></iframe></body>
        </html>
        """
    }

    private func makeOfflinePlayerPage(title: String, subtitle: String, details: String, icon: String) -> String {
        """
        <!doctype html>
        <html lang="en">
        <head>
          <meta charset="utf-8">
          <meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover">
          <title>\(escapeHTML(title))</title>
          <style>
            html,body{margin:0;width:100%;height:100%;background:#000;color:#fff;font-family:-apple-system,BlinkMacSystemFont,"Segoe UI",sans-serif;overflow:hidden}
            .wrap{height:100%;display:flex;align-items:center;justify-content:center;text-align:center;padding:28px;box-sizing:border-box;background:linear-gradient(180deg,#050505,#111)}
            .play{width:96px;height:96px;border-radius:50%;display:flex;align-items:center;justify-content:center;margin:0 auto 22px;background:rgba(255,255,255,.16);border:2px solid rgba(255,255,255,.25);font-size:42px;line-height:1;text-indent:6px}
            h1{font-size:24px;line-height:1.25;margin:0 0 10px;font-weight:800}
            p{margin:0 auto 10px;max-width:560px;color:rgba(255,255,255,.76);font-size:15px;line-height:1.55}
            .details{color:rgba(255,255,255,.45);font-size:12px;word-break:break-word}
          </style>
        </head>
        <body><div class="wrap"><div><div class="play">\(icon)</div><h1>\(escapeHTML(title))</h1><p>\(escapeHTML(subtitle))</p><p class="details">\(escapeHTML(details))</p></div></div></body>
        </html>
        """
    }

    private func injectOrReplaceBaseTag(html: String, baseURLString: String) -> String {
        // If there's an existing <base ...> tag, replace its href; otherwise inject a new one into <head>
        let baseHrefEscaped = escapeHTML(baseURLString)
        let newBaseTag = "<base href=\"\(baseHrefEscaped)\">"

        // Try to replace an existing base tag's href using a regex
        if let regex = try? NSRegularExpression(pattern: "<base[^>]*>", options: [.caseInsensitive]) {
            let range = NSRange(html.startIndex..<html.endIndex, in: html)
            if let match = regex.firstMatch(in: html, options: [], range: range) {
                // Replace the entire base tag with our new one to avoid partial inconsistencies
                if let swiftRange = Range(match.range, in: html) {
                    var copy = html
                    copy.replaceSubrange(swiftRange, with: newBaseTag)
                    return copy
                }
            }
        }

        // No base tag present: inject into <head>, or prepend if no head
        if let headRange = html.range(of: "<head[^>]*>", options: [.regularExpression, .caseInsensitive]) {
            var copy = html
            copy.insert(contentsOf: newBaseTag, at: headRange.upperBound)
            return copy
        }
        return newBaseTag + html
    }

    private func injectBaseTagIfNeeded(html: String, baseURL: URL) -> String {
        guard html.range(of: "<base", options: .caseInsensitive) == nil else { return html }
        let base = "<base href=\"\(escapeHTML(baseURL.absoluteString))\">"
        if let range = html.range(of: "<head[^>]*>", options: [.regularExpression, .caseInsensitive]) {
            var copy = html
            copy.insert(contentsOf: base, at: range.upperBound)
            return copy
        }
        return base + html
    }

    private func looksLikeHTML(_ data: Data) -> Bool {
        let prefix = String(decoding: data.prefix(300), as: UTF8.self).lowercased()
        return prefix.contains("<html") || prefix.contains("<!doctype html")
    }

    private func activityFolder(remoteURL: URL) -> URL {
        folder(for: "activity_\(remoteURL.absoluteString.sha256Hex)")
    }

    private func folder(for name: String) -> URL {
        server.rootDirectory.appendingPathComponent(name, isDirectory: true)
    }

    private func scormFolder(cmid: Int) -> URL {
        folder(for: "scorm_\(cmid)")
    }

    private func escapeHTML(_ value: String) -> String {
        value
            .replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "\"", with: "&quot;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
    }
}

extension String {
    var nilIfEmptyForOffline: String? {
        let value = trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? nil : value
    }

    var sha256Hex: String {
        #if canImport(CryptoKit)
        let digest = CryptoKit.SHA256.hash(data: Data(utf8))
        return digest.map { String(format: "%02x", $0) }.joined()
        #else
        return String(format: "%016x", UInt(bitPattern: hashValue))
        #endif
    }
}


private extension URL {
    var allFiles: [URL] {
        guard let enumerator = FileManager.default.enumerator(at: self, includingPropertiesForKeys: nil) else { return [] }
        return enumerator.compactMap { $0 as? URL }.filter { url in
            var isDir: ObjCBool = false
            return FileManager.default.fileExists(atPath: url.path, isDirectory: &isDir) && !isDir.boolValue
        }
    }
}
