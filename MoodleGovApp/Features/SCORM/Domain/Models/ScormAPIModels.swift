import Foundation

/// local_mobileapi_get_lesson is used only as the normal lesson reader because it already
/// returns the SCORM content_url used by the app screen. It is NOT used as a SCORM player.
struct ScormLessonResponse: Codable {
    let modname: String?
    let routeMode: String?
    let contentUrl: String?
    let launchUrl: String?
    let packageurl: String?
    let scormLaunchHTMLURL: String?
    let scormLaunchFilename: String?
    let scormContentBaseURL: String?
    let mediaFiles: [LessonMediaFile]?

    let scormId: Int?
    let scormid: Int?
    let course: Int?
    let courseid: Int?
    let scormAttempt: Int?
    let scormScoid: Int?
    let scormNewAttempt: Int?

    let scormCanResume: Bool?
    let scormCanPreview: Bool?
    let scormCanEnter: Bool?
    let scormCanStartNew: Bool?
    let scormExceededMax: Bool?

    let scormAttemptsMade: Int?
    let scormMaxAttemptsLabel: String?
    let scormGradingMethod: String?
    let scormReportedGradeLabel: String?
    let scormAttemptGrades: [ScormAttemptGrade]?

    let exception: String?
    let errorcode: String?
    let message: String?

    enum CodingKeys: String, CodingKey {
        case modname
        case routeMode = "route_mode"
        case contentUrl = "content_url"
        case launchUrl = "launch_url"
        case packageurl
        case scormLaunchHTMLURL = "scorm_launch_html_url"
        case scormLaunchFilename = "scorm_launch_filename"
        case scormContentBaseURL = "scorm_content_base_url"
        case mediaFiles = "media_files"
        case scormId = "scorm_id"
        case scormid
        case course, courseid
        case scormAttempt = "scorm_attempt"
        case scormScoid = "scorm_scoid"
        case scormNewAttempt = "scorm_new_attempt"
        case scormCanResume = "scorm_can_resume"
        case scormCanPreview = "scorm_can_preview"
        case scormCanEnter = "scorm_can_enter"
        case scormCanStartNew = "scorm_can_start_new"
        case scormExceededMax = "scorm_exceeded_max"
        case scormAttemptsMade = "scorm_attempts_made"
        case scormMaxAttemptsLabel = "scorm_max_attempts_label"
        case scormGradingMethod = "scorm_grading_method"
        case scormReportedGradeLabel = "scorm_reported_grade_label"
        case scormAttemptGrades = "scorm_attempt_grades"
        case exception, errorcode, message
    }

    var isScorm: Bool { modname == "scorm" || routeMode == "native_scorm" }
    var hasError: Bool { exception != nil || errorcode != nil }
    var canResume: Bool { scormCanResume ?? false }
    var canPreview: Bool { scormCanPreview ?? false }
    var canEnter: Bool { scormCanEnter ?? true }
    var canStartNew: Bool { scormCanStartNew ?? false }
    var exceededMax: Bool { scormExceededMax ?? false }
    var attemptsMade: Int { scormAttemptsMade ?? 0 }
}

struct ScormAttemptGrade: Codable {
    let attempt: Int
    let gradePercent: Double?
    let gradeLabel: String?

    enum CodingKeys: String, CodingKey {
        case attempt
        case gradePercent = "grade_percent"
        case gradeLabel = "grade_label"
    }
}

struct ScormsByCoursesResponse: Codable {
    let scorms: [ScormInfo]
    let warnings: [ScormWarning]?
    let exception: String?
    let errorcode: String?
    let message: String?

    enum CodingKeys: String, CodingKey { case scorms, warnings, exception, errorcode, message }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        scorms = (try? container.decode([ScormInfo].self, forKey: .scorms)) ?? []
        warnings = try? container.decode([ScormWarning].self, forKey: .warnings)
        exception = try? container.decode(String.self, forKey: .exception)
        errorcode = try? container.decode(String.self, forKey: .errorcode)
        message = try? container.decode(String.self, forKey: .message)
    }
}

