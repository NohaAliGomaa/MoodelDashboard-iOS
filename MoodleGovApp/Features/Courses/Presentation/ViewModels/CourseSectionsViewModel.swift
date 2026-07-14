import Foundation
import Combine

/// local_mobileapi_get_course_overview returns modules with their nested
/// activities in one call. This ViewModel exposes the module list/selection
/// from that single response.
@MainActor
public final class CourseSectionsViewModel: ObservableObject {

    @Published var courseDetail: CourseDetail?
    @Published var selectedSection: CourseSection?
    @Published public var expandedSectionId: Int?
    @Published public var isLoading: Bool = false
    @Published public var errorMessage: String?

    var sections: [CourseSection] { courseDetail?.sections ?? [] }

    private let coursesRepository: CoursesRepositoryProtocol

    init(coursesRepository: CoursesRepositoryProtocol) {
        self.coursesRepository = coursesRepository
    }

    public func loadSections(courseId: Int) async {
        isLoading    = true
        errorMessage = nil
        defer { isLoading = false }
        switch await coursesRepository.getCourseDetail(courseId: courseId) {
        case .success(let detail): self.courseDetail = detail
        case .failure(let e):      self.errorMessage = e.errorDescription
        case .loading:              break
        }
    }

    public func selectSection(_ id: Int) {
        selectedSection = sections.first(where: { $0.id == id })
    }

    public func toggleSection(_ id: Int) {
        expandedSectionId = (expandedSectionId == id) ? nil : id
    }
}
