import Foundation

final class NotificationsRepository: NotificationsRepositoryProtocol {
    private let api: APIServiceProtocol
    private let keychain: KeychainManager
    init(api: APIServiceProtocol, keychain: KeychainManager = .shared) { self.api = api; self.keychain = keychain }
    func getNotifications() async -> AppResult<NotificationsResponse> { await api.getNotifications(unreadOnly: false) }
    func getUnreadNotifications() async -> AppResult<NotificationsResponse> { await api.getNotifications(unreadOnly: true) }
    func markAsRead(eventId: Int) async { _ = await api.markAllNotificationsRead() }
    func markAllAsRead() async { _ = await api.markAllNotificationsRead() }
}
