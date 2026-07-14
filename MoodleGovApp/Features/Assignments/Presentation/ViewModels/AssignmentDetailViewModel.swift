import Foundation
import Combine

@MainActor
public final class AssignmentDetailViewModel: ObservableObject {

    @Published var assignment: Assignment?
    @Published var assignmentDetails: AssignmentDetails?
    @Published var submissionPrefill: AssignmentSubmitPrefill?
    @Published var submission: AssignmentSubmission?
    @Published var uploadedFile: FileUploadResponse?
    @Published var saveResult: SubmissionSaveResponse?
    @Published var finalizeResult: SubmissionFinalizeResponse?
    @Published public var integrityAccepted: Bool = false
    @Published public var comments: String = ""
    @Published public var onlineText: String = ""
    @Published public var isLoading: Bool = false
    @Published public var isUploading: Bool = false
    @Published public var isSubmitting: Bool = false
    @Published public var errorMessage: String?
    @Published public var successMessage: String?

    public var canSubmit: Bool { !(isSubmitted) && (hasFileSubmission || hasTextSubmission) }
    public var canEdit: Bool { submission?.canEdit ?? !isSubmitted }
    public var isLate: Bool { (assignmentDetails?.timeRemainingSeconds ?? 1) <= 0 && !isSubmitted }

    public var isSubmitted: Bool {
        guard let prefill = submissionPrefill else {
            return false
        }
        return prefill.submitted
    }

  var availableSubmissionTypes: [SubmissionTypeOption] {
        submissionPrefill?.submissionTypes.filter { $0.isAvailable } ?? []
    }

    public var hasFileSubmission: Bool {
        availableSubmissionTypes.contains { option in
            let type = option.type.lowercased()
            return type == "file_upload" || type.contains("file")
        }
    }

    public var hasTextSubmission: Bool {
        availableSubmissionTypes.contains { option in
            let type = option.type.lowercased()
            return type == "online_text" || type.contains("text")
        }
    }

    public var hasCommentsSubmission: Bool {
        availableSubmissionTypes.contains { option in
            option.type.lowercased().contains("comment")
        }
    }

    public var acceptedExtensions: [String] {
        if let extensions = submissionPrefill?.acceptedExtensions, !extensions.isEmpty {
            return extensions
        }
        return assignmentDetails?.acceptedExtensions ?? []
    }

    public var acceptedExtensionsText: String {
        let values = acceptedExtensions.filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        return values.isEmpty ? "N/A" : values.joined(separator: ", ")
    }

    public var maxFileSizeText: String {
        let value = submissionPrefill?.maxFileSizeMB ?? assignmentDetails?.maxFileSizeMB ?? 0
        return value > 0 ? "\(value) MB" : "N/A"
    }

    public var requirements: [String] {
        let prefillRequirements = submissionPrefill?.requirements ?? []
        return prefillRequirements.isEmpty ? (assignmentDetails?.requirements ?? []) : prefillRequirements
    }

    public var preferredSubmissionType: String {
        if hasFileSubmission { return "file" }
        if hasTextSubmission { return "text" }
        return "file"
    }

    private let assignmentsRepository: AssignmentsRepositoryProtocol
    private(set) var assignmentId: Int = 0

    init(assignmentsRepository: AssignmentsRepositoryProtocol) {
        self.assignmentsRepository = assignmentsRepository
    }

    public func load(assignmentId: Int, courseId: Int) async {
        self.assignmentId = assignmentId
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        async let detailsTask = assignmentsRepository.getAssignmentDetails(assignId: assignmentId)
        async let prefillTask = assignmentsRepository.getSubmissionPrefill(assignId: assignmentId)

        let detailsResult = await detailsTask
        let prefillResult = await prefillTask

        if case .success(let details) = detailsResult {
            self.assignmentDetails = details
            self.assignment = Assignment(
                id: assignmentId,
                courseId: courseId,
                courseName: details.courseName,
                title: details.assignmentTitle,
                description: details.description,
                status: details.assignmentStatus.lowercased(),
                dueDate: details.dueDate.map(String.init),
                maxGrade: details.gradingPoints,
                maxAttempts: details.attemptsAllowed,
                introFiles: details.resources
            )
        }

        if case .success(let prefill) = prefillResult {
            self.submissionPrefill = prefill
            self.submission = AssignmentSubmission(
                assignmentId: assignmentId,
                status: prefill.submissionStatus.isEmpty ? assignmentDetails?.submissionStatus : prefill.submissionStatus,
                canEdit: !prefill.submitted,
                canSubmit: !prefill.submitted,
                submittedText: nil,
                grade: nil,
                participantCount: nil,
                submittedCount: nil,
                needsGradingCount: nil
            )
        }

        if case .failure(let e) = detailsResult {
            self.errorMessage = e.errorDescription
        }

        if case .failure(let e) = prefillResult {
            self.errorMessage = e.errorDescription
        }
    }

    public func uploadFile(data: Data, fileName: String, mimeType: String) async {
        isUploading = true
        errorMessage = nil
        defer { isUploading = false }

        switch await assignmentsRepository.uploadFile(
            fileData: data,
            fileName: fileName,
            mimeType: mimeType
        ) {
        case .success(let resp):
            self.uploadedFile = resp
        case .failure(let e):
            self.errorMessage = e.errorDescription
        case .loading:
            break
        }
    }

    public func submitAssignment(submissionType: String) async {
        guard !isSubmitted else {
            errorMessage = "This assignment is already submitted."
            return
        }

        let normalizedType = normalizedSubmissionType(submissionType)

        if normalizedType == "online_text" {
            guard hasTextSubmission else {
                errorMessage = "Text submission is not available for this assignment."
                return
            }

            let trimmedText = onlineText.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmedText.isEmpty else {
                errorMessage = "Please enter your submission text."
                return
            }
        } else {
            guard hasFileSubmission else {
                errorMessage = "File upload is not available for this assignment."
                return
            }

            guard uploadedFile?.draftItemId != nil else {
                errorMessage = "Please attach a file first."
                return
            }
        }

        isSubmitting = true
        errorMessage = nil
        successMessage = nil
        defer { isSubmitting = false }

        let body = SubmissionSaveRequest(
            submissionType: normalizedType,
            draftItemId: normalizedType == "file_upload" ? uploadedFile?.draftItemId : nil,
            onlineText: normalizedType == "online_text" ? onlineText.trimmingCharacters(in: .whitespacesAndNewlines) : nil,
            comments: comments.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : comments
        )

        switch await assignmentsRepository.saveSubmission(assignmentId: assignmentId, body: body) {
        case .success(let response):
            self.saveResult = response
            self.successMessage = "Assignment submitted successfully."
            await load(assignmentId: assignmentId, courseId: assignment?.courseId ?? 0)
        case .failure(let e):
            self.errorMessage = e.errorDescription
        case .loading:
            break
        }
    }

    public func saveDraft(submissionType: String = "file") async {
        await submitAssignment(submissionType: submissionType)
    }

    public func finalizeSubmission() async {
        guard saveResult != nil else {
            errorMessage = "Submit the assignment first."
            return
        }

        finalizeResult = SubmissionFinalizeResponse(
            success: true,
            message: "Assignment submitted successfully."
        )
    }

    private func normalizedSubmissionType(_ value: String) -> String {
        let lower = value.lowercased()
        if lower == "text" || lower == "online_text" {
            return "online_text"
        }
        return "file_upload"
    }
}
