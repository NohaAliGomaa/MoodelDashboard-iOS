import SwiftUI

// MARK: - Course Schedule Row

struct CourseScheduleRow: View {

    let course: Course

    private var formattedEndDate: String {
        guard let timestamp = course.endDate else {
            return ""
        }

        let date = Date(timeIntervalSince1970: TimeInterval(timestamp))

        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none

        return formatter.string(from: date)
    }

    var body: some View {
        HStack(alignment: .top, spacing: 14) {

            Circle()
                .fill(SPAColor.navyMid)
                .frame(width: 44, height: 44)
                .overlay(
                    Image(systemName: "book.fill")
                        .font(.system(size: 16))
                        .foregroundColor(.white)
                )

            VStack(alignment: .leading, spacing: 4) {

                Text(course.fullName ?? "")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(SPAColor.textPrimary)
                    .lineLimit(2)

                Text("\(course.category ?? 0)")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(SPAColor.navyMid)
                    .padding(.bottom, 2)
                
                if !formattedEndDate.isEmpty {
                    HStack(spacing: 4) {
                        Image(systemName: "clock.fill")
                            .font(.system(size: 10))

                        Text(formattedEndDate)
                            .font(.system(size: 11))
                    }
                    .foregroundColor(SPAColor.textSecondary)
                }

                if let dueLabel = course.dueLabel {
                    HStack(spacing: 4) {
                        Image(systemName: "exclamationmark.circle.fill")
                            .font(.system(size: 10))

                        Text(dueLabel)
                            .font(.system(size: 11))
                    }
                    .foregroundColor(.orange)
                    .padding(.top, 2)
                }
            }

            Spacer(minLength: 0)
        }
        .padding(16)
        .background(Color.white)
        .cornerRadius(14)
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(SPAColor.divider, lineWidth: 1)
        )
    }

    private func parseDate(_ value: String) -> Date? {
        let plainFormatter = DateFormatter()
        plainFormatter.dateFormat = "yyyy-MM-dd"

        if let date = plainFormatter.date(from: value) {
            return date
        }

        let isoFormatter = ISO8601DateFormatter()
        isoFormatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]

        if let date = isoFormatter.date(from: value) {
            return date
        }

        isoFormatter.formatOptions = [.withInternetDateTime]
        return isoFormatter.date(from: value)
    }
}
