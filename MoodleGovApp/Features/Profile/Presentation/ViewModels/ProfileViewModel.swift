import Foundation
import Combine

@MainActor
public final class ProfileViewModel: ObservableObject {

    @Published var user: User?
    @Published var certificates: [UserCertificate] = []
    @Published var preferences: [String: String] = [:]
    @Published var certificateViewResult: CertificateViewResult?

    @Published public var isLoading = false
    @Published public var isUploadingPicture = false
    @Published public var errorMessage: String?
    @Published public var successMessage: String?

    private let userRepository: UserRepositoryProtocol
    private let dashboardRepository: DashboardRepositoryProtocol

    init(
        userRepository: UserRepositoryProtocol,
        dashboardRepository: DashboardRepositoryProtocol
    ) {
        self.userRepository = userRepository
        self.dashboardRepository = dashboardRepository
    }

    public func loadProfile() async {
        isLoading = true
        errorMessage = nil
        successMessage = nil
        defer { isLoading = false }

        async let profileTask = userRepository.getUserProfile()
        async let dashboardTask = dashboardRepository.getDashboard(filter: "all")
        async let certificatesTask = userRepository.getCertificates()
        async let preferencesTask = userRepository.getUserPreferences()

        var loadedUser: User?

        switch await profileTask {
        case .success(let user):
            loadedUser = user
            self.user = user

        case .failure(let error):
            errorMessage = error.errorDescription

        case .loading:
            break
        }

        switch await dashboardTask {
        case .success(let dashboard):
            if let existing = loadedUser ?? self.user {
                self.user = User(
                    id: existing.id,
                    fullName: existing.fullName,
                    email: existing.email,
                    profileImageUrl: existing.profileImageUrl,
                    department: existing.department,
                    institution: existing.institution,
                    rankNumber: dashboard.myRank,
                    level: dashboard.userLevel,
                    totalXP: dashboard.totalXP,
                    xpToNextLevel: dashboard.xpToNextLevel,
                    xpProgressPercent: existing.xpProgressPercent,
                    performance: UserPerformance(
                        overallProgress: dashboard.overallProgress,
                        averageGrade: dashboard.averageGrade,
                        taskCompletion: Int(dashboard.assignmentCompletionRate)
                    ),
                    badges: dashboard.badges,
                    certificates: existing.certificates
                )
            }

        case .failure(let error):
            if errorMessage == nil {
                errorMessage = error.errorDescription
            }

        case .loading:
            break
        }

        if case .success(let certificates) = await certificatesTask {
            self.certificates = certificates
        }

        if case .success(let preferences) = await preferencesTask {
            self.preferences = preferences
        }
    }


    @discardableResult
    public func uploadProfilePicture(
        imageData: Data,
        fileName: String = "avatar.jpg"
    ) async -> Bool {
        isUploadingPicture = true
        errorMessage = nil
        successMessage = nil
        defer { isUploadingPicture = false }

        switch await userRepository.uploadProfilePicture(
            imageData: imageData,
            fileName: fileName
        ) {
        case .success(let response):
            if let currentUser = user {
                self.user = User(
                    id: currentUser.id,
                    fullName: currentUser.fullName,
                    email: currentUser.email,
                    profileImageUrl: response.profileImageUrl ?? currentUser.profileImageUrl,
                    department: currentUser.department,
                    institution: currentUser.institution,
                    rankNumber: currentUser.rankNumber,
                    level: currentUser.level,
                    totalXP: currentUser.totalXP,
                    xpToNextLevel: currentUser.xpToNextLevel,
                    xpProgressPercent: currentUser.xpProgressPercent,
                    performance: currentUser.performance,
                    badges: currentUser.badges,
                    certificates: currentUser.certificates
                )
            }

            successMessage = "Profile picture updated."
            return true

        case .failure(let error):
            errorMessage = error.errorDescription
            return false

        case .loading:
            return false
        }
    }

    public func updatePreference(type: String, value: String) async {
        isLoading = true
        errorMessage = nil
        successMessage = nil
        defer { isLoading = false }

        switch await userRepository.updateUserPreference(type: type, value: value) {
        case .success:
            preferences[type] = value
            successMessage = "Preference updated."

        case .failure(let error):
            errorMessage = error.errorDescription

        case .loading:
            break
        }
    }

