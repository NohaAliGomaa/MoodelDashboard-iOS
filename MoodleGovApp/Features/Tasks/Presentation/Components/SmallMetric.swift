import SwiftUI

struct SmallMetric: View {
    let title: String
    let value: String

    var body: some View {
        VStack(spacing: 6) {
            Text(value)
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(SPAColor.gold)

            Text(LocalizedStringKey(title))
                .font(.system(size: 12))
                .foregroundColor(SPAColor.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
}
