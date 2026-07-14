import SwiftUI
import PhotosUI

struct ProfileHeaderView: View {
    let user: User
    @Binding var selectedPhotoItem: PhotosPickerItem?

    private var displayName: String {
        user.fullName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? String(localized: "Participant") : user.fullName
    }

    private var subtitle: String {
        user.department?.nilIfEmpty ?? user.institution?.nilIfEmpty ?? user.email
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            SPAHeaderBackground()

            VStack(spacing: 14) {
                PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                    ZStack(alignment: .bottomTrailing) {
                        avatar

                        Image(systemName: "camera.fill")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(SPAColor.gold)
                            .frame(width: 30, height: 30)
                            .background(Color.white)
                            .clipShape(Circle())
                            .overlay(Circle().stroke(Color.white.opacity(0.8), lineWidth: 1))
                            .offset(x: 2, y: 2)
                    }
                }
                .buttonStyle(.plain)

                VStack(spacing: 6) {
                    Text(displayName)
                        .font(.system(size: 24, weight: .bold))
                        .foregroundColor(.white)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)

                    Text(subtitle)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(.white.opacity(0.78))
                        .lineLimit(1)
                }

                HStack(spacing: 10) {
                    headerBadge(icon: "star.fill", text: String(format: String(localized: "Level %d"), user.level ?? 0))
                    headerBadge(icon: "trophy.fill", text: user.rankNumber.map { String(format: String(localized: "Rank %d"), $0) } ?? String(localized: "Rank N/A"))
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 34)
            .padding(.bottom, 28)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 260)
        .clipShape(.rect(bottomLeadingRadius: 24, bottomTrailingRadius: 24))
    }

    @ViewBuilder
    private var avatar: some View {
        if let urlString = user.profileImageUrl?.nilIfEmpty,
           let url = URL(string: urlString) {
            AsyncImage(url: url) { phase in
                switch phase {
                case .success(let image):
                    image
                        .resizable()
                        .scaledToFill()
                default:
                    avatarPlaceholder
                }
            }
            .frame(width: 96, height: 96)
            .clipShape(Circle())
            .overlay(Circle().stroke(Color.white.opacity(0.9), lineWidth: 3))
        } else {
            avatarPlaceholder
                .frame(width: 96, height: 96)
        }
    }

    private var avatarPlaceholder: some View {
        Circle()
            .fill(Color.white.opacity(0.18))
            .overlay(
                Text(initials)
                    .font(.system(size: 30, weight: .bold))
                    .foregroundColor(.white)
            )
            .overlay(Circle().stroke(Color.white.opacity(0.9), lineWidth: 3))
    }

    private var initials: String {
        let parts = displayName.split(separator: " ")
        let initials = parts.prefix(2).compactMap { $0.first }.map(String.init).joined()
        return initials.isEmpty ? "U" : initials.uppercased()
    }

    private func headerBadge(icon: String, text: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .semibold))
            Text(text)
                .font(.system(size: 12, weight: .bold))
        }
        .foregroundColor(.white)
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .background(Color.white.opacity(0.16))
        .clipShape(Capsule())
    }
}
