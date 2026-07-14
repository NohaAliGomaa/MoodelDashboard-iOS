import SwiftUI
import PhotosUI
import SafariServices

struct SettingRowLayout: View {
    let systemIcon: String
    let title: LocalizedStringKey
    let value: String
    var showChevron: Bool = false

    var body: some View {
        HStack(spacing: 14) {
            Circle()
                .fill(SPAColor.navyMid)
                .frame(width: 44, height: 44)
                .overlay(
                    Image(systemName: systemIcon)
                        .font(.system(size: 19, weight: .medium))
                        .foregroundColor(.white)
                )

            VStack(alignment: .leading, spacing: 4) {
                        Text(title)
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(SPAColor.textPrimary)

                        if !value.isEmpty {
                            Text(value)
                                .font(.system(size: 12))
                                .foregroundColor(SPAColor.textSecondary)
                        }
                    }

            Spacer()

            if showChevron {
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(SPAColor.textSecondary)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 15)
        .contentShape(Rectangle())
    }
}
