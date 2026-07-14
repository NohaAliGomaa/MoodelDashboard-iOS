import Foundation

protocol APIServiceProtocol {
    var pendingSyncCount: Int { get }

    @discardableResult
    func flushPendingWrites() async -> Int

    func login(username: String, password: String) async -> AppResult<User>
    func requestPasswordReset(username: String?, email: String) async -> AppResult<PasswordResetResult>
    func requestPasswordReset(email: String) async -> AppResult<PasswordResetResult>
    func logout() async -> AppResult<Void>
    func getSiteInfo() async -> AppResult<SiteInfo>
    func getSignupSettings() async -> AppResult<SignupSettings>

    func getParticipantDashboard(filter: String) async -> AppResult<ParticipantDashboard>
    func getCourseOverview(courseId: Int) async -> AppResult<CourseOverview>
    func getCourseResources(courseId: Int) async -> AppResult<CourseResourcesScreenData>
    func getCalendarEvents(limit: Int, timeStart: Int?, timeEnd: Int?) async -> AppResult<[ScheduleEvent]>
    func getLibrary() async -> AppResult<LibraryData>
    func getActivity(cmid: Int) async -> AppResult<Lesson>
    func getLesson(cmid: Int) async -> AppResult<Lesson>
    func processActivity(cmid: Int, action: String, data: String) async -> AppResult<AttendanceProcessResult>
    func markActivityComplete(cmid: Int, completed: Bool) async -> AppResult<ActivityCompletionResult>

    func getAssignmentDetails(assignId: Int) async -> AppResult<AssignmentDetails>
    func getTasks() async -> AppResult<TaskScreenData>
    func getGradesScreenData() async -> AppResult<GradesScreenData>
    func getAssignmentSubmitPrefill(assignId: Int) async -> AppResult<AssignmentSubmitPrefill>
    func submitAssignmentFile(assignId: Int, draftItemId: Int) async -> AppResult<AssignmentSubmitResult>
    func submitAssignmentOnlineText(assignId: Int, text: String) async -> AppResult<AssignmentSubmitResult>

    func getUserProfile() async -> AppResult<User>
    func loadEditableProfile() async -> AppResult<ProfileEditForm>
    func updateUserProfile(_ request: ProfileUpdateRequest) async -> AppResult<ProfileEditForm>
    func setLanguage(_ language: String) async -> AppResult<Void>
    func uploadProfilePicture(imageData: Data, fileName: String) async -> AppResult<ProfilePictureUpdateResult>

    func getNotifications(unreadOnly: Bool) async -> AppResult<NotificationsResponse>
    func markAllNotificationsRead() async -> AppResult<Void>

    func uploadFileBase64(
        fileData: Data,
        fileName: String,
        mimeType: String,
        contextId: Int?
    ) async -> AppResult<FileUploadResponse>

    func getQuizDetails(quizId: Int) async -> AppResult<MobileRawResponseDTO>
    func processQuiz(
        action: String,
        quizId: Int?,
        attemptId: Int?,
        page: Int?,
        answers: [String: String]
    ) async -> AppResult<MobileRawResponseDTO>
    func getFeedbackDetails(feedbackId: Int) async -> AppResult<MobileRawResponseDTO>
    func submitFeedback(
        action: String,
        feedbackId: Int,
        page: Int?,
        responses: [String: String]
    ) async -> AppResult<MobileRawResponseDTO>
    func getCertificate(cmid: Int) async -> AppResult<MobileRawResponseDTO>
    func downloadCertificateURL(cmid: Int) -> URL?
}
