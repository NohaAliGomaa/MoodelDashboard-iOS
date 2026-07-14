import Foundation

final class UserRepository: UserRepositoryProtocol {
    private let api: APIServiceProtocol
    private let keychain: KeychainManager
    private let photoCache: OfflineProfilePhotoCache

    init(
        api: APIServiceProtocol,
        keychain: KeychainManager = .shared,
        photoCache: OfflineProfilePhotoCache = .shared
    ) {
        self.api = api
        self.keychain = keychain
        self.photoCache = photoCache
    }

    func getUserProfile() async -> AppResult<User> {
        switch await api.getUserProfile() {
        case .success(let user):
            return .success(await userWithOfflinePhoto(user))
        case .failure(let error):
            return .failure(error)
        case .loading:
            return .loading
        }
    }

    func loadEditableProfile() async -> AppResult<ProfileEditForm> {
        await api.loadEditableProfile()
    }

    func updateUserProfile(_ request: ProfileUpdateRequest) async -> AppResult<ProfileEditForm> {
        await api.updateUserProfile(request)
    }

    func uploadProfilePicture(imageData: Data, fileName: String) async -> AppResult<ProfilePictureUpdateResult> {
        let result = await api.uploadProfilePicture(imageData: imageData, fileName: fileName)

        if case .success(let response) = result, let userId = keychain.getUserId() {
            photoCache.save(imageData, userId: userId, remoteURL: response.profileImageUrl)
            let localURL = photoCache.cachedPhotoURL(userId: userId)?.absoluteString
            return .success(ProfilePictureUpdateResult(success: response.success, profileImageUrl: localURL ?? response.profileImageUrl))
        }

        return result
    }

    func getCertificates() async -> AppResult<[UserCertificate]> {
        let result = await getUserProfile()
        return result.map { $0.certificates ?? [] }
    }

    func getLeaderboard(courseId: Int) async -> AppResult<LeaderboardData> {
        let result = await api.getParticipantDashboard(filter: "all")
        return result.map { LeaderboardData(courseId: courseId, ranking: $0.leaderboard) }
    }

    func viewCertificate(cmid: Int) async -> AppResult<CertificateViewResult> {
        switch await api.getCertificate(cmid: cmid) {
        case .success(let raw):
            let result = raw.toCertificateViewResult(fallbackCmid: cmid, fallbackDownloadURL: api.downloadCertificateURL(cmid: cmid)?.absoluteString)
            return result.success ? .success(result) : .failure(.configurationError(result.message.nilIfEmpty ?? "Certificate is not available."))
        case .failure(let error):
            return .failure(error)
        case .loading:
            return .loading
        }
    }

    func updateUserPreference(type: String, value: String) async -> AppResult<Void> {
        var request = ProfileUpdateRequest(
            mobileNumber: nil,
            emergencyContactName: nil,
            emergencyContactRelationship: nil,
            emergencyContactMobile: nil,
            userLocale: nil,
            notifAssignments: nil,
            notifCourses: nil,
            notifAnnouncements: nil,
            notifCertificates: nil
        )

        switch type {
        case "user_locale":
            request = ProfileUpdateRequest(mobileNumber: nil, emergencyContactName: nil, emergencyContactRelationship: nil, emergencyContactMobile: nil, userLocale: value, notifAssignments: nil, notifCourses: nil, notifAnnouncements: nil, notifCertificates: nil)
        case "notif_assignments":
            request = ProfileUpdateRequest(mobileNumber: nil, emergencyContactName: nil, emergencyContactRelationship: nil, emergencyContactMobile: nil, userLocale: nil, notifAssignments: value == "1", notifCourses: nil, notifAnnouncements: nil, notifCertificates: nil)
        case "notif_courses":
            request = ProfileUpdateRequest(mobileNumber: nil, emergencyContactName: nil, emergencyContactRelationship: nil, emergencyContactMobile: nil, userLocale: nil, notifAssignments: nil, notifCourses: value == "1", notifAnnouncements: nil, notifCertificates: nil)
        case "notif_announcements":
            request = ProfileUpdateRequest(mobileNumber: nil, emergencyContactName: nil, emergencyContactRelationship: nil, emergencyContactMobile: nil, userLocale: nil, notifAssignments: nil, notifCourses: nil, notifAnnouncements: value == "1", notifCertificates: nil)
        case "notif_certificates":
            request = ProfileUpdateRequest(mobileNumber: nil, emergencyContactName: nil, emergencyContactRelationship: nil, emergencyContactMobile: nil, userLocale: nil, notifAssignments: nil, notifCourses: nil, notifAnnouncements: nil, notifCertificates: value == "1")
        default:
            return .failure(.configurationError("Unsupported preference type: \(type)"))
        }

        return (await api.updateUserProfile(request)).asVoid()
    }

