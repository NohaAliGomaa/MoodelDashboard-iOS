import SwiftUI
import UniformTypeIdentifiers

enum ConfirmDetailTrailingStyle {
    case gold
    case success
    case warning
}

struct ConfirmDetailRow: View {
    let icon: String
    let iconColor: Color
    let label: String
    let value: String
    var trailing: String? = nil
    var trailingStyle: ConfirmDetailTrailingStyle = .gold

    private var trailingForeground: Color {
        switch trailingStyle {
        case .gold: SPAColor.gold
        case .success: SPAColor.success
        case .warning: Color(hex: "#F59E0B")
        }
    }

    private var trailingBackground: Color {
        trailingForeground.opacity(0.12)
    }

    var body: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 10)
                .fill(iconColor.opacity(0.10))
                .frame(width: 38, height: 38)
                .overlay(
                    Image(systemName: icon)
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(iconColor)
                )

            VStack(alignment: .leading, spacing: 4) {
                Text(String(localized: String.LocalizationValue(label)))
                    .font(SPFont.labelCategory())
                    .foregroundColor(SPAColor.textSecondary)
                    .tracking(1)

                Text(value)
                    .font(SPFont.label())
                    .foregroundColor(SPAColor.textPrimary)
                    .lineLimit(2)
            }

            Spacer()

            if let trailing {
                Text(trailing)
                    .font(SPFont.label())
                    .foregroundColor(trailingForeground)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(trailingBackground)
                    .clipShape(Capsule())
            }
        }
        .padding(14)
    }
}
