import Foundation

protocol AuthRepositoryProtocol {
    var isLoggedIn: Bool { get }
    func login(username: String, password: String) async -> AppResult<User>
    func requestPasswordReset(email: String) async -> AppResult<PasswordResetResult>
    func logout() async -> AppResult<Void>
}
