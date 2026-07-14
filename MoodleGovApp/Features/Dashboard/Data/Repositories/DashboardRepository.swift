import Foundation

final class DashboardRepository: DashboardRepositoryProtocol {
    private let api: APIServiceProtocol
    init(api: APIServiceProtocol) { self.api = api }
    func getDashboard(filter: String = "all") async -> AppResult<ParticipantDashboard> {
        await api.getParticipantDashboard(filter: filter)
    }
}