struct ScormInfo: Codable {
    let id: Int
    let coursemodule: Int?
    let course: Int?
    let name: String?
    let launch: Int?

    // Native SCORM metadata used by the new entry screen.
    let packageurl: String?
    let packagesize: Int?
    let version: String?
    let maxgrade: Double?
    let grademethod: Int?
    let whatgrade: Int?
    let maxattempt: Int?
    let hidebrowse: Bool?
    let forcenewattempt: Int?
    let lastattemptlock: Bool?
    let displayattemptstatus: Int?
    let reference: String?
    let timemodified: Int?
}

struct ScormAttemptCountResponse: Codable {
    let attemptscount: Int?
    let warnings: [ScormWarning]?
    let exception: String?
    let errorcode: String?
    let message: String?

    var latestAttempt: Int { max(1, attemptscount ?? 1) }
}

struct ScormAccessInformationResponse: Codable {
    let warnings: [ScormWarning]?
    let canaddinstance: Bool?
    let canviewreport: Bool?
    let canskipview: Bool?
    let cansavetrack: Bool?
    let canviewscores: Bool?
    let candeleteresponses: Bool?
    let candeleteownresponses: Bool?
    let exception: String?
    let errorcode: String?
    let message: String?
}

struct ScormScoesResponse: Codable {
    let scoes: [ScormSco]
    let warnings: [ScormWarning]?
    let exception: String?
    let errorcode: String?
    let message: String?

    enum CodingKeys: String, CodingKey { case scoes, warnings, exception, errorcode, message }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        scoes = (try? container.decode([ScormSco].self, forKey: .scoes)) ?? []
        warnings = try? container.decode([ScormWarning].self, forKey: .warnings)
        exception = try? container.decode(String.self, forKey: .exception)
        errorcode = try? container.decode(String.self, forKey: .errorcode)
        message = try? container.decode(String.self, forKey: .message)
    }
}

struct ScormSco: Codable {
    let id: Int
    let scorm: Int?
    let launch: String?
    let scormtype: String?
    let title: String?
}

struct ScormLaunchResponse: Codable {
    let launchurl: String?
    let launchUrl: String?
    let url: String?
    let warnings: [ScormWarning]?
    let exception: String?
    let errorcode: String?
    let message: String?

    enum CodingKeys: String, CodingKey {
        case launchurl
        case launchUrl = "launch_url"
        case url, warnings, exception, errorcode, message
    }

    var resolvedURL: String? { launchurl ?? launchUrl ?? url }
}

struct ScormUserDataResponse: Codable {
    let data: [ScormUserDataSco]
    let warnings: [ScormWarning]?
    let exception: String?
    let errorcode: String?
    let message: String?

    enum CodingKeys: String, CodingKey {
        case data, warnings, exception, errorcode, message
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        data = (try? container.decode([ScormUserDataSco].self, forKey: .data)) ?? []
        warnings = try? container.decode([ScormWarning].self, forKey: .warnings)
        exception = try? container.decode(String.self, forKey: .exception)
        errorcode = try? container.decode(String.self, forKey: .errorcode)
        message = try? container.decode(String.self, forKey: .message)
    }
}

struct ScormUserDataSco: Codable {
    let scoid: Int
    let userdata: [ScormUserDataItem]?
    let defaultdata: [ScormUserDataItem]?

    var allItems: [ScormUserDataItem] { (userdata ?? []) + (defaultdata ?? []) }
}

struct ScormFlexibleString: Codable, CustomStringConvertible {
    let value: String

    var description: String { value }

    init(_ value: String) { self.value = value }

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if container.decodeNil() { value = "" }
        else if let string = try? container.decode(String.self) { value = string }
        else if let int = try? container.decode(Int.self) { value = String(int) }
        else if let double = try? container.decode(Double.self) { value = String(double) }
        else if let bool = try? container.decode(Bool.self) { value = bool ? "true" : "false" }
        else { value = "" }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(value)
    }
}

