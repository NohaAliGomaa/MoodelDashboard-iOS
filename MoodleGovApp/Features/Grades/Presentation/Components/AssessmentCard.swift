import SwiftUI

struct AssessmentCard: View {

    let item: AssessmentResult

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 6) {
                    Text(item.type.rawValue)
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(SPAColor.textSecondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color(.systemGray6))
                        .cornerRadius(8)

                    Text(item.title)
                        .font(.system(size: 15, weight: .bold))

                    Text(item.courseName)
                        .font(.system(size: 12))
                        .foregroundColor(SPAColor.textSecondary)
                }

                Spacer()

                if let score = item.score {
                    VStack {
                        Text("\(score)")
                            .font(.system(size: 17, weight: .bold))
                        Text("/ \(item.maxScore)")
                            .font(.system(size: 10))
                    }
                    .foregroundColor(.green)
                    .frame(width: 54, height: 54)
                    .background(Color.green.opacity(0.1))
                    .clipShape(Circle())
                } else {
                    Circle()
                        .fill(Color.orange.opacity(0.1))
                        .frame(width: 54, height: 54)
                        .overlay(
                            Image(systemName: "hourglass")
                                .foregroundColor(.orange)
                        )
                }
            }

            Divider()

            HStack {
                Label(item.status.rawValue, systemImage: item.status == .pendingReview ? "clock.fill" : "checkmark.circle.fill")
                    .font(.system(size: 12))
                    .foregroundColor(item.status == .pendingReview ? .orange : .green)

                Spacer()

                HStack(spacing: 6) {
                    Text(item.type == .quiz ? String(localized: "Open Quiz") : String(localized: "View Details"))
                    if item.type == .quiz {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 10, weight: .bold))
                    }
                }
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(SPAColor.navyMid)
            }
        }
        .padding(16)
        .background(Color.white)
        .cornerRadius(20)
        .shadow(color: .black.opacity(0.06), radius: 6, y: 3)
    }
}
