import Foundation

final class AuthRepository: AuthRepositoryProtocol {
    private let api: APIServiceProtocol
    private let keychain: KeychainManager
    init(api: APIServiceProtocol, keychain: KeychainManager) { self.api = api; self.keychain = keychain }
    var isLoggedIn: Bool { keychain.isLoggedIn }
    func login(username: String, password: String) async -> AppResult<User> { await api.login(username: username, password: password) }
    func logout() async -> AppResult<Void> { await api.logout() }
    func requestPasswordReset(email: String) async -> AppResult<PasswordResetResult> {
        await api.requestPasswordReset(email: email)
    }
}
