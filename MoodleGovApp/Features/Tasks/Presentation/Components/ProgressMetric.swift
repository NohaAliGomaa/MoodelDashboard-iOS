import SwiftUI

struct ProgressMetric: View {
    let title: String
    let value: Int
    let text: String

    var body: some View {
        VStack(spacing: 6) {
            HStack {
                Text(LocalizedStringKey(title))
                    .font(.system(size: 12, weight: .semibold))
                Spacer()
                Text(text)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(SPAColor.gold)
            }

            ProgressView(value: Double(value), total: 100)
                .tint(SPAColor.gold)
        }
    }
}
