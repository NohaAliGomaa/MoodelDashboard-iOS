import Foundation

final class AttendanceRepository: AttendanceRepositoryProtocol {
    private let api: APIServiceProtocol

    init(api: APIServiceProtocol) {
        self.api = api
    }

    func getAttendance(cmid: Int) async -> AppResult<Lesson> {
        await api.getLesson(cmid: cmid)
    }

    func takeAttendance(cmid: Int, sessionId: String, statusId: String) async -> AppResult<AttendanceProcessResult> {
        let payload = "{\"sessionid\":\"\(sessionId)\",\"statusid\":\"\(statusId)\"}"
        return await api.processActivity(cmid: cmid, action: "take", data: payload)
    }
}
