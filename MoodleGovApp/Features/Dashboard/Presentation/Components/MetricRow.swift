import SwiftUI

struct MetricRow: View {
    let label: String
    let value: String
    let percentage: Int
    let color: Color

    private var safePercentage: Int {
        min(max(percentage, 0), 100)
    }

    private var valPercent: CGFloat {
        CGFloat(safePercentage) / 100
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(label)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(SPAColor.textPrimary)

                Spacer()

                if !value.isEmpty {
                    Text(value)
                        .font(.system(size: 11))
                        .foregroundColor(color == SPAColor.success ? SPAColor.success : SPAColor.textSecondary)
                        .padding(.trailing, 4)
                }

                Text("\(safePercentage)%")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(color == SPAColor.success ? SPAColor.success : SPAColor.textPrimary)
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(SPAColor.divider)
                        .frame(height: 5)

                    RoundedRectangle(cornerRadius: 2)
                        .fill(color)
                        .frame(width: geo.size.width * valPercent, height: 5)
                }
            }
            .frame(height: 5)
        }
    }
}
