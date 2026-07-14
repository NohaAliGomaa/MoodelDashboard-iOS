import SwiftUI
import PhotosUI
import SafariServices

// MARK: - Badges

struct BadgesSection: View {
    let badges: [UserBadge]

    private var visibleBadges: [(name: String, icon: String)] {
        if badges.isEmpty {
            return [
                ("N/A", "shield.fill"),
                ("N/A", "hammer.fill"),
                ("N/A", "figure.walk")
            ]
        }

        return badges.prefix(3).map {
            ($0.name.isEmpty ? "N/A" : $0.name, "shield.fill")
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionHeader(title: "Badges")

            HStack(spacing: 18) {
                ForEach(Array(visibleBadges.enumerated()), id: \.offset) { index, badge in
                    VStack(spacing: 8) {
                        Circle()
                            .fill(index == 0 ? SPAColor.gold : Color.gray.opacity(0.9))
                            .frame(width: 42, height: 42)
                            .overlay(
                                Image(systemName: badge.icon)
                                    .font(.system(size: 17, weight: .bold))
                                    .foregroundColor(.white)
                            )

                        Text(badge.name)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(SPAColor.textPrimary)
                            .multilineTextAlignment(.center)
                            .lineLimit(2)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .padding(16)
            .background(Color.white)
            .cornerRadius(20)
            .shadow(color: .black.opacity(0.05), radius: 6, x: 0, y: 3)
            .padding(.horizontal, 20)
        }
    }
}
