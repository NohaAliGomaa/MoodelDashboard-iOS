import Foundation
import Combine

@MainActor
public final class LoginViewModelDI: ObservableObject {
    @Published public var username: String = ""
    @Published public var password: String = ""
    @Published public var isLoading: Bool = false
    @Published public var errorMessage: String?

    private let session: AppSession

    public init(session: AppSession) {
        self.session = session
    }

    public func login() async {
        errorMessage = nil
        isLoading = true
        let result = await session.login(username: username, password: password)
        switch result {
        case .success:
            // session.login already persisted token & fetched profile
            break
        case .failure(let err):
            errorMessage = err.errorDescription
        case .loading:
            break
        }
        isLoading = false
    }
    public func logout() async {
            errorMessage = nil
            isLoading = true
            
            // Triggers remote mock server invalidation and clears local Keychain storage tokens
            await session.logout()
            
            isLoading = false
        }
}
