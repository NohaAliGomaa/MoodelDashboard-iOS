import Foundation

struct AttendanceActivity: Codable {
    let type: String
    let attendanceId: Int
    let sessions: [AttendanceSession]
    let statuses: [AttendanceStatus]
    let actions: [String]

    enum CodingKeys: String, CodingKey {
        case type, sessions, statuses, actions
        case attendanceId = "attendanceid"
    }
}

struct AttendanceSession: Codable, Identifiable {
    let id: String
    let attendanceId: String?
    let groupId: String?
    let sessdate: String?
    let duration: String?
    let description: String?
    let studentsCanMark: String?
    let allowUpdateStatus: String?
    let studentPassword: String?
    let userStatus: Int?
    let userStatusSet: Bool?

    enum CodingKeys: String, CodingKey {
        case id, sessdate, duration, description
        case attendanceId = "attendanceid"
        case groupId = "groupid"
        case studentsCanMark = "studentscanmark"
        case allowUpdateStatus = "allowupdatestatus"
        case studentPassword = "studentpassword"
        case userStatus = "user_status"
        case userStatusSet = "user_status_set"
    }
}

struct AttendanceStatus: Codable, Identifiable {
    let id: String
    let attendanceId: String?
    let acronym: String?
    let description: String?
    let grade: String?
    let visible: String?

    enum CodingKeys: String, CodingKey {
        case id, acronym, description, grade, visible
        case attendanceId = "attendanceid"
    }
}

struct AttendanceProcessResult: Codable {
    let success: Bool?
    let status: Bool?
    let message: String?
    let result: String?
}
