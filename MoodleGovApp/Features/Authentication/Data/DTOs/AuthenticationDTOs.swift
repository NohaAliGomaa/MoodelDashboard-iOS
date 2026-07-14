import Foundation

struct MoodleError: Decodable {
    let exception: String?
    let errorcode: String?
    let message: String?
}

struct TokenResponse: Decodable {
    let token: String?
    let privatetoken: String?
    let error: String?
}

public struct PasswordResetResult: Codable {
    public let status: String?
    public let notice: String?
    public let warnings: [PasswordResetWarning]?
}

public struct PasswordResetWarning: Codable {
    public let item: String?
    public let itemid: Int?
    public let warningcode: String?
    public let message: String?
}

struct MobileSiteInfoDTO: Decodable {
    let userid: Int?
    let username: String?
    let fullname: String?
    let firstname: String?
    let lastname: String?
    let sitename: String?
    let siteurl: String?
    let userpictureurl: String?
}

struct PasswordResetDTO: Decodable { let status: String?; let notice: String? }

extension MobileSiteInfoDTO {
    func toDomain() -> SiteInfo {
        SiteInfo(
            userId: userid ?? 0,
            username: username ?? "",
            fullName: fullname,
            siteName: sitename,
            siteUrl: siteurl,
            userPictureUrl: userpictureurl,
            userContextId: Self.extractContextId(fromFileUrl: userpictureurl)
        )
    }

    private static func extractContextId(fromFileUrl value: String?) -> Int? {
        guard let value else { return nil }
        for marker in ["/pluginfile.php/", "/draftfile.php/"] {
            guard let range = value.range(of: marker) else { continue }
            let suffix = value[range.upperBound...]
            let digits = suffix.prefix { $0.isNumber }
            if let id = Int(digits) { return id }
        }
        return nil
    }
}
