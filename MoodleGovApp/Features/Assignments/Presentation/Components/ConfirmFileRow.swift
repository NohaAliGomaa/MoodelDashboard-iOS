import SwiftUI
import UniformTypeIdentifiers

struct ConfirmFileRow: View {
    let file: ConfirmSubmissionFile

    var body: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 10)
                .fill(SPAColor.warning.opacity(0.10))
                .frame(width: 38, height: 38)
                .overlay(
                    Image(systemName: file.systemIcon)
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(SPAColor.warning)
                )

            VStack(alignment: .leading, spacing: 4) {
                Text(String(localized: "FILE"))
                    .font(SPFont.labelCategory())
                    .foregroundColor(SPAColor.textSecondary)
                    .tracking(1)

                Text(file.name)
                    .font(SPFont.label())
                    .foregroundColor(SPAColor.textPrimary)
                    .lineLimit(1)
            }

            Spacer()

            Text(file.sizeLabel)
                .font(SPFont.label())
                .foregroundColor(SPAColor.success)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(SPAColor.success.opacity(0.12))
                .clipShape(Capsule())
        }
        .padding(14)
    }
}
