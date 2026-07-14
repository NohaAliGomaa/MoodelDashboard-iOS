import Foundation

final class CoursesRepository: CoursesRepositoryProtocol {
    private let api: APIServiceProtocol
    private let keychain: KeychainManager

    init(api: APIServiceProtocol, keychain: KeychainManager = .shared) {
        self.api = api
        self.keychain = keychain
    }

    func getEnrolledCourses() async -> AppResult<[Course]> {
        let result = await api.getParticipantDashboard(filter: "all")
        return result.map { $0.inProgressCourses + $0.completedCourses }
    }

    func getUpcomingEvents(limit: Int = 10) async -> AppResult<[ScheduleEvent]> {
        await api.getCalendarEvents(limit: limit, timeStart: nil, timeEnd: nil)
    }

    func getCalendarEvents(courseIds: [Int], includeUserEvents: Bool = true, includeSiteEvents: Bool = true) async -> AppResult<[ScheduleEvent]> {
        await api.getCalendarEvents(limit: 50, timeStart: nil, timeEnd: nil)
    }

    func getAllCourses() async -> AppResult<[Course]> {
        await getEnrolledCourses()
    }

    func getCourseDetail(courseId: Int) async -> AppResult<CourseDetail> {
        let result = await api.getCourseOverview(courseId: courseId)
        return result.map { overview in
            CourseDetail(
                id: courseId,
                title: overview.courseTitle,
                courseStatus: overview.courseStatus,
                courseTitle: overview.courseTitle,
                instructorName: overview.instructorName,
                instructorAvatarUrl: overview.instructorAvatarUrl,
                startDate: overview.startDate,
                endDate: overview.endDate,
                hasCertificate: overview.hasCertificate,
                courseProgress: overview.courseProgress,
                courseImage: overview.courseImage,
                nextAssignmentName: overview.nextAssignmentName,
                nextAssignmentDue: overview.nextAssignmentDue,
                modulesCount: overview.modulesCount,
                modules: overview.modules,
                resources: overview.resources,
                sections: overview.modules.map { module in
                    CourseSection(
                        moduleId: module.moduleId,
                        moduleTitle: module.moduleTitle,
                        moduleStatus: module.moduleStatus,
                        moduleProgress: module.moduleProgress,
                        moduleLocked: module.moduleLocked,
                        moduleActivitiesCount: module.moduleActivitiesCount,
                        activities: module.activities.map { activity in
                            CourseActivity(
                                cmid: activity.cmid,
                                modname: activity.modname,
                                assignid: activity.assignid,
                                activityTitle: activity.activityTitle,
                                activityType: activity.activityType,
                                activityDuration: activity.activityDuration,
                                activityStatus: activity.activityStatus,
                                activityDueDate: activity.activityDueDate,
                                activityIsCurrent: activity.activityIsCurrent
                            )
                        }
                    )
                }
            )
        }
    }

    func getCourseOverview(courseId: Int) async -> AppResult<CourseOverview> {
        await api.getCourseOverview(courseId: courseId)
    }

    func getCourseCompletion(courseId: Int) async -> AppResult<CourseCompletion> {
        let result = await api.getCourseOverview(courseId: courseId)
        return result.map { CourseCompletion(courseId: courseId, completed: $0.courseProgress >= 100, hasCriteria: true, timeCompleted: nil) }
    }

    func getCourseActivities(courseId: Int) async -> AppResult<CourseActivitiesData> {
        let result = await api.getCourseOverview(courseId: courseId)
        return result.map { overview in
            CourseActivitiesData(
                courseId: courseId,
                activities: overview.modules.flatMap { module in
                    module.activities.map { activity in
                        FlatActivity(
                            id: activity.cmid ?? activity.id,
                            courseId: courseId,
                            name: activity.title,
                            type: activity.type,
                            section: module.id,
                            isVisible: !module.locked,
                            url: nil
                        )
                    }
                }
            )
        }
    }

    func getCourseModuleDetail(cmid: Int) async -> AppResult<FlatActivity> {
        let result = await api.getLesson(cmid: cmid)
        return result.map {
            FlatActivity(id: $0.cmid, courseId: nil, name: $0.activityTitle, type: $0.activityType, section: $0.moduleNumber, isVisible: true, url: $0.videoUrl)
        }
    }

    func getCourseModuleByInstance(module: String, instance: Int) async -> AppResult<FlatActivity> {
        await getCourseModuleDetail(cmid: instance)
    }

    func getCourseResources(courseIds: [Int]) async -> AppResult<CourseResourcesData> {
        guard let courseId = courseIds.first else { return .success(CourseResourcesData(resources: [])) }
        let result = await api.getCourseResources(courseId: courseId)
        return result.map { CourseResourcesData(resources: $0.groups.flatMap { $0.files }) }
    }

    func getCourseResources(courseId: Int) async -> AppResult<CourseResourcesScreenData> {
        await api.getCourseResources(courseId: courseId)
    }

    func getLesson(cmid: Int) async -> AppResult<Lesson> {
        await api.getLesson(cmid: cmid)
    }

    func markActivityComplete(cmid: Int, completed: Bool) async -> AppResult<ActivityCompletionResult> {
        await api.markActivityComplete(cmid: cmid, completed: completed)
    }

    func getLibrary() async -> AppResult<LibraryData> {
        await api.getLibrary()
    }

    func searchCourses(query: String) async -> AppResult<[Course]> {
        let result = await getEnrolledCourses()
        return result.map { courses in
            guard !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return courses }
            return courses.filter { $0.fullName.localizedCaseInsensitiveContains(query) }
        }
    }
}
