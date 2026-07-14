import Foundation
import Combine

@MainActor
public final class TasksViewModel: ObservableObject {
    @Published var screenData: TaskScreenData?
    @Published var selectedFilter: TaskFilter = .all
    @Published var searchText: String = ""
    @Published var visibleCount: Int = 6
    @Published public var isLoading = false
    @Published public var errorMessage: String?

    private let tasksRepository: TasksRepositoryProtocol

    init(tasksRepository: TasksRepositoryProtocol) {
        self.tasksRepository = tasksRepository
    }

    enum TaskFilter: String, CaseIterable {
        case all = "All"
        case pending = "Pending"
        case complete = "Completed"
        case submitted = "Submitted"
        case graded = "Graded"
        case overdue = "Overdue"

    }

    var priorityTasks: [TaskItem] {
        filteredBase.filter { $0.isPriority || $0.isOverdue || $0.status.lowercased().contains("due") }.prefix(2).map { $0 }
    }

    var allTasks: [TaskItem] {
        Array(filteredBase.dropFirst(priorityTasks.count).prefix(visibleCount))
    }

    var filteredBase: [TaskItem] {
        let tasks = screenData?.tasks ?? []

        let byFilter = tasks.filter { task in
            switch selectedFilter {
            case .all:
                return true
            default:
                return normalizeStatus(task.status) == normalizeStatus(selectedFilter.rawValue)
            }
        }

        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return byFilter }

        return byFilter.filter {
            $0.title.localizedCaseInsensitiveContains(q) ||
            $0.courseName.localizedCaseInsensitiveContains(q)
        }
    }

    private func normalizeStatus(_ value: String) -> String {
        value
            .lowercased()
            .replacingOccurrences(of: "_", with: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
    func load() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        switch await tasksRepository.getTasks() {
        case .success(let data): screenData = data
        case .failure(let error): errorMessage = error.errorDescription
        case .loading: break
        }
    }

    func loadMore() { visibleCount += 6 }
}
