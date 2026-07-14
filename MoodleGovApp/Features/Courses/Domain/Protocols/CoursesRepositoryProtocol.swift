import Foundation

protocol CoursesRepositoryProtocol {
    func getEnrolledCourses() async -> AppResult<[Course]>
    func getUpcomingEvents(limit: Int) async -> AppResult<[ScheduleEvent]>
    func getCalendarEvents(courseIds: [Int], includeUserEvents: Bool, includeSiteEvents: Bool) async -> AppResult<[ScheduleEvent]>
    func getAllCourses() async -> AppResult<[Course]>
    func getCourseDetail(courseId: Int) async -> AppResult<CourseDetail>
    func getCourseOverview(courseId: Int) async -> AppResult<CourseOverview>
    func getCourseCompletion(courseId: Int) async -> AppResult<CourseCompletion>
    func getCourseActivities(courseId: Int) async -> AppResult<CourseActivitiesData>
    func getCourseModuleDetail(cmid: Int) async -> AppResult<FlatActivity>
    func getCourseModuleByInstance(module: String, instance: Int) async -> AppResult<FlatActivity>
    func getCourseResources(courseIds: [Int]) async -> AppResult<CourseResourcesData>
    func getCourseResources(courseId: Int) async -> AppResult<CourseResourcesScreenData>
    func getLesson(cmid: Int) async -> AppResult<Lesson>
    func markActivityComplete(cmid: Int, completed: Bool) async -> AppResult<ActivityCompletionResult>
    func getLibrary() async -> AppResult<LibraryData>
    func searchCourses(query: String) async -> AppResult<[Course]>
}
