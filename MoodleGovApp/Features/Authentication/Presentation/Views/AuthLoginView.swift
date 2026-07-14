import SwiftUI

struct AuthLoginView: View {
    @StateObject private var vm = AppAssembly.shared.makeLoginViewModel()
    @EnvironmentObject private var session: AppSession
    @Environment(\.dismiss) private var dismiss

    @State private var isPasswordVisible = false
    @State private var rememberMe = false
    @State private var showForgotPassword = false

    // Saved remember-me values.
    // For production, password should ideally be saved in Keychain.
    @AppStorage("login_remember_me") private var savedRememberMe: Bool = false
    @AppStorage("login_saved_username") private var savedUsername: String = ""
    @AppStorage("login_saved_password") private var savedPassword: String = ""

    // Grabs the selected language globally to apply dynamic layout/translation.
    @AppStorage("selected_language") private var selectedLanguage: String = "en"

    private var isArabic: Bool {
        selectedLanguage == "ar"
    }

    var body: some View {
        NavigationView {
            ZStack(alignment: .top) {
                SPAColor.surface

                VStack(spacing: 0) {
                    headerBanner

                    VStack(spacing: 8) {
                        formCard
                        supportLink
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 40)
                }
            }
            .navigationBarHidden(true)
            .dynamicLocalization(language: selectedLanguage)
            .onAppear {
                loadRememberedCredentials()
            }
            .onChange(of: rememberMe) { newValue in
                if !newValue {
                    clearRememberedCredentials()
                }
            }
        }
        .environment(\.layoutDirection, isArabic ? .rightToLeft : .leftToRight)
        .environment(\.locale, Locale(identifier: selectedLanguage))
    }

    // MARK: Header
    private var headerBanner: some View {
        ZStack(alignment: .bottom) {
            SPAHeaderBackground()
            Spacer()

            VStack(alignment: .leading, spacing: 8) {
                HStack {
//                    backButton

                    HStack(spacing: 6) {
                        AcademyLogoImage(size: 30)

                        Text("login_academy_name")
                            .font(SPFont.label())
                            .foregroundColor(.white)
                            .tracking(0.5)
                    }

                    Spacer()
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 12)
                // Keep the navigation/back button physically on the left even when Arabic is selected.
                .environment(\.layoutDirection, .leftToRight)

                VStack(alignment: .leading, spacing: 8) {
                    Text("login_welcome_title")
                        .font(SPFont.headingXL())
                        .foregroundColor(.white)

                    Text("login_welcome_subtitle")
                        .font(SPFont.bodyPrimary())
                        .foregroundColor(.white.opacity(0.75))
                }
                .padding(.horizontal, 24)
                .padding(.top, 12)

                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("login_step")
                            .font(SPFont.labelCategory())
                            .foregroundColor(.white.opacity(0.7))
                            .tracking(1)

                        Spacer()

                        Text("100%")
                            .font(SPFont.labelCategory())
                            .foregroundColor(.white.opacity(0.7))
                    }

                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            RoundedRectangle(cornerRadius: 2)
                                .fill(Color.white.opacity(0.2))
                                .frame(height: 4)

                            RoundedRectangle(cornerRadius: 2)
                                .fill(SPAColor.gold)
                                .frame(width: geo.size.width, height: 4)
                        }
                    }
                    .frame(height: 4)
                }
                .padding(.horizontal, 32)
                .padding(.top, 24)
                .padding(.bottom, 24)
            }

            Spacer()
        }
        .frame(height: 280)
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .ignoresSafeArea(edges: .top)
    }

