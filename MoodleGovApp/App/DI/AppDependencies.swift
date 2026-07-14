import Foundation

final class AppDependencies {
    static let shared = AppDependencies()
    private init() {}

    let keychainManager: KeychainManager = .shared
    let connectivityMonitor: ConnectivityMonitor = .shared
    let syncPreferences: SyncPreferences = .shared

    lazy var lessonOfflineCache: LessonOfflineCaching = LessonOfflineCachePipeline(
        handlers: [
            ScormLessonOfflineCacheHandler(),
            StandardLessonOfflineCacheHandler()
        ]
    )

    lazy var apiService: APIServiceProtocol = RealAPIService(
        tokenManager: keychainManager,
        connectivity: connectivityMonitor,
        readCache: .shared,
        writeQueue: .shared,
        pendingWriteMatcher: ScormPendingWritePolicy.isGeneralAPIWrite,
        lessonOfflineCache: lessonOfflineCache
    )

    lazy var authRepository: AuthRepositoryProtocol = AuthRepository(api: apiService, keychain: keychainManager)
    lazy var dashboardRepository: DashboardRepositoryProtocol = DashboardRepository(api: apiService)
    lazy var coursesRepository: CoursesRepositoryProtocol = CoursesRepository(api: apiService, keychain: keychainManager)
    lazy var userRepository: UserRepositoryProtocol = UserRepository(api: apiService, keychain: keychainManager)
    lazy var notificationsRepo: NotificationsRepositoryProtocol = NotificationsRepository(api: apiService, keychain: keychainManager)
    lazy var assignmentsRepo: AssignmentsRepositoryProtocol = AssignmentsRepository(api: apiService, keychain: keychainManager)
    lazy var gradesRepository: GradesRepositoryProtocol = GradesRepository(api: apiService, keychain: keychainManager)
    lazy var tasksRepository: TasksRepositoryProtocol = TasksRepository(api: apiService)
    lazy var lessonRepository: LessonRepositoryProtocol = LessonRepository(api: apiService)
    lazy var attendanceRepository: AttendanceRepositoryProtocol = AttendanceRepository(api: apiService)
    lazy var scormRepository: ScormRepositoryProtocol = ScormRepository(api: ScormAPIService(baseURL: URL(string: "https://psa.intellectilearn.net")!), keychainManager: keychainManager)
    lazy var quizFeedbackRepository: QuizFeedbackRepositoryProtocol = QuizFeedbackRepository(api: apiService)
}
