import Foundation
import Combine

@MainActor
public final class DashboardViewModel: ObservableObject {
    @Published var dashboard: ParticipantDashboard?
    @Published var user: User?
    @Published var allCourses: [Course] = []
    @Published var catalogCourses: [Course] = []
    @Published var certificates: [UserCertificate] = []
    @Published var leaderboardData: LeaderboardData?
    @Published var notificationsResponse: NotificationsResponse?
    @Published var upcomingEvents: [ScheduleEvent] = []
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    @Published var searchQuery: String = ""
    @Published var selectedFilter: String = "all"

    var leaderboard: [AppLeaderboardEntry] { dashboard?.leaderboard ?? leaderboardData?.ranking ?? [] }
    var currentUserRank: Int { dashboard?.myRank ?? 0 }

    var continueTrainingCourse: Course? {
        (dashboard?.inProgressCourses ?? allCourses).first { $0.status != "completed" }
    }

    var activeCourseCount: Int { dashboard?.activeCoursesCount ?? allCourses.filter { $0.status == "active" || $0.status == "in_progress" }.count }
    var dueCourseCount: Int { dashboard?.activitiesDueCount ?? allCourses.filter { $0.dueLabel != nil }.count }
    var completedCourseCount: Int { dashboard?.completedCount ?? allCourses.filter { $0.status == "completed" }.count }
    var unreadNotificationCount: Int { notificationsResponse?.unreadCount ?? 0 }

    var searchedCourses: [Course] {
        let query = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !query.isEmpty else { return allCourses }
        return allCourses.filter { course in
            let fullName = (course.fullName ?? "").lowercased()
            let shortName = (course.shortName ?? "").lowercased()
            let instructor = (course.instructor ?? "").lowercased()
            // Some models may have `category` as an Int? or another non-String type; stringify safely
            let categoryString: String = {
                if let s = course.category as? String { return s }
                if let i = course.category as? Int { return String(i) }
                if let any = course.category { return String(describing: any) }
                return ""
            }().lowercased()

            return fullName.contains(query) ||
                   shortName.contains(query) ||
                   instructor.contains(query) ||
                   categoryString.contains(query)
        }
    }

    var completedCoursesList: [Course] {
        dashboard?.completedCourses ?? allCourses.filter { $0.status == "completed" }
    }

    var inProgressCourses: [Course] {
        dashboard?.inProgressCourses ?? allCourses.filter { $0.status != "completed" }
    }

    func scheduleEvents(for tab: Int) -> [ScheduleEvent] {
        let calendar = Calendar.current
        let now = Date()
        let startOfToday = calendar.startOfDay(for: now)

        return upcomingEvents.filter { event in
            let eventDate = Date(timeIntervalSince1970: TimeInterval(event.timestamp))
            switch tab {
            case 0:
                return calendar.isDate(eventDate, inSameDayAs: now)
            case 1:
                guard let weekEnd = calendar.date(byAdding: .day, value: 7, to: startOfToday) else { return true }
                return eventDate >= startOfToday && eventDate < weekEnd
            default:
                guard let monthEnd = calendar.date(byAdding: .month, value: 1, to: startOfToday) else { return true }
                return eventDate >= startOfToday && eventDate < monthEnd
            }
        }
    }

    enum CourseFilter: Int {
        case active = 0, past, completed
        var statusString: String {
            switch self { case .active: return "active"; case .past: return "past"; case .completed: return "completed" }
        }
    }

    func filteredCourses(for index: Int) -> [Course] {
        guard let filter = CourseFilter(rawValue: index) else { return searchedCourses }

        let base: [Course]
        switch filter {
        case .active:
            base = inProgressCourses
        case .past:
            base = allCourses.filter { course in
                course.status == "past" || isPastCourse(course)
            }
        case .completed:
            base = completedCoursesList
        }

        let query = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !query.isEmpty else { return base }
        return base.filter { courseMatchesSearch($0, query: query) }
    }

    func filteredPrograms(for index: Int) -> [Course] {
        filteredCourses(for: index)
    }

