import Foundation

// MARK: - Resources / Library

struct CourseResourcesData: Codable {
    let resources: [CourseResource]
}

struct CourseResource: Codable, Identifiable {
    // Full resource fields from course resources response.
    let resourceName: String
    let resourceType: String?
    let resourceUrl: String?
    let sizeMB: Double?

    // Extra fields used by old resource screens.
    let courseModuleId: Int?
    let courseId: Int?
    let section: Int?
    let fileName: String?
    let mimeType: String?
    let fileSize: Int?

    // Backward-compatible aliases for current views.
    var id: Int { abs((resourceName + (resourceUrl ?? "")).hashValue) }
    var name: String { resourceName }
    var fileUrl: String? { resourceUrl }

    init(
        resourceName: String? = nil,
        resourceType: String? = nil,
        resourceUrl: String? = nil,
        sizeMB: Double? = nil,
        courseModuleId: Int? = nil,
        courseId: Int? = nil,
        name: String? = nil,
        section: Int? = nil,
        fileName: String? = nil,
        fileUrl: String? = nil,
        mimeType: String? = nil,
        fileSize: Int? = nil
    ) {
        self.resourceName = resourceName ?? name ?? fileName ?? "Resource"
        self.resourceType = resourceType
        self.resourceUrl = resourceUrl ?? fileUrl
        self.sizeMB = sizeMB
        self.courseModuleId = courseModuleId
        self.courseId = courseId
        self.section = section
        self.fileName = fileName ?? resourceName ?? name
        self.mimeType = mimeType
        self.fileSize = fileSize
    }
}

struct CourseResourceGroup: Codable, Identifiable {
    var id: String { groupName }
    let groupName: String
    let filesCount: Int
    let files: [CourseResource]
}

struct CourseResourcesScreenData: Codable {
    let courseTitle: String
    let instructorName: String
    let totalResourcesCount: Int
    let groups: [CourseResourceGroup]
}

struct LibraryData: Codable {
    let totalResourcesCount: Int
    let courses: [LibraryCourse]
}

struct LibraryCourse: Codable, Identifiable {
    let id: Int
    let courseName: String
    let courseImage: String?
    let resources: [CourseResource]
}