    public func viewCertificate(cmid: Int) async {
        isLoading = true
        errorMessage = nil
        successMessage = nil
        defer { isLoading = false }

        switch await userRepository.viewCertificate(cmid: cmid) {
        case .success(let result):
            certificateViewResult = result

        case .failure(let error):
            errorMessage = error.errorDescription

        case .loading:
            break
        }
    }
    @discardableResult
    func changeLanguage(to language: String) async -> Bool {
        isLoading = true
        errorMessage = nil
        successMessage = nil
        defer { isLoading = false }

        switch await userRepository.setLanguage(language) {
        case .success:
            preferences["user_locale"] = language
            LocalizationManager.shared.setLanguage(language)
            successMessage = String(localized: "preference_updated")
            return true

        case .failure(let error):
            errorMessage = error.errorDescription
            return false

        case .loading:
            return false
        }
    }
    public func loadEditableProfileData() async {
        isLoading = true
        errorMessage = nil
        successMessage = nil
        defer { isLoading = false }

        switch await userRepository.loadEditableProfile() {
        case .success(let form):
            preferences["full_name"] = form.fullName
            preferences["avatar_url"] = form.avatarUrl
            preferences["user_designation"] = form.userDesignation
            preferences["batch_number"] = form.batchNumber
            preferences["academy_id"] = form.academyId
            preferences["email"] = form.email

            preferences["mobile_number"] = form.mobileNumber
            preferences["emergency_contact_name"] = form.emergencyContactName
            preferences["emergency_contact_relationship"] = form.emergencyContactRelationship
            preferences["emergency_contact_mobile"] = form.emergencyContactMobile

            preferences["user_locale"] = form.userLocale

            preferences["notif_assignments"] = form.notifAssignments ? "1" : "0"
            preferences["notif_courses"] = form.notifCourses ? "1" : "0"
            preferences["notif_announcements"] = form.notifAnnouncements ? "1" : "0"
            preferences["notif_certificates"] = form.notifCertificates ? "1" : "0"
            preferences["biometric_enabled"] = form.biometricEnabled ? "1" : "0"

        case .failure(let error):
            errorMessage = error.errorDescription

        case .loading:
            break
        }
    }

    public func saveProfileChanges(
        mobileNumber: String,
        emergencyName: String,
        emergencyRelationship: String,
        emergencyMobile: String,
        language: String,
        assignmentReminders: Bool,
        courseUpdates: Bool,
        academyAnnouncements: Bool,
        certificateNotifications: Bool
    ) async {
        isLoading = true
        errorMessage = nil
        successMessage = nil
        defer { isLoading = false }

        let request = ProfileUpdateRequest(
            mobileNumber: mobileNumber,
            emergencyContactName: emergencyName,
            emergencyContactRelationship: emergencyRelationship,
            emergencyContactMobile: emergencyMobile,
            userLocale: language,
            notifAssignments: assignmentReminders,
            notifCourses: courseUpdates,
            notifAnnouncements: academyAnnouncements,
            notifCertificates: certificateNotifications
        )

        switch await userRepository.updateUserProfile(request) {
        case .success(let form):
            preferences["mobile_number"] = form.mobileNumber
            preferences["emergency_contact_name"] = form.emergencyContactName
            preferences["emergency_contact_relationship"] = form.emergencyContactRelationship
            preferences["emergency_contact_mobile"] = form.emergencyContactMobile
            preferences["user_locale"] = form.userLocale
            preferences["notif_assignments"] = form.notifAssignments ? "1" : "0"
            preferences["notif_courses"] = form.notifCourses ? "1" : "0"
            preferences["notif_announcements"] = form.notifAnnouncements ? "1" : "0"
            preferences["notif_certificates"] = form.notifCertificates ? "1" : "0"

            LocalizationManager.shared.setLanguage(form.userLocale)
            successMessage = "Profile updated successfully."
            await loadProfile()

        case .failure(let error):
            errorMessage = error.errorDescription

        case .loading:
            break
        }
    }
}