    func getUserPreferences() async -> AppResult<[String: String]> {
        let result = await api.loadEditableProfile()
        return result.map {
            [
                "user_locale": $0.userLocale,
                "notif_assignments": $0.notifAssignments ? "1" : "0",
                "notif_courses": $0.notifCourses ? "1" : "0",
                "notif_announcements": $0.notifAnnouncements ? "1" : "0",
                "notif_certificates": $0.notifCertificates ? "1" : "0"
            ]
        }
    }

    func setLanguage(_ language: String) async -> AppResult<Void> {
        await api.setLanguage(language)
    }

    private func userWithOfflinePhoto(_ user: User) async -> User {
        var updated = user
        let userId = user.id > 0 ? user.id : (keychain.getUserId() ?? user.id)

        if let remote = user.profileImageUrl?.nilIfEmpty,
           let local = await photoCache.cacheRemotePhotoIfNeeded(remote, userId: userId) {
            updated.profileImageUrl = local.absoluteString
        } else if let local = photoCache.cachedPhotoURL(userId: userId) {
            updated.profileImageUrl = local.absoluteString
        }

        return updated
    }
}

/// Stores the user's profile photo under Application Support so Dashboard,
/// Profile and offline screens can still render the avatar when there is no
/// network. Views keep using AsyncImage; they receive a file:// URL instead
/// of the remote URL after the first successful load/upload.
final class OfflineProfilePhotoCache {
    static let shared = OfflineProfilePhotoCache()

    private let fileManager: FileManager
    private let directory: URL
    private let metadataSuffix = ".remote-url.txt"

    init(fileManager: FileManager = .default) {
        self.fileManager = fileManager
        let base = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? fileManager.temporaryDirectory
        self.directory = base.appendingPathComponent("OfflineProfilePhotos", isDirectory: true)
        try? fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    func cachedPhotoURL(userId: Int) -> URL? {
        let url = photoURL(userId: userId)
        return fileManager.fileExists(atPath: url.path) ? url : nil
    }

    func save(_ data: Data, userId: Int, remoteURL: String?) {
        try? fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        try? data.write(to: photoURL(userId: userId), options: [.atomic])
        if let remoteURL, !remoteURL.isEmpty, let metadata = remoteURL.data(using: .utf8) {
            try? metadata.write(to: metadataURL(userId: userId), options: [.atomic])
        }
    }

    func cacheRemotePhotoIfNeeded(_ remoteURLString: String, userId: Int) async -> URL? {
        if remoteURLString.hasPrefix("file://") { return URL(string: remoteURLString) }

        let localURL = photoURL(userId: userId)
        let metadataURL = metadataURL(userId: userId)
        let lastRemote = (try? String(contentsOf: metadataURL, encoding: .utf8))?.trimmingCharacters(in: .whitespacesAndNewlines)
        if fileManager.fileExists(atPath: localURL.path), lastRemote == remoteURLString {
            return localURL
        }

        guard ConnectivityMonitor.shared.isOnline,
              let remoteURL = URL(string: remoteURLString) else {
            return cachedPhotoURL(userId: userId)
        }

        do {
            let (data, response) = try await URLSession.shared.data(from: remoteURL)
            if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
                return cachedPhotoURL(userId: userId)
            }
            guard !data.isEmpty else { return cachedPhotoURL(userId: userId) }
            save(data, userId: userId, remoteURL: remoteURLString)
            return localURL
        } catch {
            return cachedPhotoURL(userId: userId)
        }
    }

    private func photoURL(userId: Int) -> URL {
        directory.appendingPathComponent("user_\(max(userId, 0))_avatar", isDirectory: false)
    }

    private func metadataURL(userId: Int) -> URL {
        directory.appendingPathComponent("user_\(max(userId, 0))_avatar\(metadataSuffix)", isDirectory: false)
    }
}
