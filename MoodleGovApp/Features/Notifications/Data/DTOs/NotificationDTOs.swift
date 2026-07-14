import Foundation

struct MobileNotificationsDTO: Decodable { let totalUnread: Int?; let notifications: [MobileNotificationDTO]?; enum CodingKeys: String, CodingKey { case totalUnread = "total_unread", notifications } }

struct MobileNotificationDTO: Decodable { let id: Int?; let title: String?; let body: String?; let time: FlexibleInt?; let type: String?; let isRead: Bool?; enum CodingKeys: String, CodingKey { case id, title, body, time, type, isRead = "is_read" } }

extension MobileNotificationDTO { func toEvent() -> ScheduleEvent { let ts = time?.value ?? 0; return ScheduleEvent(id: id ?? abs((title ?? "notification").hashValue), title: title ?? "Notification", activityName: body, eventType: type, moduleName: nil, courseName: nil, courseImageUrl: nil, location: nil, timestamp: ts, timesort: ts, formattedTime: ts > 0 ? DateFormatter.mobileDateTime.string(from: Date(timeIntervalSince1970: TimeInterval(ts))) : nil, isRead: isRead ?? false, isOverdue: false, url: nil) } }

extension MobileNotificationsDTO { func toDomain() -> NotificationsResponse { NotificationsResponse(events: (notifications ?? []).map{$0.toEvent()}, unreadCount: totalUnread ?? (notifications ?? []).filter{!($0.isRead ?? false)}.count) } }
