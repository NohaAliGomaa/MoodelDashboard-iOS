import Foundation

// MARK: - User / Profile

struct User: Codable, Identifiable {
    let id: Int
    var fullName: String
    let email: String
    var profileImageUrl: String?
    let department: String?
    let institution: String?
    let rankNumber: Int?
    let level: Int?
    let totalXP: Int?
    let xpToNextLevel: Int?
    let xpProgressPercent: Int?
    let performance: UserPerformance?
    let badges: [UserBadge]?
    let certificates: [UserCertificate]?
}

struct UserPerformance: Codable {
    let overallProgress: Int?
    let averageGrade: Int?
    let taskCompletion: Int?
}

struct UserBadge: Codable, Identifiable {
    var id: Int { abs((name + (imageUrl ?? "")).hashValue) }
    let name: String
    let imageUrl: String?
    let earnedAt: String?
}

struct UserCertificate: Codable, Identifiable {
    let cmid: Int?
    var id: Int { cmid ?? abs((courseName + (viewUrl ?? "")).hashValue) }
    let courseName: String
    let instructorName: String?
    let completedAtFormatted: String?
    let grade: Int?
    let isAvailable: Bool
    let pendingMessage: String?
    let viewUrl: String?

    init(
        cmid: Int? = nil,
        courseName: String,
        instructorName: String?,
        completedAtFormatted: String?,
        grade: Int?,
        isAvailable: Bool,
        pendingMessage: String?,
        viewUrl: String?
    ) {
        self.cmid = cmid
        self.courseName = courseName
        self.instructorName = instructorName
        self.completedAtFormatted = completedAtFormatted
        self.grade = grade
        self.isAvailable = isAvailable
        self.pendingMessage = pendingMessage
        self.viewUrl = viewUrl
    }
}

struct ProfilePictureUpdateResult: Codable {
    let success: Bool
    let profileImageUrl: String?
}

struct ProfileEditForm {
    let fullName: String
    let avatarUrl: String
    let userDesignation: String
    let batchNumber: String
    let academyId: String
    let email: String

    let mobileNumber: String
    let emergencyContactName: String
    let emergencyContactRelationship: String
    let emergencyContactMobile: String

    let userLocale: String

    let notifAssignments: Bool
    let notifCourses: Bool
    let notifAnnouncements: Bool
    let notifCertificates: Bool

    let biometricEnabled: Bool
}

struct ProfileUpdateRequest: Encodable {
    let mobileNumber: String?
    let emergencyContactName: String?
    let emergencyContactRelationship: String?
    let emergencyContactMobile: String?
    let userLocale: String?
    let notifAssignments: Bool?
    let notifCourses: Bool?
    let notifAnnouncements: Bool?
    let notifCertificates: Bool?
}
