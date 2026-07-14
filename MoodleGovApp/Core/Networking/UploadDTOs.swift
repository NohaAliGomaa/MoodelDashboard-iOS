import Foundation

struct MobileUploadDTO: Decodable { let contextid: Int?; let component: String?; let filearea: String?; let itemid: Int?; let filepath: String?; let filename: String?; let url: String?; let filesize: Int? }

struct MobileProfilePictureDTO: Decodable {
    let success: Bool?
    let profileimageurl: String?
    let warnings: [String]?

    enum CodingKeys: String, CodingKey {
        case success
        case profileimageurl
        case profileImageUrl = "profileImageUrl"
        case profileImageURL = "profile_image_url"
        case warnings
    }

    init(success: Bool?, profileimageurl: String?, warnings: [String]?) {
        self.success = success
        self.profileimageurl = profileimageurl
        self.warnings = warnings
    }

    init(from decoder: Decoder) throws {
        // Moodle installations can return one of:
        // 1) {"success":true,"profileimageurl":"..."}
        // 2) {"profileimageurl":"..."}
        // 3) true
        // 4) "https://..."
        // Decode all of them so a successful apply step is not treated as failure.
        if let container = try? decoder.singleValueContainer() {
            if let boolValue = try? container.decode(Bool.self) {
                self.success = boolValue
                self.profileimageurl = nil
                self.warnings = nil
                return
            }

            if let stringValue = try? container.decode(String.self) {
                self.success = !stringValue.isEmpty
                self.profileimageurl = stringValue
                self.warnings = nil
                return
            }
        }

        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.success = (try? container.decode(Bool.self, forKey: .success)) ?? true
        self.profileimageurl =
            (try? container.decode(String.self, forKey: .profileimageurl)) ??
            (try? container.decode(String.self, forKey: .profileImageUrl)) ??
            (try? container.decode(String.self, forKey: .profileImageURL))
        self.warnings = try? container.decode([String].self, forKey: .warnings)
    }
}

extension MobileUploadDTO { func toDomain() -> FileUploadResponse { FileUploadResponse(draftItemId: itemid, fileName: filename, fileSize: filesize, url: url) } }
