import Foundation

protocol DashboardRepositoryProtocol {
    func getDashboard(filter: String) async -> AppResult<ParticipantDashboard>
}
