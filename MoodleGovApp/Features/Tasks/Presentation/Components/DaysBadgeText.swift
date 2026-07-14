import SwiftUI

struct DaysBadgeText: View {
    let days: Int

    var body: some View {
        HStack(spacing: 3) {
            Text("\(days)")
            Text("days")
        }
        .font(.system(size: 11, weight: .semibold))
        .foregroundColor(SPAColor.navyMid)
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(Color(.systemGray6))
        .clipShape(Capsule())
    }
}
