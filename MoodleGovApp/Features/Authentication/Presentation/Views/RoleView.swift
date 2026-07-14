import SwiftUI

struct RoleView: View {
    @ObservedObject private var vm: ProfileViewModel
    @StateObject private var localizationManager = LocalizationManager.shared

    @State private var selectedLanguage: String = LocalizationManager.shared.currentLanguage
    @State private var navigateToLogin: Bool = false

    init(profileViewModel: ProfileViewModel) {
        self.vm = profileViewModel
    }

    private var isArabic: Bool { selectedLanguage == "ar" }
    private var contentAlignment: HorizontalAlignment { isArabic ? .trailing : .leading }
    private var textAlignment: TextAlignment { isArabic ? .trailing : .leading }
    private var layoutDirection: LayoutDirection { isArabic ? .rightToLeft : .leftToRight }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .top) {
                SPAColor.surface.ignoresSafeArea()

                VStack(spacing: 0) {
                    headerBanner

                    Spacer(minLength: 16)

                    VStack(spacing: 20) {
                        languageCard
                        illustration
                        Spacer(minLength: 20)
                        securityCard
                        continueButton
                    }
                    .padding(.horizontal, 20)
                }
            }
            .enableSwipeBack()
        .environment(\.layoutDirection, layoutDirection)
            .environment(\.locale, Locale(identifier: selectedLanguage))
            .id(selectedLanguage)
            .onAppear {
                selectedLanguage = localizationManager.currentLanguage
            }
            .onChange(of: localizationManager.currentLanguage) { _, newLanguage in
                selectedLanguage = newLanguage
            }
            .navigationDestination(isPresented: $navigateToLogin) {
                AuthLoginView()
            }
        }
    }
    private var headerBanner: some View {
        ZStack(alignment: .topLeading) {
            SPAHeaderBackground()
                .ignoresSafeArea(edges: .top)

            VStack(alignment: contentAlignment, spacing: 0) {
                HStack(spacing: 10) {
                    AcademyLogoImage(size: 38)

                    Text("sharjah_police_academy")
                        .font(SPFont.label())
                        .foregroundColor(.white)
                        .tracking(0.5)

                    Spacer()
                }
                .frame(maxWidth: .infinity, alignment: isArabic ? .trailing : .leading)
                .padding(.top, 24)

                VStack(alignment: contentAlignment, spacing: 6) {
                    Text("welcome_to")
                        .font(SPFont.headingXL())
                        .foregroundColor(.white)
                        .multilineTextAlignment(textAlignment)

                    Text("training_platform")
                        .font(SPFont.headingL())
                        .foregroundColor(.white)
                        .multilineTextAlignment(textAlignment)
                }
                .padding(.top, 28)

                Text("language_selection_description")
                    .font(SPFont.bodyPrimary())
                    .foregroundColor(.white)
                    .padding(.top, 12)
                    .multilineTextAlignment(textAlignment)
                    .fixedSize(horizontal: false, vertical: true)

                VStack(alignment: contentAlignment, spacing: 8) {
                    SizeStepProgressHeaderRow(isArabic: isArabic)

                    GeometryReader { geo in
                        ZStack(alignment: isArabic ? .trailing : .leading) {
                            RoundedRectangle(cornerRadius: 3)
                                .fill(Color.white.opacity(0.25))
                                .frame(height: 5)

                            RoundedRectangle(cornerRadius: 3)
                                .fill(SPAColor.gold.opacity(0.75))
                                .frame(width: geo.size.width * 0.50, height: 5)
                        }
                    }
                    .frame(height: 5)
                }
                .padding(.top, 28)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 22)
        }
        .frame(height: 276)
        .clipShape(.rect(bottomLeadingRadius: 22, bottomTrailingRadius: 22))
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
            selectedLanguage = code
            localizationManager.setLanguage(code)
            // The API preference is still saved from Continue, then repeated after login when a user token exists.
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
    }

    private var illustration: some View {
        HStack {
            Spacer()
            AcademyLogoImage(size: 166)
            Spacer()
        }
        .padding(.vertical, 12)
    }

    private var securityCard: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(SPAColor.success.opacity(0.15))
                .frame(width: 40, height: 40)
                .overlay(Image("safe").foregroundColor(SPAColor.success))

            VStack(alignment: contentAlignment, spacing: 2) {
                Text("security_privacy")
                    .font(SPFont.titleCard())
                    .foregroundColor(SPAColor.textPrimary)
                    .multilineTextAlignment(textAlignment)

                Text("encrypted_monitored")
                    .font(SPFont.bodySecondary())
                    .foregroundColor(SPAColor.textSecondary)
                    .multilineTextAlignment(textAlignment)
            }

            Spacer()
        }
        .padding(14)
        .background(Color.white)
        .cornerRadius(16)
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(SPAColor.divider, lineWidth: 1))
    }

    private var continueButton: some View {
        Button {
            Task { await saveLanguageAndContinue() }
        } label: {
            HStack {
                if vm.isLoading {
                    ProgressView().tint(.white)
                } else {
                    Text("continue_button")
                    Image(systemName: isArabic ? "arrow.left" : "arrow.right")
                }
            }
            .font(SPFont.titleCard())
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(SPAColor.gold)
            .cornerRadius(14)
        }
        .disabled(vm.isLoading)
        .buttonStyle(.plain)
    }

    @MainActor
    private func saveLanguageAndContinue() async {
        // Used by RealAPIService.login after /login/token.php succeeds, so the
        // first authenticated profile/dashboard requests come back localized.
        UserDefaults.standard.set(selectedLanguage, forKey: "pending_api_language")

        // Apply local UI language now.
        localizationManager.setLanguage(selectedLanguage)

        // If a token already exists, also save the preference immediately using
        // the Set Language endpoint: local_mobileapi_update_user_profile save=1.
        _ = await vm.changeLanguage(to: selectedLanguage)

        navigateToLogin = true
    }
}
