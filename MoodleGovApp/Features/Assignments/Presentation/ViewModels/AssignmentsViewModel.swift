import Foundation
import Combine

@MainActor
public final class AssignmentsViewModel: ObservableObject {

    @Published var assignments: [Assignment] = []
    @Published public var selectedFilter: AssignmentFilter = .all
    @Published public var isLoading: Bool = false
    @Published public var errorMessage: String?

    public enum AssignmentFilter: String, CaseIterable {
        case all     = "All"
        case pending = "Pending"
        case overdue = "Overdue"
    }

    var filteredAssignments: [Assignment] {
        switch selectedFilter {
        case .all:     return assignments
        case .pending: return assignments.filter { $0.status == "pending" }
        case .overdue: return assignments.filter { $0.status == "overdue" }
        }
    }

    private let assignmentsRepository: AssignmentsRepositoryProtocol

    init(assignmentsRepository: AssignmentsRepositoryProtocol) {
        self.assignmentsRepository = assignmentsRepository
    }

    /// Assignments are derived from local_mobileapi_get_tasks and filtered to assignment items.
    public func fetchAssignments(courseIds: [Int]) async {
        isLoading    = true
        errorMessage = nil
        defer { isLoading = false }
        switch await assignmentsRepository.getAssignments(courseIds: courseIds) {
        case .success(let d): self.assignments = d.assignments
        case .failure(let e): self.errorMessage = e.errorDescription
        case .loading:         break
        }
    }

    public func setFilter(_ filter: AssignmentFilter) { selectedFilter = filter }
}
