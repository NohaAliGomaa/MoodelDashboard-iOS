import Foundation

protocol UserRepositoryProtocol {
    func getUserProfile() async -> AppResult<User>
    func loadEditableProfile() async -> AppResult<ProfileEditForm>
    func updateUserProfile(_ request: ProfileUpdateRequest) async -> AppResult<ProfileEditForm>
    func uploadProfilePicture(imageData: Data, fileName: String) async -> AppResult<ProfilePictureUpdateResult>
    func getCertificates() async -> AppResult<[UserCertificate]>
    func getLeaderboard(courseId: Int) async -> AppResult<LeaderboardData>
    func viewCertificate(cmid: Int) async -> AppResult<CertificateViewResult>
    func updateUserPreference(type: String, value: String) async -> AppResult<Void>
    func getUserPreferences() async -> AppResult<[String: String]>
    func setLanguage(_ language: String) async -> AppResult<Void>
}
