import Foundation

final class AssignmentsRepository: AssignmentsRepositoryProtocol {
    private let api: APIServiceProtocol
    private let keychain: KeychainManager
    init(api: APIServiceProtocol, keychain: KeychainManager = .shared) { self.api = api; self.keychain = keychain }
    func getAssignments(courseIds: [Int]) async -> AppResult<AssignmentsData> {
        let result = await api.getTasks()
        return result.map { data in
            let items = data.tasks.filter { item in
                let type = item.type.lowercased()
                return type.contains("assignment") || type.contains("assign") || item.assignId != nil
            }
            return AssignmentsData(assignments: items.map { task in
                Assignment(
                    id: task.assignId ?? task.id,
                    courseId: nil,
                    courseName: task.courseName,
                    title: task.title,
                    description: nil,
                    status: task.status,
                    dueDate: task.dueDate.map(String.init),
                    maxGrade: task.gradePercent.map(Double.init),
                    maxAttempts: nil,
                    introFiles: nil
                )
            })
        }
    }
    func getAssignmentDetails(assignId: Int) async -> AppResult<AssignmentDetails> { await api.getAssignmentDetails(assignId: assignId) }
    func getSubmissionPrefill(assignId: Int) async -> AppResult<AssignmentSubmitPrefill> { await api.getAssignmentSubmitPrefill(assignId: assignId) }
    func getSubmissionStatus(assignmentId: Int) async -> AppResult<AssignmentSubmission> {
        let result = await api.getAssignmentSubmitPrefill(assignId: assignmentId)
        return result.map {
            AssignmentSubmission(
                assignmentId: assignmentId,
                status: $0.submissionStatus,
                canEdit: !$0.submitted,
                canSubmit: !$0.submitted,
                submittedText: nil,
                grade: nil,
                participantCount: nil,
                submittedCount: nil,
                needsGradingCount: nil
            )
        }
    }
    func uploadFile(fileData: Data, fileName: String, mimeType: String) async -> AppResult<FileUploadResponse> { await api.uploadFileBase64(fileData: fileData, fileName: fileName, mimeType: mimeType, contextId: nil) }
    func saveSubmission(assignmentId: Int, body: SubmissionSaveRequest) async -> AppResult<SubmissionSaveResponse> {
        let result: AppResult<AssignmentSubmitResult>
        let normalizedType = body.submissionType == "text" ? "online_text" : (body.submissionType == "file" ? "file_upload" : body.submissionType)
        if normalizedType == "online_text", let text = body.onlineText, !text.isEmpty {
            result = await api.submitAssignmentOnlineText(assignId: assignmentId, text: text)
        } else if normalizedType == "file_upload", let draftItemId = body.draftItemId {
            result = await api.submitAssignmentFile(assignId: assignmentId, draftItemId: draftItemId)
        } else { return .failure(.configurationError("Please attach a file or enter submission text.")) }
        return result.map { SubmissionSaveResponse(submissionId: assignmentId, status: $0.submissionStatus, savedAt: "\(Int(Date().timeIntervalSince1970))") }
    }
    func finalizeSubmission(assignmentId: Int, body: SubmissionFinalizeRequest) async -> AppResult<SubmissionFinalizeResponse> { .success(SubmissionFinalizeResponse(success: true, message: "Submission sent.")) }
}
