import Foundation

// MARK: - Notifications / Schedule

struct NotificationsResponse: Codable {
    var events: [ScheduleEvent]
    var unreadCount: Int
}

struct NotificationItem: Codable, Identifiable {
    let id: Int
    let title: String
    let body: String
    let time: Int
    let type: String
    var isRead: Bool
}
