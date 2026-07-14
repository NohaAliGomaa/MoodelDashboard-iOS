import SwiftUI

struct NotificationRow: View {
    let event: ScheduleEvent

    private var title: String {
        event.activityName?.nilIfEmpty ?? event.title.stripHTML
    }

    private var displayDate: String {
        if let formatted = event.formattedTime?.nilIfEmpty {
            return formatted.stripHTML
        }

        let date = Date(timeIntervalSince1970: TimeInterval(event.timestamp))
        return date.formatted(date: .abbreviated, time: .shortened)
    }

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            ZStack(alignment: .topTrailing) {
                Circle()
                    .fill(event.isRead ? SPAColor.navyMid.opacity(0.18) : SPAColor.gold)
                    .frame(width: 44, height: 44)
                    .overlay(
                        Image(systemName: iconName)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(event.isRead ? SPAColor.gold : .white)
                    )

                if !event.isRead {
                    Circle()
                        .fill(SPAColor.warning)
                        .frame(width: 9, height: 9)
                        .overlay(Circle().stroke(Color.white, lineWidth: 2))
                        .offset(x: 1, y: -1)
                }
            }

            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(.system(size: 14, weight: event.isRead ? .semibold : .bold))
                    .foregroundColor(SPAColor.textPrimary)
                    .lineLimit(2)

                if let courseName = event.courseName?.nilIfEmpty {
                    Text(courseName.stripHTML)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(SPAColor.navyMid)
                        .lineLimit(1)
                }

                HStack(spacing: 8) {
                    Label(displayDate, systemImage: "clock.fill")
                        .labelStyle(.titleAndIcon)

                    if let eventType = event.eventType?.nilIfEmpty {
                        Text(eventType.capitalized)
                    }
                }
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(SPAColor.textSecondary)
            }

            Spacer(minLength: 0)
        }
        .padding(16)
        .background(event.isRead ? Color.white : SPAColor.gold.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(event.isRead ? SPAColor.divider : SPAColor.gold.opacity(0.35), lineWidth: 1)
        )
    }

    private var iconName: String {
        switch event.moduleName {
        case "assign": return "doc.text.fill"
        case "quiz": return "questionmark.circle.fill"
        case "forum": return "bubble.left.and.bubble.right.fill"
        case "lesson": return "book.closed.fill"
        default: return "bell.fill"
        }
    }
}
