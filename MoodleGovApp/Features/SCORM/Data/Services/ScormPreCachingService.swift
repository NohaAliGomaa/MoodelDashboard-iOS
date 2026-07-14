import Foundation

/// Handles automatic pre-caching of SCORM packages on app startup.
/// Downloads and extracts packages for all available SCORM lessons in the user's courses
/// while online, so they're ready for offline play without needing to open online first.
final class ScormPreCachingService {
    static let shared = ScormPreCachingService()

    private let connectivity: ConnectivityMonitor
    private let scormRepository: ScormRepositoryProtocol
    private let apiService: APIServiceProtocol
    private let offlineStore = OfflineWebContentStore.shared
    
    private var isPreCaching = false
    private var hasCompletedInitialCache = false

    init(
        connectivity: ConnectivityMonitor = .shared,
        scormRepository: ScormRepositoryProtocol? = nil,
        apiService: APIServiceProtocol? = nil
    ) {
        self.connectivity = connectivity
        // Reuse the single app-wide ScormRepository (AppDependencies.shared.scormRepository)
        // instead of building a second, independent instance here. Two separate
        // ScormRepository objects each register their own "became online" listener
        // and keep their own isFlushingPendingTracks lock, so on reconnect both
        // could call flushPendingTracks() at the same time over the same on-disk
        // WriteQueue — racing reads of allItems and duplicate/racing POSTs of the
        // same queued SCORM progress. A single shared instance makes the existing
        // isFlushingPendingTracks guard actually do its job.
        self.scormRepository = scormRepository ?? AppDependencies.shared.scormRepository
        self.apiService = apiService ?? AppDependencies.shared.apiService
    }

    /// Starts pre-caching all SCORM packages if online and not already cached.
    /// Safe to call multiple times — will only run once per session.
    func startIfNeeded() {
        guard connectivity.isOnline, !isPreCaching, !hasCompletedInitialCache else { return }
        guard let token = KeychainManager.shared.getToken(), !token.isNilOrEmpty else { return }

        isPreCaching = true
        Task.detached { [weak self] in
            await self?.preCache()
            self?.isPreCaching = false
            self?.hasCompletedInitialCache = true
        }
    }

    /// Manually trigger a full pre-cache (e.g., when connectivity returns).
    func preCacheNowIfOnline() {
        guard connectivity.isOnline else { return }
        Task.detached { [weak self] in
            await self?.preCache()
        }
    }

    /// Trigger pre-cache for a single SCORM cmid. Returns true on success.
    /// Useful to call from a debug button or when you have a specific cmid to ensure
    /// it was cached during troubleshooting.
    @discardableResult
    func preCache(cmid: Int, courseId: Int? = nil) async -> Bool {
        guard connectivity.isOnline else { return false }
        let result = await scormRepository.prepareNativeSession(cmid: cmid, courseId: courseId, fallbackContentURL: nil)
        #if DEBUG
        switch result {
        case .success(let session):
            if session.servedFromCache {
                print("🟠 [SCORM PreCache] Single cmid=\(cmid) used existing cache because the live request failed")
                return false
            }
            print("🟢 [SCORM PreCache] Single cmid=\(cmid) cached successfully")
            return true
        case .failure(let message):
            print("🔴 [SCORM PreCache] Single cmid=\(cmid) failed: \(message)")
            return false
        }
        #else
        return (result as? ScormResult<ScormNativeSession>) != nil
        #endif
    }

    private func preCache() async {
        #if DEBUG
        print("🔵 [SCORM PreCache] Starting pre-cache for offline access...")
        #endif

        // Practical default behavior:
        // 1) Query the participant dashboard to discover enrolled courses.
        // 2) For each recent/enrolled course, fetch the course overview and
        //    find SCORM activities (cmid). For each SCORM cmid call
        //    scormRepository.prepareNativeSession(...) which already performs
        //    the necessary caching (media files, package zip, launch html).
        // This is intentionally conservative: we limit the number of courses
        // and activities to avoid hammering the server on startup.

        guard connectivity.isOnline else { return }

        let api = apiService

        do {
            // 1) Get enrolled courses (participant dashboard)
            let dashboardResult = await api.getParticipantDashboard(filter: "all")
            guard case .success(let dashboard) = dashboardResult else {
                #if DEBUG
                print("🟠 [SCORM PreCache] participant dashboard read failed: \(dashboardResult)")
                #endif
                return
            }
            // Cache every enrolled course returned by the dashboard, not only the first few.
            // Offline SCORM must work for any SCORM in any course, so discovery cannot be
            // tied to a specific cmid (like 62) or an arbitrary startup limit.
            let courses = Array((dashboard.inProgressCourses + dashboard.completedCourses)
                .reduce(into: [Int: Course]()) { partial, course in
                    partial[course.id] = course
                }
                .values)
                .sorted { $0.id < $1.id }

            for course in courses {
                // 2) Get course overview which includes modules & activities
                do {
                    let overviewResult = await api.getCourseOverview(courseId: course.id)
                    guard case .success(let overview) = overviewResult else {
                        #if DEBUG
                        print("🟠 [SCORM PreCache] course overview read failed for course \(course.id): \(overviewResult)")
                        #endif
                        continue
                    }
//                    let overview = overview
                    // Collect all SCORM cmids from modules' activities.
                    // Use all SCORM indicators because different API responses may fill
                    // either modname, activityType/type, routeMode, or routeApi.
                    var seenCmids = Set<Int>()
                    var scormCmids: [Int] = []
                    for module in overview.modules {
                        for activity in module.activities {
                            let markers = [
                                activity.modname,
                                activity.activityType,
                                activity.type,
                                activity.routeMode,
                                activity.routeApi,
                                activity.webviewUrl
                            ]
                            let isScorm = markers
                                .compactMap { $0?.lowercased() }
                                .contains { $0.contains("scorm") }
                            let cmid = activity.cmid
                            if isScorm, cmid > 0, !seenCmids.contains(cmid) {
                                seenCmids.insert(cmid)
                                scormCmids.append(cmid)
                            }
                        }
                    }

                    // 3) Prepare native sessions for each SCORM cmid (await to ensure caching completes)
                    for cmid in scormCmids {
                        #if DEBUG
                        print("🔵 [SCORM PreCache] Caching cmid=\(cmid) course=\(course.id)")
                        #endif
                        let result = await scormRepository.prepareNativeSession(cmid: cmid, courseId: course.id, fallbackContentURL: nil)
                        // Log failures to help diagnose missing launch HTML / package extraction
                        #if DEBUG
                        switch result {
                        case .success(let session):
                            if session.servedFromCache {
                                print("🟠 [SCORM PreCache] Network became unavailable; keeping existing cache for cmid=\(cmid) and stopping this pass")
                                return
                            }
                            print("🟢 [SCORM PreCache] Cached cmid=\(cmid) ✅")
                        case .failure(let message):
                            print("🔴 [SCORM PreCache] Failed cmid=\(cmid) — \(message)")
                        }
                        #endif
                        // short pause to avoid burst
                        try? await Task.sleep(nanoseconds: 200_000_000)
                    }
                } catch {
                    #if DEBUG
                    print("🟠 [SCORM PreCache] course overview failed for course \(course.id): \(error)")
                    #endif
                    continue
                }
            }
        } catch {
            #if DEBUG
            print("🟠 [SCORM PreCache] Failed to fetch participant dashboard: \(error)")
            #endif
        }

        #if DEBUG
        print("🟢 [SCORM PreCache] Pre-cache pass complete")
        #endif
    }
}

private extension String {
    var isNilOrEmpty: Bool {
        self.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}
