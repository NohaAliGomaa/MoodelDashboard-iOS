import SwiftUI
import PhotosUI
import SafariServices

// MARK: - Security

struct SecuritySection: View {

    private let forgotPasswordVM = AppAssembly.shared.makeForgotPasswordViewModel()

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionTitleOnly(title: "Security")

            VStack(spacing: 0) {
                NavigationLink {
                    ForgotPasswordView(viewModel: forgotPasswordVM)
                } label: {
                    SettingRowLayout(
                        systemIcon: "shield.fill",
                        title: "Change Password",
                        value: "",
                        showChevron: true
                    )
                }
                .buttonStyle(.plain)
            }
            .background(Color.white)
            .cornerRadius(20)
            .shadow(color: .black.opacity(0.07), radius: 8, x: 0, y: 3)
            .padding(.horizontal, 20)
        }
    }
}
