import Foundation

final class GradesRepository: GradesRepositoryProtocol {
    private let api: APIServiceProtocol
    private let keychain: KeychainManager
    init(api: APIServiceProtocol, keychain: KeychainManager = .shared) { self.api = api; self.keychain = keychain }
    func getGradesScreenData() async -> AppResult<GradesScreenData> { await api.getGradesScreenData() }
}
