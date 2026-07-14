import Foundation
import Combine

@MainActor
public final class GradesViewModel: ObservableObject {

    @Published var data: GradesScreenData?
    @Published var selectedFilter: GradeFilter = .all
    @Published var isLoading = false
    @Published var errorMessage: String?

    private let repository: GradesRepositoryProtocol

    init(repository: GradesRepositoryProtocol) {
        self.repository = repository
    }

    var filteredAssessments: [AssessmentResult] {
        let assessments = data?.assessments ?? []

        switch selectedFilter {
        case .all:
            return assessments
        case .graded:
            return assessments.filter { $0.score != nil }
        case .pending:
            return assessments.filter { $0.status == .pendingReview }
        case .completed:
            return assessments.filter { $0.status != .pendingReview }
        }
    }

    var completedPrograms: [CompletedProgram] {
        data?.completedPrograms ?? []
    }

    var overallPerformance: Int {
        data?.overallPerformance ?? 0
    }

    var completedCount: Int {
        data?.completedCount ?? 0
    }

    var certificatesCount: Int {
        data?.certificatesCount ?? 0
    }

    var pendingCount: Int {
        data?.pendingCount ?? 0
    }

    func load() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        let result = await repository.getGradesScreenData()

        switch result {
        case .success(let data):
            self.data = data

        case .failure(let error):
            self.errorMessage = error.errorDescription

        case .loading:
            break
        }
    }

    func refresh() async {
        await load()
    }
}

enum GradeFilter: String, CaseIterable {
    case all = "All"
    case graded = "Graded"
    case pending = "Pending"
    case completed = "Completed"
}
