import SwiftUI
import PhotosUI
import SafariServices

struct LanguageSelectionSheet: View {
    @Binding var selectedLanguage: String
    @ObservedObject var profileVM: ProfileViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Choose Language")
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(SPAColor.textPrimary)

            languageButton(title: "English", code: "en")
            languageButton(title: "العربية", code: "ar")

            Spacer()
        }
        .padding(20)
    }

    private func languageButton(title: String, code: String) -> some View {
        Button {
            LocalizationManager.shared.setLanguage(code)
            selectedLanguage = code

            Task {
                _ = await profileVM.changeLanguage(to: code)
            }

            dismiss()
        } label: {
            HStack {
                Text(title)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(SPAColor.textPrimary)

                Spacer()

                if selectedLanguage == code {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(SPAColor.gold)
                }
            }
            .padding()
            .background(Color(.systemGray6))
            .cornerRadius(12)
        }
        .buttonStyle(.plain)
    }
}
