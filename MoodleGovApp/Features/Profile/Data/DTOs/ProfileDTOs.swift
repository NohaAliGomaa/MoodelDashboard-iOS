import Foundation

struct MobileProfileDTO: Decodable {
    let fullName: String?
    let avatarUrl: String?
    let userDesignation: String?
    let batchNumber: String?
    let academyId: String?
    let email: String?
    let mobileNumber: String?
    let emergencyContactName: String?
    let emergencyContactRelationship: String?
    let emergencyContactMobile: String?
    let userLevel: Int?
    let cohortRank: Int?
    let totalXP: Int?
    let xpToNextLevel: Int?
    let overallProgress: Int?
    let averageGrade: FlexibleDouble?
    let taskCompletionRate: Double?
    let userLocale: String?
    let notificationsEnabled: FlexibleBool?
    let notifAssignments: Bool?
    let notifCourses: Bool?
    let notifAnnouncements: Bool?
    let notifCertificates: Bool?
    let biometricEnabled: Bool?
    let badges: [MobileBadgeDTO]?
    let certificates: [MobileProfileCertificateDTO]?
    enum CodingKeys: String, CodingKey {
        case fullName = "full_name", avatarUrl = "avatar_url", userDesignation = "user_designation", batchNumber = "batch_number", academyId = "academy_id", email
        case mobileNumber = "mobile_number", emergencyContactName = "emergency_contact_name", emergencyContactRelationship = "emergency_contact_relationship", emergencyContactMobile = "emergency_contact_mobile"
        case userLevel = "user_level", cohortRank = "cohort_rank", totalXP = "total_xp", xpToNextLevel = "xp_to_next_level", overallProgress = "overall_progress", averageGrade = "average_grade", taskCompletionRate = "task_completion_rate"
        case userLocale = "user_locale", notificationsEnabled = "notifications_enabled", notifAssignments = "notif_assignments", notifCourses = "notif_courses", notifAnnouncements = "notif_announcements", notifCertificates = "notif_certificates", biometricEnabled = "biometric_enabled", badges, certificates
    }
}

struct MobileProfileCertificateDTO: Decodable {
    let cmid: Int?
    let modname: String?
    let certificateTitle: String?
    let courseId: Int?
    let courseName: String?
    let status: String?
    let issueId: Int?
    let issueDate: FlexibleInt?
    let downloadUrl: String?
    let downloadUrlNote: String?

    // Older profile keys
    let certificateStatus: String?
    let certificateDate: FlexibleString?
    let certificateDownloadUrl: String?
    let pendingApproval: FlexibleBool?

    private struct DynamicKey: CodingKey {
        var stringValue: String
        var intValue: Int? { nil }
        init?(stringValue: String) { self.stringValue = stringValue }
        init?(intValue: Int) { return nil }
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: DynamicKey.self)
        func key(_ value: String) -> DynamicKey { DynamicKey(stringValue: value)! }
        func string(_ keys: [String]) -> String? {
            for k in keys {
                if let v = try? c.decodeIfPresent(String.self, forKey: key(k)) {
                    let clean = v.trimmingCharacters(in: .whitespacesAndNewlines)
                    if !clean.isEmpty { return clean }
                }
            }
            return nil
        }
        func int(_ keys: [String]) -> Int? {
            for k in keys {
                if let v = try? c.decodeIfPresent(Int.self, forKey: key(k)) { return v }
                if let s = try? c.decodeIfPresent(String.self, forKey: key(k)) {
                    let clean = s.trimmingCharacters(in: .whitespacesAndNewlines)
                    if let v = Int(clean) { return v }
                }
            }
            return nil
        }
        func flexibleInt(_ keys: [String]) -> FlexibleInt? {
            for k in keys {
                if let v = try? c.decodeIfPresent(FlexibleInt.self, forKey: key(k)) { return v }
            }
            return nil
        }
        func flexibleString(_ keys: [String]) -> FlexibleString? {
            for k in keys {
                if let v = try? c.decodeIfPresent(FlexibleString.self, forKey: key(k)) { return v }
            }
            return nil
        }
        func flexibleBool(_ keys: [String]) -> FlexibleBool? {
            for k in keys {
                if let v = try? c.decodeIfPresent(FlexibleBool.self, forKey: key(k)) { return v }
            }
            return nil
        }

