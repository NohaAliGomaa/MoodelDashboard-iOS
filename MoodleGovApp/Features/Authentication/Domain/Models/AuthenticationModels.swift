import Foundation

// MARK: - Site / auth

struct SignupSettings: Codable {
    let nameFields: [String]
    let passwordPolicy: String?
    let defaultCity: String?
    let country: String?
}

struct SiteInfo: Codable {
    let userId: Int
    let username: String
    let fullName: String?
    let siteName: String?
    let siteUrl: String?
    let userPictureUrl: String?
    let userContextId: Int?
}
