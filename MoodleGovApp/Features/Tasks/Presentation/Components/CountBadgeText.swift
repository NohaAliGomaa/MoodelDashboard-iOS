import SwiftUI

struct CountBadgeText: View {
    let count: Int
    let suffix: String

    var body: some View {
        HStack(spacing: 3) {
            Text("\(count)")
            Text(LocalizedStringKey(suffix))
        }
        .font(.system(size: 11, weight: .semibold))
        .foregroundColor(SPAColor.navyMid)
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(Color(.systemGray6))
        .clipShape(Capsule())
    }
}
