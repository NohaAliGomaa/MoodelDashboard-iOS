import Foundation

protocol LessonRepositoryProtocol {
    func getActivity(cmid: Int) async -> AppResult<Lesson>
    func getLesson(cmid: Int) async -> AppResult<Lesson>
    func markActivityComplete(cmid: Int, completed: Bool) async -> AppResult<ActivityCompletionResult>
    func processActivity(cmid: Int, action: String, data: String) async -> AppResult<AttendanceProcessResult>
}
