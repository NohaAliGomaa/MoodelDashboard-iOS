import SwiftUI

struct LeaderboardInlineRow: View {
    let entry: LeaderboardEntry
    private var wrapped: IntelligentEntryWrapper { IntelligentEntryWrapper(entry: entry) }
    var body: some View {
        HStack(spacing: 12) {
            Text("\(entry.rank)").font(.system(size: 13, weight: .bold)).foregroundColor(SPAColor.textSecondary).frame(width: 20, alignment: .leading)
            AsyncImage(url: URL(string: wrapped.profileImageUrl ?? "")) { img in
                img.resizable().aspectRatio(contentMode: .fill)
            } placeholder: { Image("Avatar") }
            .frame(width: 32, height: 32).clipShape(Circle())
            Text(String(localized: String.LocalizationValue(wrapped.fullName)))
                .font(.system(size: 13, weight: .medium)).foregroundColor(SPAColor.textPrimary)
            Spacer()
            HStack(spacing: 2) {
                Text("\(wrapped.xp)").font(.system(size: 13, weight: .bold)).foregroundColor(SPAColor.textPrimary)
                Text("XP").font(.system(size: 10)).foregroundColor(SPAColor.textSecondary)
            }
        }
        .padding(.vertical, 2)
    }
}
