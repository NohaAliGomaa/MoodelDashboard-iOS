import Foundation

final class TasksRepository: TasksRepositoryProtocol {
    private let api: APIServiceProtocol
    init(api: APIServiceProtocol) { self.api = api }
    func getTasks() async -> AppResult<TaskScreenData> { await api.getTasks() }
}
