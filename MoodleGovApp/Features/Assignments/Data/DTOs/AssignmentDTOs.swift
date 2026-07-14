import Foundation

struct MobileAssignmentDetailsDTO: Decodable {
    let assignmentStatus: String?
    let courseName: String?
    let assignmentTitle: String?
    let dueDate: FlexibleInt?
    let dueLabel: String?
    let description: String?
    let learningObjective: String?
    let attemptsUsed: Int?
    let attemptsAllowed: Int?
    let submissionFormats: String?
    let acceptedExtensions: [String]?
    let maxFileSizeMB: Int?
    let requirements: [String]?
    let gradingPoints: Double?
    let courseWeightPercent: Double?
    let instructions: String?
    let timeRemainingSeconds: Int?
    let deadlineDisplay: String?
    let submissionStatus: String?
    let submissionStatusText: String?
    let resources: [MobileResourceDTO]?
    enum CodingKeys: String, CodingKey {
        case assignmentStatus = "assignment_status", courseName = "course_name", assignmentTitle = "assignment_title", dueDate = "due_date", dueLabel = "due_label"
        case description, learningObjective = "learning_objective", attemptsUsed = "attempts_used", attemptsAllowed = "attempts_allowed", submissionFormats = "submission_formats"
        case acceptedExtensions = "accepted_extensions", maxFileSizeMB = "max_file_size_mb", requirements, gradingPoints = "grading_points", courseWeightPercent = "course_weight_percent"
        case instructions, timeRemainingSeconds = "time_remaining_seconds", deadlineDisplay = "deadline_display", submissionStatus = "submission_status", submissionStatusText = "submission_status_text", resources
    }
}

struct MobileSubmitAssignmentDTO: Decodable {
    let success: Bool?
    let submitted: Bool?
    let submissionId: FlexibleInt?
    let submissionStatus: String?
    let message: String?
    let assignid: Int?
    let assignmentTitle: String?
    let courseName: String?
    let timeRemainingSeconds: Int?
    let deadlineTimestamp: FlexibleInt?
    let deadlineDisplay: String?
    let maxFileSizeMB: Int?
    let acceptedExtensions: [String]?
    let requirements: [String]?
    let submissionTypes: [MobileSubmissionTypeDTO]?
    let existingDraft: MobileExistingDraftDTO?
    enum CodingKeys: String, CodingKey {
        case success, submitted, submissionId = "submission_id", submissionStatus = "submission_status", message, assignid, assignmentTitle = "assignment_title", courseName = "course_name"
        case timeRemainingSeconds = "time_remaining_seconds", deadlineTimestamp = "deadline_timestamp", deadlineDisplay = "deadline_display", maxFileSizeMB = "max_file_size_mb"
        case acceptedExtensions = "accepted_extensions", requirements, submissionTypes = "submission_types", existingDraft = "existing_draft"
    }
}

struct MobileSubmissionTypeDTO: Decodable { let type: String?; let label: String?; let isAvailable: Bool?; enum CodingKeys: String, CodingKey { case type, label, isAvailable = "is_available" } }

struct MobileExistingDraftDTO: Decodable { let hasDraft: Bool?; let fileName: String?; let fileSizeMB: Double?; let uploadTime: Int?; enum CodingKeys: String, CodingKey { case hasDraft = "has_draft", fileName = "file_name", fileSizeMB = "file_size_mb", uploadTime = "upload_time" } }

extension MobileAssignmentDetailsDTO { func toDomain(assignId: Int? = nil) -> AssignmentDetails { AssignmentDetails(assignId: assignId, assignmentStatus: assignmentStatus ?? "", courseName: courseName ?? "", assignmentTitle: assignmentTitle ?? "Assignment", dueDate: dueDate?.value, dueLabel: dueLabel, description: description, learningObjective: learningObjective, attemptsUsed: attemptsUsed ?? 0, attemptsAllowed: attemptsAllowed ?? 0, submissionFormats: submissionFormats ?? "", acceptedExtensions: acceptedExtensions ?? [], maxFileSizeMB: maxFileSizeMB ?? 0, requirements: requirements ?? [], gradingPoints: gradingPoints ?? 0, courseWeightPercent: courseWeightPercent ?? 0, instructions: instructions, timeRemainingSeconds: timeRemainingSeconds, deadlineDisplay: deadlineDisplay, submissionStatus: submissionStatus, submissionStatusText: submissionStatusText, resources: (resources ?? []).map{$0.toDomain()}) } }

extension MobileSubmitAssignmentDTO { func toPrefill() -> AssignmentSubmitPrefill { AssignmentSubmitPrefill(success: success ?? false, submitted: submitted ?? false, submissionId: submissionId?.value ?? 0, submissionStatus: submissionStatus ?? "", message: message ?? "", assignId: assignid ?? 0, assignmentTitle: assignmentTitle ?? "Assignment", courseName: courseName ?? "", timeRemainingSeconds: timeRemainingSeconds ?? 0, deadlineTimestamp: deadlineTimestamp?.value, deadlineDisplay: deadlineDisplay, maxFileSizeMB: maxFileSizeMB ?? 0, acceptedExtensions: acceptedExtensions ?? [], requirements: requirements ?? [], submissionTypes: (submissionTypes ?? []).map{SubmissionTypeOption(type: $0.type ?? "", label: $0.label ?? "", isAvailable: $0.isAvailable ?? false)}, existingDraft: existingDraft.map{ExistingDraft(hasDraft: $0.hasDraft ?? false, fileName: $0.fileName, fileSizeMB: $0.fileSizeMB, uploadTime: $0.uploadTime)}) }
func toSubmitResult() -> AssignmentSubmitResult { AssignmentSubmitResult(success: success ?? false, submitted: submitted ?? false, submissionStatus: submissionStatus ?? "", assignId: assignid ?? 0, message: message) } }
