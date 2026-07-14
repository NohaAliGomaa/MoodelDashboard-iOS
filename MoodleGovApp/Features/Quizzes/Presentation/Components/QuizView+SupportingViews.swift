import SwiftUI

extension QuizView {
    func emptyStateView(
        title: String,
        message: String,
        systemImage: String = "questionmark.circle.fill"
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

    func infoPill(icon: String, title: String, value: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(SPAColor.gold)
                .frame(width: 30, height: 30)
                .background(SPAColor.gold.opacity(0.12))
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(SPFont.label())
                    .foregroundColor(SPAColor.textSecondary)

                Text(value)
                    .font(SPFont.titleCard())
                    .foregroundColor(SPAColor.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }

            Spacer(minLength: 0)
        }
        .padding(12)
        .frame(maxWidth: .infinity)
        .background(SPAColor.surface)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(SPAColor.textSecondary.opacity(0.07), lineWidth: 1)
        )
    }
}
