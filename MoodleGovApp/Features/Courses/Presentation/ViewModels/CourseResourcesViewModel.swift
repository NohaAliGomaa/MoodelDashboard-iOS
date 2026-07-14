import Foundation
import Combine

@MainActor
public final class CourseResourcesViewModel: ObservableObject {
    @Published var screenData: CourseResourcesScreenData?
    @Published var searchText: String = ""
    @Published public var isLoading: Bool = false
    @Published public var errorMessage: String?
    @Published var isDownloading: Bool = false
    @Published var downloadingResourceId: Int?
    @Published var downloadMessage: String?
    @Published var downloadedFileURL: URL?

    private let coursesRepository: CoursesRepositoryProtocol

    init(coursesRepository: CoursesRepositoryProtocol) {
        self.coursesRepository = coursesRepository
    }

    var groups: [CourseResourceGroup] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return screenData?.groups ?? [] }

        return (screenData?.groups ?? []).compactMap { group in
            let groupMatches = group.groupName.localizedCaseInsensitiveContains(query)

            let files = groupMatches ? group.files : group.files.filter { resource in
                resource.name.localizedCaseInsensitiveContains(query)
                || (resource.fileName ?? "").localizedCaseInsensitiveContains(query)
                || (resource.resourceType ?? "").localizedCaseInsensitiveContains(query)
                || (resource.mimeType ?? "").localizedCaseInsensitiveContains(query)
            }

            guard !files.isEmpty else { return nil }

            return CourseResourceGroup(
                groupName: group.groupName,
                filesCount: files.count,
                files: files
            )
        }
    }

    public func load(courseId: Int) async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        switch await coursesRepository.getCourseResources(courseId: courseId) {
        case .success(let data):
            self.screenData = data

        case .failure(let e):
            self.errorMessage = e.errorDescription

        case .loading:
            break
        }
    }

    func downloadResource(_ resource: CourseResource) async {
        guard let urlString = resource.fileUrl,
              let remoteURL = URL(string: urlString) else {
            downloadMessage = "File URL is not available."
            return
        }

        isDownloading = true
        downloadingResourceId = resource.id
        downloadMessage = nil
        downloadedFileURL = nil

        do {
            let (temporaryURL, response) = try await URLSession.shared.download(from: remoteURL)

            if let httpResponse = response as? HTTPURLResponse,
               !(200...299).contains(httpResponse.statusCode) {
                throw URLError(.badServerResponse)
            }

            let documentsURL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            let safeFileName = sanitizeFileName(resource.fileName ?? resource.name)
            let destinationURL = uniqueDestinationURL(
                in: documentsURL,
                preferredFileName: safeFileName
            )

            if FileManager.default.fileExists(atPath: destinationURL.path) {
                try FileManager.default.removeItem(at: destinationURL)
            }

            try FileManager.default.moveItem(at: temporaryURL, to: destinationURL)

            downloadedFileURL = destinationURL
            downloadMessage = "Downloaded successfully."
        } catch {
            downloadMessage = "Download failed. Please try again."
        }

        isDownloading = false
        downloadingResourceId = nil
    }

    private func sanitizeFileName(_ value: String) -> String {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        let fallback = trimmed.isEmpty ? "resource" : trimmed

        let invalidCharacters = CharacterSet(charactersIn: "/\\?%*|\"<>:")
        return fallback
            .components(separatedBy: invalidCharacters)
            .joined(separator: "-")
    }

    private func uniqueDestinationURL(in directory: URL, preferredFileName: String) -> URL {
        let baseURL = directory.appendingPathComponent(preferredFileName)

        guard FileManager.default.fileExists(atPath: baseURL.path) else {
            return baseURL
        }

        let fileExtension = baseURL.pathExtension
        let baseName = baseURL.deletingPathExtension().lastPathComponent

        for index in 1...999 {
            let candidateName: String
            if fileExtension.isEmpty {
                candidateName = "\(baseName)-\(index)"
            } else {
                candidateName = "\(baseName)-\(index).\(fileExtension)"
            }

            let candidateURL = directory.appendingPathComponent(candidateName)
            if !FileManager.default.fileExists(atPath: candidateURL.path) {
                return candidateURL
            }
        }

        return directory.appendingPathComponent(UUID().uuidString + "-" + preferredFileName)
    }
}
