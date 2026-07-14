import Foundation

protocol AssignmentsRepositoryProtocol {
    func getAssignments(courseIds: [Int]) async -> AppResult<AssignmentsData>
    func getAssignmentDetails(assignId: Int) async -> AppResult<AssignmentDetails>
    func getSubmissionPrefill(assignId: Int) async -> AppResult<AssignmentSubmitPrefill>
    func getSubmissionStatus(assignmentId: Int) async -> AppResult<AssignmentSubmission>
    func uploadFile(fileData: Data, fileName: String, mimeType: String) async -> AppResult<FileUploadResponse>
    func saveSubmission(assignmentId: Int, body: SubmissionSaveRequest) async -> AppResult<SubmissionSaveResponse>
    func finalizeSubmission(assignmentId: Int, body: SubmissionFinalizeRequest) async -> AppResult<SubmissionFinalizeResponse>
}
