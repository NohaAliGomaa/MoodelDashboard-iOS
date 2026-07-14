import Foundation
import Combine

@MainActor
public final class CoursesViewModel: ObservableObject {
 
    @Published var courses: [Course] = []
    @Published var filteredCourses: [Course] = []
    @Published var selectedFilter: CourseFilter = .active
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
 
    enum CourseFilter: String, CaseIterable {
        case active    = "Active"
        case new       = "New"
        case completed = "Completed"
    }
 
    private let coursesRepository: CoursesRepositoryProtocol
 
     init(coursesRepository: CoursesRepositoryProtocol) {
        self.coursesRepository = coursesRepository
    }
 
    public func fetchCourses() async {
        isLoading    = true
        errorMessage = nil
        defer { isLoading = false }
 
        if case .success(let items) = await coursesRepository.getEnrolledCourses() {
            self.courses = items
            applyFilter()
        }
    }
 
    func setFilter(_ filter: CourseFilter) {
        selectedFilter = filter
        applyFilter()
    }
 
    private func applyFilter() {
        switch selectedFilter {
        case .active:    filteredCourses = courses.filter { $0.status == "active" }
        case .new:       filteredCourses = courses.filter { $0.status == "new" }
        case .completed: filteredCourses = courses.filter { $0.status == "completed" }
        }
    }
}
