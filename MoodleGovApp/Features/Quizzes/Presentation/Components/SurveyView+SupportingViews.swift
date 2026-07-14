import SwiftUI

extension SurveyView {
    func emptyStateView(
        title: String,
        message: String,
        systemImage: String = "text.bubble.fill"
    ) -> some View {
        VStack(spacing: 14) {
            Image(systemName: systemImage)
                .font(.system(size: 34, weight: .semibold))
                .foregroundColor(SPAColor.gold)
                .frame(width: 64, height: 64)
                .background(SPAColor.gold.opacity(0.12))
                .clipShape(Circle())

            VStack(spacing: 6) {
                Text(title)
                    .font(SPFont.titleCard())
                    .foregroundColor(SPAColor.textPrimary)
                    .multilineTextAlignment(.center)

                Text(message)
                    .font(SPFont.bodyPrimary())
                    .foregroundColor(SPAColor.textSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(24)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(SPAColor.textSecondary.opacity(0.08), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.04), radius: 12, x: 0, y: 6)
    }
}
