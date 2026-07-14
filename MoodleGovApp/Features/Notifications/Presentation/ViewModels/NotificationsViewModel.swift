import Foundation
import Combine

@MainActor
public final class NotificationsViewModel: ObservableObject {
    @Published var response: NotificationsResponse?
    @Published var selectedFilter: Filter = .all
    @Published public var isLoading = false
    @Published public var errorMessage: String?

    private let notificationsRepository: NotificationsRepositoryProtocol

    init(notificationsRepository: NotificationsRepositoryProtocol) {
        self.notificationsRepository = notificationsRepository
    }

    enum Filter: String, CaseIterable { case all = "All", unread = "Unread" }

    var unreadCount: Int { response?.unreadCount ?? 0 }

    var events: [ScheduleEvent] {
        let base = response?.events ?? []
        switch selectedFilter {
        case .all: return base.sorted { $0.timestamp > $1.timestamp }
        case .unread: return base.filter { !$0.isRead }.sorted { $0.timestamp > $1.timestamp }
        }
    }

    func groupedEvents() -> [(String, [ScheduleEvent])] {
        let calendar = Calendar.current
        let now = Date()
        let today = events.filter { calendar.isDate(Date(timeIntervalSince1970: TimeInterval($0.timestamp)), inSameDayAs: now) }
        let yesterdayDate = calendar.date(byAdding: .day, value: -1, to: now) ?? now
        let yesterday = events.filter { calendar.isDate(Date(timeIntervalSince1970: TimeInterval($0.timestamp)), inSameDayAs: yesterdayDate) }
        let earlier = events.filter { event in
            let d = Date(timeIntervalSince1970: TimeInterval(event.timestamp))
            return !calendar.isDate(d, inSameDayAs: now) && !calendar.isDate(d, inSameDayAs: yesterdayDate)
        }
        return [("TODAY", today), ("YESTERDAY", yesterday), ("EARLIER", earlier)].filter { !$0.1.isEmpty }
    }

    func load(unreadOnly: Bool = false) async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        let result = unreadOnly ? await notificationsRepository.getUnreadNotifications() : await notificationsRepository.getNotifications()
        switch result {
        case .success(let data): response = data
        case .failure(let error): errorMessage = error.errorDescription
        case .loading: break
        }
    }

    func markAllAsRead() async {
        await notificationsRepository.markAllAsRead()
        if var r = response {
            r.events = r.events.map { e in var copy = e; copy.isRead = true; return copy }
            r.unreadCount = 0
            response = r
        }
    }
}
