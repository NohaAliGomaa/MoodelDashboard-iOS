import Foundation
import Combine

@MainActor
public final class CourseActivitiesViewModel: ObservableObject {

    @Published var activitiesData: CourseActivitiesData?
    @Published public var isLoading: Bool = false
    @Published public var errorMessage: String?

    var activities: [FlatActivity] { activitiesData?.activities ?? [] }

    private let coursesRepository: CoursesRepositoryProtocol

    init(coursesRepository: CoursesRepositoryProtocol) {
        self.coursesRepository = coursesRepository
    }

    /// local_mobileapi_get_course_overview is mapped to a flat list for the whole
    /// course (no section-scoped variant exists in the captured endpoints).
    /// Filter client-side by `section` if you need a single section's list.
    public func load(courseId: Int, sectionId: Int? = nil) async {
        isLoading    = true
        errorMessage = nil
        defer { isLoading = false }
        switch await coursesRepository.getCourseActivities(courseId: courseId) {
        case .success(let d):
            if let sectionId {
                self.activitiesData = CourseActivitiesData(
                    courseId: d.courseId,
                    activities: d.activities.filter { $0.section == sectionId })
            } else {
                self.activitiesData = d
            }
        case .failure(let e): self.errorMessage = e.errorDescription
        case .loading:         break
        }
    }
}
