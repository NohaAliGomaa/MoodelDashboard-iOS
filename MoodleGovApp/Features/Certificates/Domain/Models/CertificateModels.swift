import Foundation

struct CertificateViewResult: Codable {
    let success: Bool
    let cmid: Int
    let customCertId: Int
    let name: String
    let downloadUrl: String
    let message: String
}
