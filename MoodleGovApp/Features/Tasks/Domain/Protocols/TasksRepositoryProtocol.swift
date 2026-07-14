import Foundation

protocol TasksRepositoryProtocol {
    func getTasks() async -> AppResult<TaskScreenData>
}
