import SwiftUI

struct LeaderboardRow: View {
    let entry: IntelligentEntryWrapper
    init(entry: LeaderboardEntry) { self.entry = IntelligentEntryWrapper(entry: entry) }
    private var rankBadgeColor: Color {
        switch entry.rank { case 1: return SPAColor.gold; case 2, 3: return SPAColor.navyDark; default: return SPAColor.textSecondary }
    }
    var body: some View {
        HStack(spacing: 12) {
            ZStack(alignment: .topTrailing) {
                AsyncImage(url: URL(string: entry.profileImageUrl ?? "")) { img in
                    img.resizable().aspectRatio(contentMode: .fill)
                } placeholder: { Image("Avatar") }
                .frame(width: 52, height: 52).clipShape(Circle())

                Circle().fill(rankBadgeColor).frame(width: 18, height: 18).offset(x: 4, y: -2)
                    .overlay(Text("\(entry.rank)").font(.system(size: 10, weight: .bold)).foregroundColor(.white))
            }
            .padding(.leading, 4)

            VStack(alignment: .leading, spacing: 3) {
                Text(String(localized: String.LocalizationValue(entry.fullName)))
                    .font(.system(size: 14, weight: .bold)).foregroundColor(SPAColor.textPrimary)
                Text(String(localized: String.LocalizationValue(entry.course ?? String(localized: "Department Wing"))))
                    .font(.system(size: 11)).foregroundColor(SPAColor.textSecondary).lineLimit(1)
            }
            Spacer()
            HStack(spacing: 3) {
                Text(String(format: "%d", entry.xp)).font(.system(size: 15, weight: .bold)).foregroundColor(SPAColor.navyDark)
                Text("XP").font(.system(size: 10, weight: .medium)).foregroundColor(SPAColor.textSecondary)
            }
            .padding(.trailing, 6)
        }
        .padding(.horizontal, 10).padding(.vertical, 10)
        .background(Color.white).cornerRadius(14)
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(SPAColor.divider, lineWidth: 1))
    }
}
