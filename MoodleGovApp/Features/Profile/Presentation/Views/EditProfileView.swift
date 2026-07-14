import SwiftUI
import PhotosUI
import Foundation

struct EditProfileView: View {
    @ObservedObject var profileVM: ProfileViewModel
    @StateObject private var localizationManager = LocalizationManager.shared
    
    @Environment(\.dismiss) private var dismiss
    @AppStorage("selected_language") private var selectedLanguage: String = "en"
    @AppStorage("notificationsEnabled") private var notificationsEnabled: Bool = true
    
    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var selectedProfileImageData: Data?
    @State private var showSavedToast = false
    
    @State private var mobileNumber: String = ""
    @State private var emergencyName: String = ""
    @State private var emergencyRelationship: String = ""
    @State private var emergencyMobile: String = ""
    
    @State private var assignmentReminders = true
    @State private var courseUpdates = true
    @State private var academyAnnouncements = true
    @State private var certificateNotifications = false
    @State private var biometricLogin = true
    private var isArabic: Bool { selectedLanguage == "ar" }
    private var contentAlignment: HorizontalAlignment { isArabic ? .trailing : .leading }
    private var textAlignment: TextAlignment { isArabic ? .trailing : .leading }
    private var layoutDirection: LayoutDirection { isArabic ? .rightToLeft : .leftToRight }
    private var user: User? { profileVM.user }
    
    var body: some View {
        ZStack(alignment: .top) {
            SPAColor.surface.ignoresSafeArea()
            
            ScrollView(showsIndicators: false) {
                VStack(spacing: 22) {
                    header
                    
                    personalInformationCard
                    emergencyContactCard
                    languageCard
                    notificationCard
                    securityCard
                    saveButton
                }
                .padding(.bottom, 28)
            }
            
            if showSavedToast {
                savedToast
                    .padding(.horizontal, 18)
                    .padding(.top, 70)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .navigationBarBackButtonHidden(true)
        .task {
            selectedLanguage = localizationManager.currentLanguage
            await profileVM.loadProfile()
            await profileVM.loadEditableProfileData()
            applySavedPreferences()
        }
        .onChange(of: selectedPhotoItem) { _, newItem in
            Task {
                if let data = try? await newItem?.loadTransferable(type: Data.self) {
                    selectedProfileImageData = data
                }
            }
        }
        .environment(\.locale, Locale(identifier: localizationManager.currentLanguage))
        .environment(\.layoutDirection, localizationManager.currentLanguage == "ar" ? .rightToLeft : .leftToRight)
        .id(localizationManager.currentLanguage)
    }
    
    private var header: some View {
        ZStack(alignment: .topLeading) {
            SPAHeaderBackground()
                .ignoresSafeArea(edges: .top)
            
            VStack(spacing: 14) {
                HStack {
                    Button { dismiss() } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(.white)
                            .frame(width: 42, height: 42)
                            .background(Color.white.opacity(0.15))
                            .clipShape(Circle())
                    }
                    Spacer()
                }
                .padding(.horizontal, 20)
                .padding(.top, 18)
                
                ZStack(alignment: .bottomTrailing) {
                    profileImage
                        .frame(width: 82, height: 82)
                        .clipShape(Circle())
                        .overlay(Circle().stroke(Color.white.opacity(0.9), lineWidth: 3))
                    
                    PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                        Image(systemName: "camera.fill")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.white)
                            .frame(width: 34, height: 34)
                            .background(SPAColor.gold)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.white, lineWidth: 2))
                    }
                }
                
                Text(user?.fullName.nilIfEmpty ?? "N/A")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(.white)
                
