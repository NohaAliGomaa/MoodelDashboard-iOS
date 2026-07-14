import SwiftUI
import PhotosUI
import SafariServices

struct ProfileView: View {
    @StateObject private var profileVM = AppAssembly.shared.makeProfileViewModel()
    @StateObject private var authVM = AppAssembly.shared.makeLoginViewModel()
    @StateObject private var languageManager = LocalizationManager.shared
    @EnvironmentObject private var session: AppSession

    @AppStorage("selected_language") private var selectedLanguage: String = "en"
    @AppStorage("notificationsEnabled") private var notificationsEnabled: Bool = true

    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var selectedProfileImageData: Data?

    private var activeLanguage: String {
        languageManager.currentLanguage
    }

    private var activeLayoutDirection: LayoutDirection {
        activeLanguage == "ar" ? .rightToLeft : .leftToRight
    }

    private var languageBinding: Binding<String> {
        Binding(
            get: { languageManager.currentLanguage },
            set: { newValue in
                languageManager.setLanguage(newValue)
                selectedLanguage = languageManager.currentLanguage
            }
        )
    }

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                ZStack(alignment: .top) {
                    SPAColor.surface.ignoresSafeArea()

                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 0) {
                            if let user = profileVM.user {
                                ProfileHeaderView(
                                    user: user,
                                    selectedPhotoItem: $selectedPhotoItem
                                  
                                )
                                .id("profileHeader")
                            } else {
                                ProfileHeaderPlaceholderView()
                                    .id("profileHeader")
                            }

                            VStack(spacing: 24) {
                                PerformanceOverviewSection(
                                    performance: profileVM.user?.performance
                                )

                                BadgesSection(
                                    badges: profileVM.user?.badges ?? []
                                )

                                ProfileCertificatesSection(
                                    certificates: profileVM.certificates,
                                    profileVM: profileVM
                                )

                                SettingsSection(
                                    notificationsEnabled: $notificationsEnabled,
                                    selectedLanguage: languageBinding,
                                    profileVM: profileVM
                                )

                                SecuritySection()

                                Button {
                                    Task { await authVM.logout() }
                                } label: {
                                    HStack(spacing: 8) {
                                        Image(systemName: "rectangle.portrait.and.arrow.right")
                                        Text("Log Out")
                                    }
                                    .font(.system(size: 15, weight: .bold))
                                    .foregroundColor(.white)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 14)
                                    .background(SPAColor.gold)
                                    .cornerRadius(12)
                                }
                                .buttonStyle(.plain)
                                .padding(.horizontal, 20)
                                .padding(.bottom, 90)
                            }
                            .padding(.top, 24)
                        }
                    }
                }
            }
            .navigationBarHidden(true)
        }
        .environment(\.locale, languageManager.currentLocale)
        .environment(\.layoutDirection, languageManager.currentLayoutDirection)
        .id(languageManager.currentLanguage)
        .enableSwipeBack()
        .task {
            selectedLanguage = languageManager.currentLanguage
            await profileVM.loadProfile()
            session.refreshOfflineStatus()
        }
        .refreshOnReconnect(screenName: "Profile") {
            guard !profileVM.isLoading else {
                print("[Connectivity] reconnect refresh skipped: request already running")
                return
            }
            await profileVM.loadProfile()
            session.refreshOfflineStatus()
        }
        .onChange(of: languageManager.currentLanguage) { _, newLanguage in
            selectedLanguage = newLanguage
        }
        .onChange(of: selectedPhotoItem) { _, newItem in
            Task {
                if let data = try? await newItem?.loadTransferable(type: Data.self) {
                    selectedProfileImageData = data
                }
            }
        }
    }
}
