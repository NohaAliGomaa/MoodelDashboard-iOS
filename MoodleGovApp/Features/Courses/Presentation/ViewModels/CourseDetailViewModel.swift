import Foundation
import Combine

@MainActor
public final class CourseOverviewViewModel: ObservableObject {

    @Published var courseDetail: CourseDetail?
    @Published var courseCompletion: CourseCompletion?
    @Published var expandedModuleId: Int?
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?

    private let coursesRepository: CoursesRepositoryProtocol

    init(coursesRepository: CoursesRepositoryProtocol) {
        self.coursesRepository = coursesRepository
    }

    var modules: [CourseModule] {
        courseDetail?.modules ?? []
    }

    var resources: [CourseResource] {
        courseDetail?.resources ?? []
    }

    var overallProgress: Int {
        if let detailProgress = courseDetail?.courseProgress {
            return min(max(detailProgress, 0), 100)
        }

        guard let completion = courseCompletion else { return 0 }
        return completion.completed ? 100 : 0
    }

    var progressLabel: String {
        "\(overallProgress)%"
    }

    var derivedStatusLabel: String {
        if let status = courseDetail?.courseStatus, !status.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return status
        }
        return overallProgress >= 100 ? "Completed" : "In Progress"
    }

    var nextAssignment: ModuleActivity? {
        let assignments = modules
            .flatMap { $0.activities }
            .filter { activity in
                let type = activity.activityType.lowercased()
                let modname = activity.modname?.lowercased() ?? ""
                return type.contains("assignment") || modname.contains("assign")
            }

        return assignments.first(where: { $0.activityDueDate != nil }) ?? assignments.first
    }

    public func load(courseId: Int) async {
        isLoading = true
        errorMessage = nil

        async let detailTask = coursesRepository.getCourseDetail(courseId: courseId)
        async let completionTask = coursesRepository.getCourseCompletion(courseId: courseId)

        let detailResult = await detailTask
        let completionResult = await completionTask

        var nextDetail: CourseDetail?
        var nextExpandedModuleId: Int?
        var nextCompletion: CourseCompletion?
        var nextError: String?

        if case .success(let detail) = detailResult {
            nextDetail = detail
            nextExpandedModuleId = detail.modules.first(where: {
                !$0.moduleLocked && $0.moduleStatus.lowercased() == "in_progress"
            })?.moduleId
        }

        if case .success(let completion) = completionResult {
            nextCompletion = completion
        }

        if case .failure(let error) = detailResult {
            nextError = error.errorDescription
        }

        await Task.yield()

        courseDetail = nextDetail
        if let nextExpandedModuleId {
            expandedModuleId = nextExpandedModuleId
        }
        courseCompletion = nextCompletion
        errorMessage = nextError
        isLoading = false
    }

    func toggleModule(_ moduleId: Int) {
        expandedModuleId = expandedModuleId == moduleId ? nil : moduleId
    }
}