        cmid = int(["cmid", "course_module_id", "coursemodule"])
        modname = string(["modname", "module_name"])
        certificateTitle = string(["certificate_title", "certificateTitle", "title", "name"])
        courseId = int(["courseid", "course_id", "courseId"])
        courseName = string(["course_name", "courseName", "coursename", "course", "course_title", "courseTitle", "fullname", "full_name"])
        status = string(["status"])
        issueId = int(["issue_id", "issueId"])
        issueDate = flexibleInt(["issue_date", "issueDate"])
        downloadUrl = string(["download_url", "downloadUrl", "url", "view_url", "viewUrl"])
        downloadUrlNote = string(["download_url_note", "downloadUrlNote", "message", "note"])
        certificateStatus = string(["certificate_status", "certificateStatus"])
        certificateDate = flexibleString(["certificate_date", "certificateDate"])
        certificateDownloadUrl = string(["certificate_download_url", "certificateDownloadUrl"])
        pendingApproval = flexibleBool(["pending_approval", "pendingApproval"])
    }
}

extension MobileProfileCertificateDTO {
    func toDomain() -> UserCertificate {
        let cleanCourseName = courseName?.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanCertificateTitle = certificateTitle?.trimmingCharacters(in: .whitespacesAndNewlines)
        let resolvedCourseName: String
        if let cleanCourseName, !cleanCourseName.isEmpty {
            resolvedCourseName = cleanCourseName
        } else if let cleanCertificateTitle, !cleanCertificateTitle.isEmpty, cleanCertificateTitle.lowercased() != "certificate" && cleanCertificateTitle != "الشهادة" {
            resolvedCourseName = cleanCertificateTitle
        } else {
            resolvedCourseName = String(localized: "Course")
        }

        let cleanDownloadUrl = downloadUrl?.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanLegacyUrl = certificateDownloadUrl?.trimmingCharacters(in: .whitespacesAndNewlines)
        let resolvedDownloadUrl = (cleanDownloadUrl?.isEmpty == false) ? cleanDownloadUrl : cleanLegacyUrl

        let normalizedStatus = (status ?? certificateStatus ?? "").trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let hasIssue = (issueId ?? 0) > 0
        let hasDownload = !(resolvedDownloadUrl ?? "").isEmpty
        let isBlockedStatus = normalizedStatus.contains("not_eligible") || normalizedStatus.contains("pending") || normalizedStatus.contains("not eligible")
        let available = hasDownload && !isBlockedStatus && !(pendingApproval?.value ?? false)

        let dateText: String? = {
            if let certificateDate = certificateDate?.value,
               !certificateDate.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                return certificateDate
            }
            if let issueDate = issueDate?.value, issueDate > 0 {
                return issueDate.formattedUnixDate
            }
            return nil
        }()

        let message = available
        ? nil
        : (downloadUrlNote?.nilIfEmpty ?? certificateStatus?.nilIfEmpty ?? status?.nilIfEmpty ?? String(localized: "Certificate pending"))

        return UserCertificate(
            cmid: cmid,
            courseName: resolvedCourseName,
            instructorName: nil,
            completedAtFormatted: dateText,
            grade: nil,
            isAvailable: available || (hasIssue && hasDownload),
            pendingMessage: message,
            viewUrl: resolvedDownloadUrl
        )
    }
}

extension MobileProfileDTO { func toUser(id: Int) -> User { User(id: id, fullName: fullName ?? "User", email: email ?? "", profileImageUrl: avatarUrl, department: userDesignation, institution: batchNumber, rankNumber: cohortRank, level: userLevel, totalXP: totalXP, xpToNextLevel: xpToNextLevel, xpProgressPercent: nil, performance: UserPerformance(overallProgress: overallProgress, averageGrade: averageGrade?.value.map(Int.init), taskCompletion: taskCompletionRate.map(Int.init)), badges: (badges ?? []).map{$0.toDomain()}, certificates: (certificates ?? []).map{$0.toDomain()}) }
    func toEditForm() -> ProfileEditForm {
        ProfileEditForm(
            fullName: fullName ?? "",
            avatarUrl: avatarUrl ?? "",
            userDesignation: userDesignation ?? "",
            batchNumber: batchNumber ?? "",
            academyId: academyId ?? "",
            email: email ?? "",
            mobileNumber: mobileNumber ?? "",
            emergencyContactName: emergencyContactName ?? "",
            emergencyContactRelationship: emergencyContactRelationship ?? "",
            emergencyContactMobile: emergencyContactMobile ?? "",
            userLocale: userLocale ?? "en",
            notifAssignments: notifAssignments ?? true,
            notifCourses: notifCourses ?? true,
            notifAnnouncements: notifAnnouncements ?? false,
            notifCertificates: notifCertificates ?? true,
            biometricEnabled: biometricEnabled ?? false
        )
    }}

extension DateFormatter {
    static let mobileDateTime: DateFormatter = { let f = DateFormatter(); f.dateStyle = .medium; f.timeStyle = .short; return f }()
}
