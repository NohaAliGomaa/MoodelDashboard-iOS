import Foundation

final class LessonRepository: LessonRepositoryProtocol {
    private let api: APIServiceProtocol
    init(api: APIServiceProtocol) { self.api = api }
    func getActivity(cmid: Int) async -> AppResult<Lesson> { await api.getActivity(cmid: cmid) }
    func getLesson(cmid: Int) async -> AppResult<Lesson> { await api.getLesson(cmid: cmid) }
    func markActivityComplete(cmid: Int, completed: Bool) async -> AppResult<ActivityCompletionResult> {
        await api.markActivityComplete(cmid: cmid, completed: completed)
    }

    func processActivity(cmid: Int, action: String, data: String) async -> AppResult<AttendanceProcessResult> {
        await api.processActivity(cmid: cmid, action: action, data: data)
    }
}
