// AppSession.swift

import Foundation
import Combine

@MainActor
public final class AppSession: ObservableObject {

    @Published private(set) var currentUser: User?
    @Published var isLoggedIn: Bool

    // Surfaced so any screen can show "You're offline" /
    // "3 changes waiting to sync" without reaching into AppDependencies or
    // RealAPIService directly. Updated by refreshOfflineStatus(), which a
    // root view should call on scenePhase becoming .active, and which this
    // class also calls itself after any connectivity change or sync attempt.
    @Published private(set) var isOffline: Bool = false
    @Published private(set) var pendingSyncCount: Int = 0

    /// True when there are queued writes, the device has *some*
    /// connectivity, but it's cellular (not Wi-Fi) and the user has
    /// restricted automatic sync to Wi-Fi only (see SyncPreferences). The
    /// offline banner uses this to show "Waiting for Wi-Fi" with a manual
    /// "Sync now anyway" override.
    @Published private(set) var isWaitingForWifi: Bool = false

    private let authRepository: AuthRepositoryProtocol
    private let keychain: KeychainManager
    private let connectivity: ConnectivityMonitor
    private let apiService: APIServiceProtocol?
    private let syncPreferences: SyncPreferences

    /// Mirrors the reference Moodle app's automatic sync, which runs
    /// regularly (every 10 minutes) in addition to syncing immediately on
    /// reconnect.
    private var autoSyncTimer: Timer?

    init(
        authRepository: AuthRepositoryProtocol,
        keychain: KeychainManager = .shared,
        connectivity: ConnectivityMonitor = .shared,
        apiService: APIServiceProtocol? = nil,
        syncPreferences: SyncPreferences = .shared
    ) {
        self.authRepository = authRepository
        self.keychain = keychain
        self.connectivity = connectivity
        self.apiService = apiService
        self.syncPreferences = syncPreferences
        self.isLoggedIn = keychain.isLoggedIn
        self.isOffline = !connectivity.isOnline

        // Keep isOffline in sync as connectivity changes, and trigger an
        // immediate sync attempt the moment we come back online — unless
        // "Wi-Fi only sync" is on and we're back online via cellular, in
        // which case we just refresh the badges so the banner can show
        // "waiting for Wi-Fi".
        self.connectivity.addStatusChangeListener { [weak self] isOnline in
            guard let self else { return }
            Task { @MainActor in
                self.isOffline = !isOnline
                guard isOnline else {
                    self.refreshOfflineStatus()
                    return
                }

                if self.canAutoSyncNow {
                    await self.syncPendingWrites()
                } else {
                    self.refreshOfflineStatus()
                }
            }
        }

        startAutomaticSyncTimer()
    }

    deinit {
        autoSyncTimer?.invalidate()
    }

    public var isAuthenticated: Bool { authRepository.isLoggedIn }

    /// Whether an automatic (non-user-initiated) sync is currently allowed:
    /// online, and either unrestricted or actually on Wi-Fi.
    private var canAutoSyncNow: Bool {
        connectivity.isOnline && (!syncPreferences.syncOnWifiOnly || connectivity.isOnWifi)
    }

    private func startAutomaticSyncTimer() {
        autoSyncTimer = Timer.scheduledTimer(withTimeInterval: 600, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                if self.canAutoSyncNow {
                    await self.syncPendingWrites()
                } else {
                    self.refreshOfflineStatus()
                }
            }
        }
    }

    /// This deployment authenticates by username lookup only (see
    /// RealAPIService.login). There is no password exchange against Moodle —
    /// the app uses a single persistent webservice token issued by the admin.
    func login(username: String, password: String) async -> AppResult<User> {
        let result = await authRepository.login(username: username, password: password)
        if case .success(let user) = result {
            self.currentUser = user
            self.isLoggedIn = true
            keychain.saveUserId(user.id)
        }
        return result
    }

    public func logout() async {
        _ = await authRepository.logout()
        keychain.clearAll()
        self.currentUser = nil
        self.isLoggedIn = false
        self.pendingSyncCount = 0
        self.isWaitingForWifi = false
    }

    /// Refreshes the offline / pending-sync / waiting-for-Wi-Fi badges.
    /// Call from a root view on `scenePhase` becoming `.active`, after
    /// toggling the "Wi-Fi only sync" setting, or after any action that
    /// might have queued a write.
    func refreshOfflineStatus() {
        isOffline = !connectivity.isOnline
        pendingSyncCount = apiService?.pendingSyncCount ?? 0
        isWaitingForWifi = !isOffline
            && pendingSyncCount > 0
            && syncPreferences.syncOnWifiOnly
            && !connectivity.isOnWifi
    }

    /// Explicitly asks the API layer to replay any queued writes (e.g. a
    /// "Sync now" button). Safe to call even when already online with an
    /// empty queue.
    ///
    /// - Parameter force: when `true`, bypasses the "Wi-Fi only sync"
    ///   restriction for this one attempt (used by the banner's "Sync now
    ///   anyway" action). The restriction otherwise only governs
    ///   *automatic* syncing on reconnect / the periodic timer.
    @discardableResult
    func syncPendingWrites(force: Bool = false) async -> Int {
        guard let apiService else { return 0 }
        guard force || canAutoSyncNow else {
            refreshOfflineStatus()
            return 0
        }
        let flushed = await apiService.flushPendingWrites()
        refreshOfflineStatus()
        return flushed
    }
}
