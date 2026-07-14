import Foundation
import Combine

enum ScormLaunchMode {
    case enter
    case preview
}

@MainActor
public final class ScormEntryViewModel: ObservableObject {

    @Published private(set) var isLoading: Bool = false
    @Published private(set) var nativeSession: ScormNativeSession?
    @Published private(set) var errorMessage: String?
    @Published var contentURLToOpen: URL?

    /// True when `nativeSession` came from the on-device offline cache
    /// rather than a live server response — drive a "showing your saved
    /// progress" indicator in the UI with this.
    var isShowingOfflineProgress: Bool { nativeSession?.servedFromCache ?? false }

    private let repository: ScormRepositoryProtocol
    private let cmid: Int
    private let courseId: Int?
    private let connectivity: ConnectivityMonitor
    private var lastFallbackContentURL: String?

    init(repository: ScormRepositoryProtocol, cmid: Int, courseId: Int? = nil, connectivity: ConnectivityMonitor = .shared) {
        self.repository = repository
        self.cmid = cmid
        self.courseId = courseId
        self.connectivity = connectivity

        // If the learner opened this lesson while offline (showing cached
        // progress) and connectivity comes back while they're still on the
        // screen, quietly refresh from the server so any queued saves sync
        // and the freshest state is reflected without the learner having
        // to leave and reopen the lesson.
        connectivity.addBecameOnlineListener { [weak self] in
            Task { @MainActor in
                guard let self, self.isShowingOfflineProgress else { return }
                await self.prepare(fallbackContentURL: self.lastFallbackContentURL)
            }
        }
    }

    func prepare(fallbackContentURL: String?) async {
        lastFallbackContentURL = fallbackContentURL
        isLoading = true
        errorMessage = nil
        switch await repository.prepareNativeSession(cmid: cmid, courseId: courseId, fallbackContentURL: fallbackContentURL) {
        case .success(let session):
            nativeSession = session
            contentURLToOpen = nil
            isLoading = false
        case .failure(let message):
            errorMessage = message
            isLoading = false
        }
    }

    func playerSession(startNewAttempt: Bool) -> ScormNativeSession? {
        guard var session = nativeSession else { return nil }
        guard startNewAttempt else { return session }

        let nextAttempt = max(session.attempt + 1, session.attemptsMade + 1, 1)
        guard session.canStartNewAttempt else { return session }
        
        // For offline sessions (served from cache), use the cached contentURL directly with new attempt
        // For online sessions, decorate the remote URL with the new attempt
        let baseURLString: String
        if session.servedFromCache {
            // Offline: use the cached local contentURL (already points to local player.html or similar)
            let raw = session.contentURL.absoluteString
            baseURLString = raw
        } else {
            // Online: use the remote URL so server knows about the new attempt
            baseURLString = session.remoteContentURLString ?? session.contentURL.absoluteString
        }
        
        guard let newURL = Self.decorate(urlString: baseURLString, scoid: session.scoid, attempt: nextAttempt) else { return session }

        var newSession = ScormNativeSession(contentURL: newURL, scormId: session.scormId, scoid: session.scoid, attempt: nextAttempt, initialTracks: [:])
        newSession.title = session.title
        newSession.attemptsMade = session.attemptsMade
        newSession.maxAttempts = session.maxAttempts
        newSession.maxGrade = session.maxGrade
        newSession.gradingMethod = session.gradingMethod
        newSession.canSaveTrack = session.canSaveTrack
        newSession.canViewScores = session.canViewScores
        newSession.canPreview = session.canPreview
        newSession.canStartNewAttempt = session.canStartNewAttempt
        newSession.remoteContentURLString = baseURLString
        newSession.packageURLString = session.packageURLString
        newSession.servedFromCache = session.servedFromCache
        newSession.scormLaunchHTMLURLString = session.scormLaunchHTMLURLString
        newSession.scormLaunchFilename = session.scormLaunchFilename
        newSession.scormContentBaseURLString = session.scormContentBaseURLString
        return newSession
    }

    private static func decorate(urlString: String, scoid: Int, attempt: Int) -> URL? {
        guard var components = URLComponents(string: urlString) else { return URL(string: urlString) }
        var items = components.queryItems ?? []
        func upsert(_ name: String, _ value: String) {
            if let index = items.firstIndex(where: { $0.name == name }) {
                items[index] = URLQueryItem(name: name, value: value)
            } else {
                items.append(URLQueryItem(name: name, value: value))
            }
        }
        upsert("scoid", String(scoid))
        upsert("attempt", String(max(1, attempt)))
        components.queryItems = items
        return components.url
    }

    func saveTracks(scoid: Int, attempt: Int, tracks: [String: String]) async {
        switch await repository.saveNativeTracks(cmid: cmid, scoid: scoid, attempt: attempt, tracks: tracks) {
        case .success:
            break
        case .failure(let message):
            errorMessage = message
        }
    }

    /// Save tracks only when the device is currently online.
    /// This helper is used for flows (like the Enter/Preview buttons)
    /// that should NOT enqueue an offline save marker when the device
    /// is offline. Regular player writes should still call `saveTracks`.
    func saveTracksIfOnline(scoid: Int, attempt: Int, tracks: [String: String]) async {
        guard connectivity.isOnline else { return }
        await saveTracks(scoid: scoid, attempt: attempt, tracks: tracks)
    }

    @discardableResult
    func allocateLocalAttemptIfNeeded(session: ScormNativeSession, mode: ScormLaunchMode) async -> ScormNativeSession? {
        switch await repository.allocateLocalAttempt(cmid: cmid, session: session) {
        case .success(let updated):
            nativeSession = updated
            return updated
        case .failure(let message):
            errorMessage = message
            return nil
        }
    }

    func onReturnedFromPlayer(fallbackContentURL: String?) {
        Task { await prepare(fallbackContentURL: fallbackContentURL) }
    }
}