    private func courseMatchesSearch(_ course: Course, query: String) -> Bool {
        let fullName = (course.fullName).lowercased()
        let shortName = (course.shortName ?? "").lowercased()
        let instructor = (course.instructor ?? "").lowercased()
        return fullName.contains(query) || shortName.contains(query) || instructor.contains(query)
    }

    private func isPastCourse(_ course: Course) -> Bool {
        guard let endDate = course.endDate else { return false }
        return TimeInterval(endDate) < Date().timeIntervalSince1970
    }

    private let dashboardRepository: DashboardRepositoryProtocol
    private let notificationsRepository: NotificationsRepositoryProtocol
    private let userRepository: UserRepositoryProtocol

    init(
        dashboardRepository: DashboardRepositoryProtocol,
        notificationsRepository: NotificationsRepositoryProtocol,
        userRepository: UserRepositoryProtocol
    ) {
        self.dashboardRepository = dashboardRepository
        self.notificationsRepository = notificationsRepository
        self.userRepository = userRepository
    }
    public func loadAll() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        async let dashboardTask = dashboardRepository.getDashboard(filter: selectedFilter)
        async let notificationsTask = notificationsRepository.getNotifications()
        async let userTask = userRepository.getUserProfile()
        async let certificatesTask = userRepository.getCertificates()

        switch await userTask {
        case .success(let user):
            self.user = user

        case .failure(let error):
            if errorMessage == nil {
                errorMessage = error.errorDescription
            }

        case .loading:
            break
        }
        switch await dashboardTask {
        case .success(let data):
            self.dashboard = data
            self.allCourses = data.inProgressCourses + data.completedCourses
            self.catalogCourses = self.allCourses
            self.certificates = self.user?.certificates ?? self.certificates
            self.upcomingEvents = data.upcomingEvents.sorted { $0.timesort < $1.timesort }
            self.leaderboardData = LeaderboardData(courseId: self.allCourses.first?.id ?? 0, ranking: data.leaderboard)
            if let existing = self.user {
                self.user = User(
                    id: existing.id,
                    fullName: existing.fullName,
                    email: existing.email,
                    profileImageUrl: existing.profileImageUrl,
                    department: existing.department,
                    institution: existing.institution,
                    rankNumber: data.myRank,
                    level: data.userLevel,
                    totalXP: data.totalXP,
                    xpToNextLevel: data.xpToNextLevel,
                    xpProgressPercent: existing.xpProgressPercent,
                    performance: UserPerformance(
                        overallProgress: data.overallProgress,
                        averageGrade: data.averageGrade,
                        taskCompletion: Int(data.assignmentCompletionRate)
                    ),
                    badges: data.badges,
                    certificates: existing.certificates
                )
            }
        case .failure(let error):
            self.errorMessage = error.errorDescription
        case .loading:
            break
        }

        if case .success(let certs) = await certificatesTask {
            self.certificates = certs
            if let existing = self.user {
                self.user = User(id: existing.id, fullName: existing.fullName, email: existing.email, profileImageUrl: existing.profileImageUrl, department: existing.department, institution: existing.institution, rankNumber: existing.rankNumber, level: existing.level, totalXP: existing.totalXP, xpToNextLevel: existing.xpToNextLevel, xpProgressPercent: existing.xpProgressPercent, performance: existing.performance, badges: existing.badges, certificates: certs)
            }
        }

        switch await notificationsTask {
        case .success(let n): self.notificationsResponse = n
        case .failure(let e): if errorMessage == nil { errorMessage = e.errorDescription }
        case .loading: break
        }
    }

    public func refresh(filter: String? = nil) async {
        if let filter { selectedFilter = filter }
        await loadAll()
    }

    func markNotificationRead(_ id: Int) async {
        await notificationsRepository.markAsRead(eventId: id)
        if var nr = notificationsResponse {
            nr.events = nr.events.map { event in var e = event; if e.id == id { e.isRead = true }; return e }
            notificationsResponse = nr
        }
    }

    func markAllNotificationsRead() async {
        await notificationsRepository.markAllAsRead()
        if var nr = notificationsResponse {
            nr.events = nr.events.map { var e = $0; e.isRead = true; return e }
            nr.unreadCount = 0
            notificationsResponse = nr
        }
    }
}
