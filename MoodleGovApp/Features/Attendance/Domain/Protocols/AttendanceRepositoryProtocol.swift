import Foundation

protocol AttendanceRepositoryProtocol {
    func getAttendance(cmid: Int) async -> AppResult<Lesson>
    func takeAttendance(cmid: Int, sessionId: String, statusId: String) async -> AppResult<AttendanceProcessResult>
}
