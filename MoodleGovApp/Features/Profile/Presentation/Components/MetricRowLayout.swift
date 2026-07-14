import SwiftUI
import PhotosUI
import SafariServices

struct MetricRowLayout: View {
    let systemIcon: String
    let title: LocalizedStringKey
    let subtitle: LocalizedStringKey
    let value: String

    var body: some View {
        HStack(spacing: 14) {
            Circle()
                .fill(SPAColor.navyMid)
                .frame(width: 44, height: 44)
                .overlay(
                    Image(systemName: systemIcon)
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(.white)
                )

            VStack(alignment: .leading, spacing: 4) {
                         Text(title)
                             .font(.system(size: 15, weight: .medium))
                             .foregroundColor(SPAColor.textPrimary)

                         Text(subtitle)
                             .font(.system(size: 12))
                             .foregroundColor(SPAColor.textSecondary)
                     }
            Spacer()

            Text(value)
                .font(.system(size: 17, weight: .bold))
                .foregroundColor(SPAColor.textPrimary)
        }
        .padding(16)
        .background(Color.white)
        .cornerRadius(20)
        .shadow(color: .black.opacity(0.08), radius: 8, x: 0, y: 3)
    }
}