                Text(profileSubtitle)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.white.opacity(0.78))
                
                PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                    HStack(spacing: 8) {
                        Image(systemName: "photo.fill")
                        Text("Change Profile Photo")
                    }
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(.blue)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 10)
                    .background(Color.white)
                    .clipShape(Capsule())
                }
                .padding(.top, 2)
                .padding(.bottom, 30)
            }
            .frame(maxWidth: .infinity)
        }
        .clipShape(.rect(bottomLeadingRadius: 28, bottomTrailingRadius: 28))
    }
    
    private var profileSubtitle: String {
        let department = user?.department?.nilIfEmpty
        let institution = user?.institution?.nilIfEmpty
        
        switch (department, institution) {
        case let (.some(department), .some(institution)):
            return "\(department) · \(institution)"
        case let (.some(department), nil):
            return department
        case let (nil, .some(institution)):
            return institution
        default:
            return "N/A"
        }
    }
    
    @ViewBuilder
    private var profileImage: some View {
        if let selectedProfileImageData,
           let uiImage = UIImage(data: selectedProfileImageData) {
            Image(uiImage: uiImage)
                .resizable()
                .scaledToFill()
        } else if let urlString = user?.profileImageUrl,
                  let url = cacheBustedURL(urlString) {
            AsyncImage(url: url) { image in
                image.resizable().scaledToFill()
            } placeholder: {
                Image("Avatar").resizable().scaledToFill()
            }
        } else {
            Image("Avatar")
                .resizable()
                .scaledToFill()
        }
    }
    
    private func cacheBustedURL(_ value: String?) -> URL? {
        guard let value, !value.isEmpty else { return nil }
        let separator = value.contains("?") ? "&" : "?"
        return URL(string: "\(value)\(separator)t=\(Int(Date().timeIntervalSince1970))")
    }

    private func normalizedProfileJPEG(from data: Data) -> Data? {
        guard let sourceImage = UIImage(data: data) else { return nil }

        let side: CGFloat = 512
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        format.preferredRange = .standard

        let renderer = UIGraphicsImageRenderer(size: CGSize(width: side, height: side), format: format)

        let renderedImage = renderer.image { context in
            UIColor.white.setFill()
            context.fill(CGRect(x: 0, y: 0, width: side, height: side))

            let originalSize = sourceImage.size
            let scale = max(side / originalSize.width, side / originalSize.height)
            let scaledSize = CGSize(
                width: originalSize.width * scale,
                height: originalSize.height * scale
            )

            let origin = CGPoint(
                x: (side - scaledSize.width) / 2,
                y: (side - scaledSize.height) / 2
            )

            sourceImage.draw(in: CGRect(origin: origin, size: scaledSize))
        }

        return renderedImage.jpegData(compressionQuality: 0.75)
    }
    
    private var savedToast: some View {
        HStack(spacing: 14) {
            Circle()
                .fill(SPAColor.gold.opacity(0.22))
                .frame(width: 44, height: 44)
                .overlay(Image(systemName: "person.text.rectangle.fill").foregroundColor(SPAColor.gold))
            
            VStack(alignment: .leading, spacing: 3) {
                Text("Profile Updated")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(SPAColor.textPrimary)
                Text("Your changes have been saved successfully")
                    .font(.system(size: 12))
                    .foregroundColor(SPAColor.textSecondary)
            }
            Spacer()
        }
        .padding(16)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .shadow(color: .black.opacity(0.15), radius: 12, x: 0, y: 4)
    }
    
    private var personalInformationCard: some View {
        EditProfileCard(
            icon: "person.text.rectangle.fill",
            iconColor: SPAColor.navyMid,
            title: "Personal Information",
            subtitle: "Read-only fields are locked by the academy",
            topAccent: SPAColor.navyMid
        ) {
            if let fullName = user?.fullName.nilIfEmpty {
                LockedField(label: "FULL NAME", icon: "person.fill", text: fullName)
            }

            if let academyID = profileVM.preferences["academy_id"]?.nilIfEmpty {
                LockedField(label: "ACADEMY ID", icon: "number", text: academyID)
            }

            if let batchNumber = profileVM.preferences["batch_number"]?.nilIfEmpty {
                LockedField(label: "BATCH", icon: "person.3.fill", text: batchNumber)
            }

            if user?.email.nilIfEmpty != nil || mobileNumber.nilIfEmpty != nil {
                HStack {
                    Rectangle().fill(SPAColor.divider).frame(height: 1)
                    Text("EDITABLE")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(SPAColor.textSecondary)
                    Rectangle().fill(SPAColor.divider).frame(height: 1)
                }
                .padding(.vertical, 4)
            }

            if let email = user?.email.nilIfEmpty {
                EditableField(
                    label: "EMAIL ADDRESS",
                    icon: "envelope.fill",
                    text: .constant(email),
                    isEditable: false
                )
            }

            if mobileNumber.nilIfEmpty != nil {
                EditableField(
                    label: "MOBILE NUMBER",
                    icon: "phone.fill",
                    text: $mobileNumber
                )
            }
        }
    }
    
    @ViewBuilder
    private var emergencyContactCard: some View {
        if emergencyName.nilIfEmpty != nil || emergencyRelationship.nilIfEmpty != nil || emergencyMobile.nilIfEmpty != nil {
            EditProfileCard(
                icon: "heart.text.square.fill",
                iconColor: .red.opacity(0.75),
                title: "Emergency Contact",
                subtitle: "Used in case of urgent situations",
                topAccent: .green
            ) {
                if emergencyName.nilIfEmpty != nil {
                    EditableField(label: "CONTACT NAME", icon: "person.fill", text: $emergencyName)
                }

                if emergencyRelationship.nilIfEmpty != nil {
                    EditableField(label: "RELATIONSHIP", icon: "person.2.fill", text: $emergencyRelationship)
                }

                if emergencyMobile.nilIfEmpty != nil {
                    EditableField(label: "MOBILE NUMBER", icon: "phone.fill", text: $emergencyMobile)
                }
            }
        }
    }
    
    var languageCard: some View {
          VStack(alignment: contentAlignment, spacing: 16) {
              HStack(spacing: 10) {
                  Image(systemName: "translate")
                      .font(.system(size: 17, weight: .bold))
                      .foregroundColor(.white)

                  Text("language")
                      .font(.system(size: 16, weight: .bold))
                      .foregroundColor(.white)
              }
              .frame(maxWidth: .infinity, alignment: isArabic ? .trailing : .leading)

              HStack(spacing: 0) {
                  languageSegment(title: "English", code: "en")
                  languageSegment(title: "العربية", code: "ar")
              }
              .padding(4)
              .background(Color.white)
              .clipShape(Capsule())
          }
          .padding(18)
          .background(SPAColor.navyMid)
          .clipShape(RoundedRectangle(cornerRadius: 22))
      }

      private func languageSegment(title: String, code: String) -> some View {
          Button {
              Task { await updateLanguageSelection(to: code) }
          } label: {
              Text(title)
                  .font(.system(size: 13, weight: .bold))
                  .foregroundColor(selectedLanguage == code ? .white : SPAColor.textSecondary)
                  .frame(maxWidth: .infinity)
                  .padding(.vertical, 10)
                  .background(selectedLanguage == code ? SPAColor.gold : Color.clear)
                  .clipShape(Capsule())
          }
          .buttonStyle(.plain)
          .disabled(profileVM.isLoading)
      }

    @MainActor
    private func updateLanguageSelection(to code: String) async {
        let normalizedLanguage = normalizedLanguageCode(code)
        guard selectedLanguage != normalizedLanguage else { return }

        let previousLanguage = selectedLanguage
        selectedLanguage = normalizedLanguage
        localizationManager.setLanguage(normalizedLanguage)

        let didUpdateLanguage = await profileVM.changeLanguage(to: normalizedLanguage)
        if didUpdateLanguage {
            UserDefaults.standard.removeObject(forKey: "pending_api_language")
        } else {
            selectedLanguage = previousLanguage
            localizationManager.setLanguage(previousLanguage)
        }
    }

    private var notificationCard: some View {
        EditProfileCard(
            icon: "bell.fill",
            iconColor: SPAColor.navyMid,
            title: "Notification Preferences",
            subtitle: "Control what alerts you receive",
            showTopAccent: false
        ) {
            PreferenceToggleRow(icon: "doc.text.fill", title: "Assignment Reminders", subtitle: "Deadlines & due dates", isOn: $assignmentReminders)
            Divider().padding(.leading, 56)
            PreferenceToggleRow(icon: "book.fill", title: "Course Updates", subtitle: "New content & materials", isOn: $courseUpdates)
            Divider().padding(.leading, 56)
            PreferenceToggleRow(icon: "megaphone.fill", title: "Academy Announcements", subtitle: "Official academy news", isOn: $academyAnnouncements)
            Divider().padding(.leading, 56)
            PreferenceToggleRow(icon: "rosette", title: "Certificate Notifications", subtitle: "Issuance & approvals", isOn: $certificateNotifications)
        }
    }
    
    private var securityCard: some View {
        VStack(spacing: 0) {
            NavigationLink {
                ForgotPasswordView(viewModel: AppAssembly.shared.makeForgotPasswordViewModel())
                  } label: {
                      SecurityNavRow(
                          icon: "key.fill",
                          title: "Change Password",
                          subtitle: "Last changed 30 days ago",
                          showToggle: false,
                          isOn: .constant(false)
                      )
                  }
                  .buttonStyle(.plain)

            Divider().padding(.leading, 68)

            SecurityNavRow(
                icon: "touchid",
                title: "Biometric Login",
                subtitle: "Face ID / Fingerprint",
                showToggle: true,
                isOn: $biometricLogin
            )
        }
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .shadow(color: .black.opacity(0.08), radius: 8, x: 0, y: 3)
        .padding(.horizontal, 20)
    }
    

    private var saveButton: some View {
        Button {
            Task { await saveChanges() }
        } label: {
            HStack(spacing: 8) {
                if profileVM.isUploadingPicture || profileVM.isLoading {
                    ProgressView().tint(.white)
                } else {
                    Image(systemName: "checkmark")
                    Text("Save Changes")
                }
            }
            .font(.system(size: 16, weight: .bold))
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
            .background(SPAColor.gold)
            .clipShape(RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(.plain)
        .disabled(profileVM.isUploadingPicture || profileVM.isLoading)
        .padding(.horizontal, 20)
    }
    
    private func saveChanges() async {
        if let selectedProfileImageData {
            if let jpegData = normalizedProfileJPEG(from: selectedProfileImageData) {
                print("PROFILE PHOTO DEBUG normalized JPEG size:", jpegData.count)

                let uploadSucceeded = await profileVM.uploadProfilePicture(
                    imageData: jpegData,
                    fileName: "avatar.jpg"
                )

                // Refetch only after Moodle confirms core_user_update_picture succeeded.
                // If the apply step returns success=false, keep the current image visible.
                if uploadSucceeded {
                    await profileVM.loadProfile()
                }
            }

            self.selectedProfileImageData = nil
            self.selectedPhotoItem = nil
        }
        
      
        UserDefaults.standard.set(selectedLanguage, forKey: "pending_api_language")

        await profileVM.saveProfileChanges(
            mobileNumber: mobileNumber,
            emergencyName: emergencyName,
            emergencyRelationship: emergencyRelationship,
            emergencyMobile: emergencyMobile,
            language: selectedLanguage,
            assignmentReminders: assignmentReminders,
            courseUpdates: courseUpdates,
            academyAnnouncements: academyAnnouncements,
            certificateNotifications: certificateNotifications
        )

        LocalizationManager.shared.setLanguage(selectedLanguage)
        
        notificationsEnabled = assignmentReminders || courseUpdates || academyAnnouncements || certificateNotifications
        
        withAnimation { showSavedToast = true }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            withAnimation { showSavedToast = false }
        }
    }
    
    private func normalizedLanguageCode(_ language: String?) -> String {
        language == "ar" ? "ar" : "en"
    }
    
    private func applySavedPreferences() {
        mobileNumber = profileVM.preferences["mobile_number"] ?? ""
        
        emergencyName = profileVM.preferences["emergency_contact_name"] ?? ""
        emergencyRelationship = profileVM.preferences["emergency_contact_relationship"] ?? ""
        emergencyMobile = profileVM.preferences["emergency_contact_mobile"] ?? ""
        
        selectedLanguage = normalizedLanguageCode(profileVM.preferences["user_locale"])
        localizationManager.setLanguage(selectedLanguage)
        
        assignmentReminders = (profileVM.preferences["notif_assignments"] ?? "1") == "1"
        courseUpdates = (profileVM.preferences["notif_courses"] ?? "1") == "1"
        academyAnnouncements = (profileVM.preferences["notif_announcements"] ?? "0") == "1"
        certificateNotifications = (profileVM.preferences["notif_certificates"] ?? "1") == "1"
        
        biometricLogin = (profileVM.preferences["biometric_enabled"] ?? "0") == "1"
    }
    
    private struct EditProfileCard<Content: View>: View {
        let icon: String
        let iconColor: Color
        let title: LocalizedStringKey
        let subtitle: LocalizedStringKey
        var topAccent: Color = SPAColor.navyMid
        var showTopAccent: Bool = true
        @ViewBuilder let content: Content
        
        var body: some View {
            VStack(spacing: 0) {
                if showTopAccent {
                    Rectangle()
                        .fill(topAccent)
                        .frame(height: 3)
                }
                
                HStack(spacing: 12) {
                    Circle()
                        .fill(iconColor.opacity(0.18))
                        .frame(width: 44, height: 44)
                        .overlay(Image(systemName: icon).foregroundColor(iconColor))
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text(title)
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(SPAColor.textPrimary)
                        Text(subtitle)
                            .font(.system(size: 12))
                            .foregroundColor(SPAColor.textSecondary)
                    }
                    Spacer()
                }
                .padding(16)
                
                Divider()
                
                VStack(spacing: 14) {
                    content
                }
                .padding(16)
            }
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .shadow(color: .black.opacity(0.08), radius: 8, x: 0, y: 3)
            .padding(.horizontal, 20)
        }
    }
    
    private struct LockedField: View {
        let label: LocalizedStringKey
        let icon: String
        let text: String
        
        var body: some View {
            VStack(alignment: .leading, spacing: 8) {
                Text(label)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(SPAColor.textSecondary)
                
                HStack(spacing: 10) {
                    Image(systemName: icon)
                        .foregroundColor(SPAColor.textSecondary)
                        .frame(width: 18)
                    Text(text)
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(SPAColor.textPrimary)
                    Spacer()
                    Image(systemName: "lock.fill")
                        .font(.system(size: 12))
                        .foregroundColor(SPAColor.textSecondary)
                }
                .padding(14)
                .background(Color(.systemGray6))
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(SPAColor.divider, lineWidth: 1))
            }
        }
    }
    
    private struct EditableField: View {
        let label: LocalizedStringKey
        let icon: String
        @Binding var text: String
        var isEditable: Bool = true
        var trailingSystemIcon: String? = nil
        
        var body: some View {
            VStack(alignment: .leading, spacing: 8) {
                Text(label)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(SPAColor.textSecondary)
                
                HStack(spacing: 10) {
                    Image(systemName: icon)
                        .foregroundColor(SPAColor.gold)
                        .frame(width: 18)
                    
                    TextField("", text: $text)
                        .disabled(!isEditable)
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(SPAColor.textPrimary)
                    
                    if let trailingSystemIcon {
                        Image(systemName: trailingSystemIcon)
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(SPAColor.navyMid)
                    }
                }
                .padding(14)
                .background(Color.white)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(SPAColor.divider, lineWidth: 1))
            }
        }
    }
    
    private struct PreferenceToggleRow: View {
        let icon: String
        let title: LocalizedStringKey
        let subtitle: LocalizedStringKey
        @Binding var isOn: Bool
        
        var body: some View {
            HStack(spacing: 12) {
                Circle()
                    .fill(SPAColor.navyMid)
                    .frame(width: 42, height: 42)
                    .overlay(Image(systemName: icon).foregroundColor(.white))
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(SPAColor.textPrimary)
                    Text(subtitle)
                        .font(.system(size: 12))
                        .foregroundColor(SPAColor.textSecondary)
                }
                
                Spacer()
                
                Toggle("", isOn: $isOn)
                    .labelsHidden()
                    .tint(SPAColor.navyMid)
            }
            .padding(.vertical, 10)
        }
    }
    
    private struct SecurityNavRow: View {
        let icon: String
        let title: LocalizedStringKey
        let subtitle: LocalizedStringKey
        let showToggle: Bool
        @Binding var isOn: Bool
        
        var body: some View {
            HStack(spacing: 12) {
                Circle()
                    .fill(SPAColor.navyMid)
                    .frame(width: 42, height: 42)
                    .overlay(Image(systemName: icon).foregroundColor(.white))
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(SPAColor.textPrimary)
                    Text(subtitle)
                        .font(.system(size: 12))
                        .foregroundColor(SPAColor.textSecondary)
                }
                
                Spacer()
                
                if showToggle {
                    Toggle("", isOn: $isOn)
                        .labelsHidden()
                        .tint(SPAColor.navyMid)
                } else {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(SPAColor.textSecondary)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
        }
    }

}
