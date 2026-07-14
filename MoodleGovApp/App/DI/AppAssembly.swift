// AppAssembly.swift
// Manual DI factory that wires AppDependencies into a shared AppSession
// and produces ViewModels for each screen.

import Foundation

public final class AppAssembly {

    public static let shared = AppAssembly(deps: AppDependencies.shared)

    private let deps: AppDependencies

    private init(deps: AppDependencies) {
        self.deps = deps
    }

    var connectivityMonitor: ConnectivityMonitor {
        deps.connectivityMonitor
    }

    // Single shared session for the whole app lifetime.
    // NEW: now also receives `apiService`, so AppSession can expose
    // isOffline / pendingSyncCount and trigger flushPendingWrites() without
    // any other object needing to reach into AppDependencies directly.
    public lazy var sharedSession: AppSession = {
        AppSession(authRepository: deps.authRepository,
//                   userRepository: deps.userRepository,
                   keychain: deps.keychainManager,
                   connectivity: deps.connectivityMonitor,
                   apiService: deps.apiService,
                   syncPreferences: deps.syncPreferences)
    }()

    // ── ViewModel factories ────────────────────────────────────────────

    public func makeLoginViewModel() -> LoginViewModelDI {
        LoginViewModelDI(session: sharedSession)
    }
  
  
    public func makeForgotPasswordViewModel() -> ForgotPasswordViewModel {
        ForgotPasswordViewModel(
            authRepository: deps.authRepository
        )
    }
    func makeProfileViewModel() -> ProfileViewModel {
        ProfileViewModel(
            userRepository: deps.userRepository,
            dashboardRepository: deps.dashboardRepository
        )
    }
    public func makeDashboardViewModel() -> DashboardViewModel {
        DashboardViewModel(
            dashboardRepository: deps.dashboardRepository,
            notificationsRepository: deps.notificationsRepo, userRepository: deps.userRepository
        )
    }

    public func makeCoursesViewModel() -> CoursesViewModel {
        CoursesViewModel(coursesRepository: deps.coursesRepository)
    }

    public func makeCourseOverviewViewModel(courseId: Int) -> CourseOverviewViewModel {
        CourseOverviewViewModel(coursesRepository: deps.coursesRepository)
    }

    public func makeCourseSectionsViewModel() -> CourseSectionsViewModel {
        CourseSectionsViewModel(coursesRepository: deps.coursesRepository)
    }

    public func makeCourseActivitiesViewModel() -> CourseActivitiesViewModel {
        CourseActivitiesViewModel(coursesRepository: deps.coursesRepository)
    }

    public func makeCourseResourcesViewModel(courseId: Int) -> CourseResourcesViewModel {
        CourseResourcesViewModel(coursesRepository: deps.coursesRepository)
    }

    public func makeGradesViewModel() -> GradesViewModel {
        GradesViewModel(
            repository: deps.gradesRepository
        )
    }

    public func makeQuizzesViewModel() -> QuizzesViewModel {
        QuizzesViewModel(coursesRepository: deps.coursesRepository)
    }

    public func makeQuizAttemptViewModel(quizId: Int, title: String? = nil) -> QuizAttemptViewModel {
        QuizAttemptViewModel(quizId: quizId, title: title, repository: deps.quizFeedbackRepository)
    }

    public func makeFeedbackSurveyViewModel(feedbackId: Int, title: String? = nil) -> FeedbackSurveyViewModel {
        FeedbackSurveyViewModel(feedbackId: feedbackId, title: title, repository: deps.quizFeedbackRepository)
    }

    public func makeTasksViewModel() -> TasksViewModel {
        TasksViewModel(tasksRepository: deps.tasksRepository)
    }

    public func makeNotificationsViewModel() -> NotificationsViewModel {
        NotificationsViewModel(notificationsRepository: deps.notificationsRepo)
    }

    public func makeLessonVideoViewModel(
        cmid: Int,
        loadsFromLessonEndpoint: Bool = false
    ) -> LessonVideoViewModel {
        LessonVideoViewModel(
            cmid: cmid,
            lessonRepository: deps.lessonRepository,
            loadsFromLessonEndpoint: loadsFromLessonEndpoint
        )
    }

    public func makeAttendanceViewModel(cmid: Int) -> AttendanceViewModel {
        AttendanceViewModel(cmid: cmid, repository: deps.attendanceRepository)
    }
     public func makeScormEntryViewModel(cmid: Int, courseId: Int? = nil) -> ScormEntryViewModel{
         ScormEntryViewModel(repository: deps.scormRepository, cmid: cmid, courseId: courseId)
        }

    public func makeAssignmentsViewModel() -> AssignmentsViewModel {
        AssignmentsViewModel(assignmentsRepository: deps.assignmentsRepo)
    }

    public func makeAssignmentDetailsViewModel(assignmentId: Int) -> AssignmentDetailViewModel {
        AssignmentDetailViewModel(assignmentsRepository: deps.assignmentsRepo)
    }

    // NOTE: makeGradesViewModel() / makeQuizzesViewModel() above still take
    // coursesRepository, same as before this change — they were already
    // wired that way and I haven't altered their dependency, since
    // GradesRepositoryProtocol / QuizzesRepositoryProtocol don't exist yet
    // (see TODO in AppDependencies.swift). If GradesViewModel /
    // QuizzesViewModel need the new getGradeItems / getQuizzesByCourses
    // calls added in APIService.swift, either:
    //   (a) add those methods to CoursesRepositoryProtocol/CoursesRepository
    //       and call through deps.coursesRepository as today, or
    //   (b) introduce dedicated repositories and swap the dependency here.
    // Left unchanged rather than guessed, since the repository protocol
    // definitions weren't shared.
}
