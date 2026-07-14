import Foundation
import Combine

@MainActor
public final class LessonVideoViewModel: ObservableObject {
    @Published var lesson: Lesson?
    @Published public var isLoading = false
    @Published public var isMarkingComplete = false
    @Published public var errorMessage: String?
    @Published public var successMessage: String?
    @Published var progressPercent: Int = 0
    @Published var completedOverride: Bool?

    private var cmid: Int
    private let lessonRepository: LessonRepositoryProtocol
    private let loadsFromLessonEndpoint: Bool

    init(
        cmid: Int,
        lessonRepository: LessonRepositoryProtocol,
        loadsFromLessonEndpoint: Bool = false
    ) {
        self.cmid = cmid
        self.lessonRepository = lessonRepository
        self.loadsFromLessonEndpoint = loadsFromLessonEndpoint
    }

    var isCompleted: Bool {
        completedOverride
            ?? lesson?.activityCompletion?.isComplete?.value
            ?? lesson?.isCompleted
            ?? false
    }
    func load() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        let result = loadsFromLessonEndpoint
            ? await lessonRepository.getLesson(cmid: cmid)
            : await lessonRepository.getActivity(cmid: cmid)
        switch result {
        case .success(let lesson):
            self.lesson = lesson

            self.completedOverride =
                lesson.activityCompletion?.isComplete?.value
                ?? lesson.isCompleted

            self.progressPercent = min(
                max(lesson.moduleProgressPercent, 0),
                100
            )
        case .failure(let error): errorMessage = error.errorDescription
        case .loading: break
        }
    }


    func load(cmid newCmid: Int) async {
        self.cmid = newCmid
        await load()
    }

    func markCompleted() async {
        isMarkingComplete = true
        errorMessage = nil
        successMessage = nil
        defer { isMarkingComplete = false }
        switch await lessonRepository.markActivityComplete(cmid: cmid, completed: true) {
        case .success(let result):
            print(
                "🟢 [Activity complete] cmid=\(cmid) " +
                "success=\(result.success) status=\(String(describing: result.status)) completed=\(result.isCompleted) " +
                "moduleProgress=\(result.moduleProgressPercent)"
            )

            let cleanMessage = result.message?
                .trimmingCharacters(in: .whitespacesAndNewlines)
            let warningMessages = result.warnings.compactMap {
                $0.message?
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                    .nilIfEmpty
            }

            if !warningMessages.isEmpty {
                successMessage = warningMessages.joined(separator: "\n")
            } else {
                successMessage = cleanMessage?.isEmpty == false
                    ? cleanMessage
                    : String(localized: "Completed successfully")
            }

            await load()

        case .failure(let error):
            print("🔴 [Activity complete] cmid=\(cmid) failed: \(error.errorDescription)")
            errorMessage = error.errorDescription
        case .loading:
            break
        }
    }
    func loadForumDiscussionReplies(cmid: Int, discussionId: Int) async -> AppResult<ForumDiscussionReplies> {
        let payload = "{\"discussionid\":\(discussionId),\"sortby\":\"created\",\"sortdirection\":\"ASC\"}"
        switch await lessonRepository.processActivity(cmid: cmid, action: "get_posts", data: payload) {
        case .success(let result):
            guard let raw = result.result, let data = raw.data(using: .utf8) else {
                return .success(ForumDiscussionReplies(posts: [], forumId: nil, courseId: nil, warnings: nil))
            }
            do {
                let dto = try JSONDecoder().decode(ForumDiscussionReplies.self, from: data)
                return .success(dto)
            } catch {
                return .failure(.decodingError)
            }
        case .failure(let error):
            return .failure(error)
        case .loading:
            return .loading
        }
    }

    func addForumReply(cmid: Int, discussionId: Int, parentPostId: Int?, message: String) async -> AppResult<AttendanceProcessResult> {
        var payload: [String: Any] = [
            "discussionid": discussionId,
            "message": message,
            "content": message,
            "text": message
        ]
        if let parentPostId { payload["id"] = parentPostId; payload["postid"] = parentPostId }
        let data: String
        do {
            let json = try JSONSerialization.data(withJSONObject: payload, options: [])
            data = String(data: json, encoding: .utf8) ?? "{}"
        } catch {
            return .failure(.networkError(error.localizedDescription))
        }
        return await lessonRepository.processActivity(cmid: cmid, action: "add_post", data: data)
    }

}

extension LessonVideoViewModel {
    func processNativeAction(action: String, payload: [String: Any]) async {
        isMarkingComplete = true
        errorMessage = nil
        successMessage = nil
        defer { isMarkingComplete = false }
        let data: String
        do {
            let json = try JSONSerialization.data(withJSONObject: payload, options: [])
            data = String(data: json, encoding: .utf8) ?? "{}"
        } catch {
            errorMessage = error.localizedDescription
            return
        }
        switch await lessonRepository.processActivity(cmid: cmid, action: action, data: data) {
        case .success(let result):
            successMessage = result.message ?? result.result ?? String(localized: "Saved successfully")
            await load()
        case .failure(let error):
            errorMessage = error.errorDescription
        case .loading:
            break
        }
    }
}
