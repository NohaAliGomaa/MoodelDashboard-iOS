import Foundation

// MARK: - Assignments / Tasks

struct AssignmentsData: Codable {
    let assignments: [Assignment]
}

struct Assignment: Codable, Identifiable {
    let id: Int
    let courseId: Int?
    let courseName: String?
    let title: String
    let description: String?
    let status: String
    let dueDate: String?
    let maxGrade: Double?
    let maxAttempts: Int?
    let introFiles: [CourseResource]?
}

struct AssignmentDetails: Codable, Identifiable {
    var id: Int { assignId ?? abs(assignmentTitle.hashValue) }
    let assignId: Int?
    let assignmentStatus: String
    let courseName: String
    let assignmentTitle: String
    let dueDate: Int?
    let dueLabel: String?
    let description: String?
    let learningObjective: String?
    let attemptsUsed: Int
    let attemptsAllowed: Int
    let submissionFormats: String
    let acceptedExtensions: [String]
    let maxFileSizeMB: Int
    let requirements: [String]
    let gradingPoints: Double
    let courseWeightPercent: Double
    let instructions: String?
    let timeRemainingSeconds: Int?
    let deadlineDisplay: String?
    let submissionStatus: String?
    let submissionStatusText: String?
    let resources: [CourseResource]
}

struct AssignmentSubmission: Codable {
    let assignmentId: Int
    let status: String?
    let canEdit: Bool
    let canSubmit: Bool
    let submittedText: String?
    let grade: String?
    let participantCount: Int?
    let submittedCount: Int?
    let needsGradingCount: Int?
}

struct AssignmentSubmitPrefill: Codable {
    let success: Bool
    let submitted: Bool
    let submissionId: Int
    let submissionStatus: String
    let message: String
    let assignId: Int
    let assignmentTitle: String
    let courseName: String
    let timeRemainingSeconds: Int
    let deadlineTimestamp: Int?
    let deadlineDisplay: String?
    let maxFileSizeMB: Int
    let acceptedExtensions: [String]
    let requirements: [String]
    let submissionTypes: [SubmissionTypeOption]
    let existingDraft: ExistingDraft?
}

struct SubmissionTypeOption: Codable, Identifiable {
    var id: String { type }
    let type: String
    let label: String
    let isAvailable: Bool
}

struct ExistingDraft: Codable {
    let hasDraft: Bool
    let fileName: String?
    let fileSizeMB: Double?
    let uploadTime: Int?
}

struct AssignmentSubmitResult: Codable {
    let success: Bool
    let submitted: Bool
    let submissionStatus: String
    let assignId: Int
    let message: String?
}

struct SubmissionSaveRequest: Encodable {
    let submissionType: String
    let draftItemId: Int?
    let onlineText: String?
    let comments: String?
}

struct SubmissionSaveResponse: Codable {
    let submissionId: Int?
    let status: String?
    let savedAt: String?
}

struct SubmissionFinalizeRequest: Encodable {
    let submissionId: String?
    let acceptIntegrityStatement: Bool
    let comments: String?
}

struct SubmissionFinalizeResponse: Codable {
    let success: Bool?
    let message: String?
}

struct FileUploadResponse: Codable {
    let draftItemId: Int?
    let fileName: String?
    let fileSize: Int?
    let url: String?
}
