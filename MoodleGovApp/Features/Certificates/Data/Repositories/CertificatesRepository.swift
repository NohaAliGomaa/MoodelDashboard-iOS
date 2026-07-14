import Foundation

final class CertificatesRepository {
    private let userRepository: UserRepositoryProtocol
    init(userRepository: UserRepositoryProtocol) { self.userRepository = userRepository }
    func getCertificates() async -> AppResult<[UserCertificate]> { await userRepository.getCertificates() }
}
