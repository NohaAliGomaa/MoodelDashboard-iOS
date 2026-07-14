import SwiftUI

struct ScheduleEventRow: View {

    let event: ScheduleEvent

    private var displayDate: String {
        if let formatted = event.formattedTime,
           !formatted.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return formatted.stripHTML
        }

        let date = Date(timeIntervalSince1970: TimeInterval(event.timestamp))
        return date.formatted(date: .abbreviated, time: .shortened)
    }

    var body: some View {
        HStack(alignment: .top, spacing: 14) {

            Circle()
                .fill(SPAColor.navyMid)
                .frame(width: 44, height: 44)
                .overlay(
                    Image(systemName: iconName)
                        .font(.system(size: 16))
                        .foregroundColor(.white)
                )

            VStack(alignment: .leading, spacing: 4) {

                Text(event.activityName ?? event.title)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(SPAColor.textPrimary)
                    .lineLimit(2)

                if let courseName = event.courseName {
                    Text(courseName)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(SPAColor.navyMid)
                }

                HStack(spacing: 4) {
                    Image(systemName: "clock.fill")
                        .font(.system(size: 10))

                    Text(displayDate)
                        .font(.system(size: 11))
                }
                .foregroundColor(SPAColor.textSecondary)

                if let eventType = event.eventType {
                    Text(eventType.capitalized)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.orange)
                        .padding(.top, 2)
                }
            }

            Spacer()
        }
        .padding(16)
        .background(Color.white)
        .cornerRadius(14)
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(SPAColor.divider, lineWidth: 1)
        )
    }

    private var iconName: String {
        switch event.moduleName {
        case "assign": return "doc.text.fill"
        case "quiz": return "questionmark.circle.fill"
        default: return "calendar"
        }
    }
}
