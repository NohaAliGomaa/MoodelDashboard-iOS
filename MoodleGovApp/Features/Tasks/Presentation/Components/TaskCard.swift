import SwiftUI

struct TaskCard: View {
    let task: TaskItem
    let isPriority: Bool
    let action: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                Circle()
                    .fill(iconColor.opacity(0.16))
                    .frame(width: 42, height: 42)
                    .overlay(Image(systemName: icon).foregroundColor(iconColor))
                VStack(alignment: .leading, spacing: 4) {
                    Text(task.title).font(.system(size: 15, weight: .bold)).foregroundColor(SPAColor.textPrimary)
                    Text(task.courseName).font(.system(size: 12)).foregroundColor(SPAColor.textSecondary)
                    HStack {
                        BadgeText(task.type.capitalized)
                        if let due = task.dueDate { Text(Date(timeIntervalSince1970: TimeInterval(due)).formatted(date: .abbreviated, time: .omitted)).font(.system(size: 11)).foregroundColor(SPAColor.textSecondary) }
                    }
                }
                Spacer()
                BadgeText(task.status.capitalized)
            }
            Button(action: action) {
                HStack { Image(systemName: buttonIcon); Text(LocalizedStringKey(buttonText)) }
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(isDanger ? .white : (isPriority ? .white : SPAColor.navyMid))
                    .frame(maxWidth: isPriority ? .infinity : nil)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 10)
                    .background(isDanger ? Color.red : (isPriority ? SPAColor.gold : Color(.systemGray6)))
                    .clipShape(Capsule())
            }.buttonStyle(.plain)
        }
        .padding(16)
        .background(isDanger ? Color.red.opacity(0.06) : Color.white)
        .cornerRadius(18)
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(isDanger ? Color.red.opacity(0.25) : SPAColor.divider, lineWidth: 1))
    }
    private var icon: String { task.type.lowercased().contains("quiz") ? "brain.head.profile" : task.type.lowercased().contains("exam") ? "doc.text.fill" : "clipboard.fill" }
    private var iconColor: Color { isDanger ? .red : SPAColor.navyMid }
    private var isDanger: Bool { task.isOverdue || task.status.lowercased().contains("overdue") }
    private var buttonText: String { task.status.lowercased().contains("submitted") ? "View Submission" : task.status.lowercased().contains("graded") ? "View Feedback" : isDanger ? "Submit Now" : "Submit Assignment" }
    private var buttonIcon: String { isDanger ? "bolt.fill" : "eye.fill" }
}