struct ScormUserDataItem: Codable {
    let element: String
    private let rawValue: ScormFlexibleString

    var value: String { rawValue.value }

    enum CodingKeys: String, CodingKey {
        case element
        case rawValue = "value"
    }
}

struct ScormScoTracksResponse: Codable {
    let data: ScormScoTracksData?
    let warnings: [ScormWarning]?
}

struct ScormScoTracksData: Codable {
    let attempt: Int?
    let tracks: [ScormTrackItem]?
}

struct ScormTrackItem: Codable {
    let element: String
    private let rawValue: ScormFlexibleString

    var value: String { rawValue.value }

    enum CodingKeys: String, CodingKey {
        case element
        case rawValue = "value"
    }
}

/// local/mobileapi/scorm_track.php response.
/// Same endpoint the mobile player uses on slide change / exit.
/// {"success": true, "scoid": 16, "attempt": 1}
struct ScormTrackSaveResponse: Codable {
    let success: Bool?
    let scoid: Int?
    let attempt: Int?
    let exception: String?
    let errorcode: String?
    let message: String?

    var isOK: Bool { exception == nil && errorcode == nil && success == true }
}

struct ScormInsertTracksResponse: Codable {
   var success: Bool?
    var status: Bool?
    var trackids: [Int]?
    var  warnings: [ScormWarning]?
    var  exception: String?
    var  errorcode: String?
    var  message: String?

    enum CodingKeys: String, CodingKey {
        case success, status, trackids, warnings, exception, errorcode, message
    }

    init(success: Bool? = nil, status: Bool? = nil, trackids: [Int]? = nil, warnings: [ScormWarning]? = nil, exception: String? = nil, errorcode: String? = nil, message: String? = nil) {
        self.success = success
        self.status = status
        self.trackids = trackids
        self.warnings = warnings
        self.exception = exception
        self.errorcode = errorcode
        self.message = message
    }

    init(from decoder: Decoder) throws {
        // Moodle versions differ here: some return an object, some return an array
        // of inserted track ids, and some return a plain boolean. Accept all OK shapes.
        if let single = try? decoder.singleValueContainer() {
            if let bool = try? single.decode(Bool.self) {
                self.init(success: bool)
                return
            }
            if let ids = try? single.decode([Int].self) {
                self.init(status: !ids.isEmpty, trackids: ids)
                return
            }
        }

        let container = try decoder.container(keyedBy: CodingKeys.self)
        let success = try? container.decode(Bool.self, forKey: .success)
        let status = try? container.decode(Bool.self, forKey: .status)
        let trackids = try? container.decode([Int].self, forKey: .trackids)
        let warnings = try? container.decode([ScormWarning].self, forKey: .warnings)
        let exception = try? container.decode(String.self, forKey: .exception)
        let errorcode = try? container.decode(String.self, forKey: .errorcode)
        let message = try? container.decode(String.self, forKey: .message)

        self.init(
            success: success,
            status: status,
            trackids: trackids,
            warnings: warnings,
            exception: exception,
            errorcode: errorcode,
            message: message
        )
    }

    var isOK: Bool {
        exception == nil && errorcode == nil && (success == true || status == true || !(trackids ?? []).isEmpty)
    }
}

struct ScormCourseModuleResponse: Codable {
    let cm: ScormCourseModule?
    let warnings: [ScormWarning]?
    let exception: String?
    let errorcode: String?
    let message: String?
}

struct ScormCourseModule: Codable {
    let id: Int?
    let course: Int?
    let module: Int?
    let instance: Int?
    let modname: String?
}

struct ScormWarning: Codable {
    let item: String?
    let itemid: Int?
    let warningcode: String?
    let message: String?
}
