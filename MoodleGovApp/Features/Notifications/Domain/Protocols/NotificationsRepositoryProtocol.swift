import Foundation

protocol NotificationsRepositoryProtocol {
    func getNotifications() async -> AppResult<NotificationsResponse>
    func getUnreadNotifications() async -> AppResult<NotificationsResponse>
    func markAsRead(eventId: Int) async
    func markAllAsRead() async
}