//    private var backButton: some View {
//        Button {
//            dismiss()
//        } label: {
//            Image(systemName: "chevron.left")
//                .font(.system(size: 16, weight: .semibold))
//                .foregroundColor(.white)
//                .frame(width: 36, height: 36)
//                .background(Color.white.opacity(0.15))
//                .clipShape(Circle())
//        }
//        .buttonStyle(.plain)
//    }

    // MARK: Form Card
    private var formCard: some View {
        VStack(alignment: .leading, spacing: 20) {
            // Username
            VStack(alignment: .leading, spacing: 6) {
                Text("login_username")
                    .font(SPFont.label())
                    .foregroundColor(SPAColor.textPrimary)

                HStack(spacing: 10) {
                    Image(systemName: "person")
                        .foregroundColor(SPAColor.textSecondary)
                        .frame(width: 18)

                    TextField(String(localized: "login_username_placeholder"), text: $vm.username)
                        .font(SPFont.bodyPrimary())
                        .foregroundColor(SPAColor.textPrimary)
                        .textInputAutocapitalization(.never)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                }
                .padding(13)
                .background(SPAColor.cardBG)
                .cornerRadius(10)
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(SPAColor.divider, lineWidth: 1)
                )
            }

            // Password
            VStack(alignment: .leading, spacing: 6) {
                Text("login_password")
                    .font(SPFont.label())
                    .foregroundColor(SPAColor.textPrimary)

                HStack(spacing: 10) {
                    Image(systemName: "lock")
                        .foregroundColor(SPAColor.textSecondary)
                        .frame(width: 18)

                    Group {
                        if isPasswordVisible {
                            TextField("", text: $vm.password)
                        } else {
                            SecureField("", text: $vm.password)
                        }
                    }
                    .font(SPFont.bodyPrimary())
                    .foregroundColor(SPAColor.textPrimary)

                    Spacer()

                    Button(action: { isPasswordVisible.toggle() }) {
                        Image(systemName: isPasswordVisible ? "eye" : "eye.slash")
                            .foregroundColor(SPAColor.textSecondary)
                            .font(.system(size: 16))
                    }
                    .buttonStyle(.plain)
                }
                .padding(13)
                .background(SPAColor.cardBG)
                .cornerRadius(10)
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(SPAColor.divider, lineWidth: 1)
                )
            }

            // Error
            if let err = vm.errorMessage {
                Text(err)
                    .font(SPFont.bodySecondary())
                    .foregroundColor(SPAColor.warning)
            }

            // Remember me + Forgot
            HStack {
                Button {
                    rememberMe.toggle()
                } label: {
                    HStack(spacing: 8) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 4)
                                .stroke(rememberMe ? SPAColor.navyMid : SPAColor.divider, lineWidth: 1.5)
                                .frame(width: 18, height: 18)

                            if rememberMe {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundColor(SPAColor.navyMid)
                            }
                        }

                        Text("login_remember_me")
                            .font(SPFont.bodySecondary())
                            .foregroundColor(SPAColor.textSecondary)
                    }
                }
                .buttonStyle(.plain)

                Spacer()

                Button {
                    showForgotPassword = true
                } label: {
                    Text("login_forgot_password")
                        .font(SPFont.bodySecondary())
                        .foregroundColor(SPAColor.navyMid)
                }
                .buttonStyle(.plain)
            }

            // Login button
            Button {
                Task {
                    await performLogin()
                }
            } label: {
                ZStack {
                    if vm.isLoading {
                        ProgressView().tint(.white)
                    } else {
                        Text("login_button")
                            .font(SPFont.headingL())
                            .foregroundColor(.white)
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(height: 52)
                .background(SPAColor.gold)
                .cornerRadius(12)
            }
            .disabled(vm.isLoading)
            .buttonStyle(.plain)
        }
        .navigationDestination(isPresented: $showForgotPassword) {
            ForgotPasswordView(
                viewModel: AppAssembly.shared.makeForgotPasswordViewModel()
            )
        }
        .padding(20)
        .background(SPAColor.cardBG)
        .cornerRadius(18)
        .shadow(color: Color.black.opacity(0.06), radius: 12, x: 0, y: 44)
    }

    // MARK: Remember Me
    @MainActor
    private func performLogin() async {
        await vm.login()

        // Save only after a successful login.
        // LoginViewModel currently exposes errors through errorMessage.
        if vm.errorMessage == nil {
            if rememberMe {
                savedRememberMe = true
                savedUsername = vm.username
                savedPassword = vm.password
            } else {
                clearRememberedCredentials()
            }
        }
    }

    private func loadRememberedCredentials() {
        rememberMe = savedRememberMe

        guard savedRememberMe else { return }

        if vm.username.isEmpty {
            vm.username = savedUsername
        }

        if vm.password.isEmpty {
            vm.password = savedPassword
        }
    }

    private func clearRememberedCredentials() {
        savedRememberMe = false
        savedUsername = ""
        savedPassword = ""
    }

    // MARK: Secure Notice
    private var secureNotice: some View {
        HStack(alignment: .top, spacing: 12) {
            ZStack {
                Circle()
                    .stroke(SPAColor.navyMid.opacity(0.3), lineWidth: 1.5)
                    .frame(width: 32, height: 32)

                Image(systemName: "questionmark")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(SPAColor.navyMid)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("login_secure_title")
                    .font(SPFont.label())
                    .foregroundColor(SPAColor.textPrimary)

                Text("login_secure_body")
                    .font(SPFont.bodySecondary())
                    .foregroundColor(SPAColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(14)
        .background(SPAColor.cardBG)
        .cornerRadius(14)
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(SPAColor.divider, lineWidth: 1)
        )
    }

    // MARK: Support Link
    private var supportLink: some View {
        HStack(spacing: 4) {
            Text("login_need_help")
                .font(SPFont.bodySecondary())
                .foregroundColor(SPAColor.textSecondary)

            Button(action: {}) {
                Text("login_contact_support")
                    .font(SPFont.bodySecondary())
                    .foregroundColor(SPAColor.navyMid)
                    .underline()
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity)
        .padding(.bottom, 24)
    }
}
