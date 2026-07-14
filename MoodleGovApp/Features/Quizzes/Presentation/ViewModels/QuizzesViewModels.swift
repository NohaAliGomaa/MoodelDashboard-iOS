import Foundation
import Combine

/// No dedicated quiz endpoint (e.g. mod_quiz_get_quizzes_by_courses) was
/// provided for this deployment. Instead, this derives the quiz list from
/// the course overview/modules feed (local_mobileapi_get_course_overview), where
/// quizzes appear as flat activities with type == "quiz". This is real data,
/// just sourced from a different endpoint than a typical quiz-specific call.
@MainActor
public final class QuizzesViewModel: ObservableObject {

    @Published var quizActivities: [FlatActivity] = []
    @Published public var isLoading: Bool = false
    @Published public var errorMessage: String?

    private let coursesRepository: CoursesRepositoryProtocol

    init(coursesRepository: CoursesRepositoryProtocol) {
        self.coursesRepository = coursesRepository
    }

    /// Fetches activities for each courseId and filters to modname == "quiz".
    public func fetchQuizzes(courseIds: [Int]) async {
        isLoading    = true
        errorMessage = nil
        defer { isLoading = false }

        var allQuizzes: [FlatActivity] = []
        for courseId in courseIds {
            switch await coursesRepository.getCourseActivities(courseId: courseId) {
            case .success(let data):
                allQuizzes.append(contentsOf: data.activities.filter { $0.type == "quiz" })
            case .failure(let e):
                errorMessage = e.errorDescription
            case .loading:
                break
            }
        }
        self.quizActivities = allQuizzes
    }
}

@MainActor
public final class QuizAttemptViewModel: ObservableObject {
    enum Mode { case details, attempt, review }

    @Published var details: QuizDetails?
    @Published var pageData: QuizAttemptPage?
    @Published var selectedAnswers: [String: String] = [:]
    @Published var selectedMultiAnswers: [String: Set<String>] = [:]
    @Published var mode: Mode = .details
    @Published var isLoading = false
    @Published var errorMessage: String?

    let quizId: Int
    let fallbackTitle: String?
    private let repository: QuizFeedbackRepositoryProtocol

    init(quizId: Int, title: String?, repository: QuizFeedbackRepositoryProtocol) {
        self.quizId = quizId
        self.fallbackTitle = title
        self.repository = repository
    }

    var title: String { details?.title ?? fallbackTitle ?? String(localized: "Quiz") }
    var attemptId: Int? { pageData?.attemptId ?? details?.attempts.first(where: { $0.state.lowercased() == "inprogress" })?.attemptId }

    func loadDetails() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        switch await repository.getQuizDetails(quizId: quizId) {
        case .success(let value): details = value
        case .failure(let error): errorMessage = quizFeedbackErrorMessage(error)
        case .loading: break
        }
    }

    func startOrResume() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        let result: AppResult<QuizAttemptPage>
        if let existing = details?.attempts.first(where: { $0.state.lowercased() == "inprogress" })?.attemptId {
            result = await repository.getQuizAttemptPage(quizId: quizId, attemptId: existing, page: 0)
        } else {
            result = await repository.startQuizAttempt(quizId: quizId)
        }

        switch result {
        case .success(let value):
            pageData = value
            selectedAnswers.removeAll()
            selectedMultiAnswers.removeAll()
            mode = .attempt
        case .failure(let error): errorMessage = quizFeedbackErrorMessage(error)
        case .loading: break
        }
    }

    func loadPage(_ page: Int) async {
        guard let attemptId else { return }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        switch await repository.getQuizAttemptPage(quizId: quizId, attemptId: attemptId, page: page) {
        case .success(let value): pageData = value
        case .failure(let error): errorMessage = quizFeedbackErrorMessage(error)
        case .loading: break
        }
    }

    func submitCurrentPage() async {
        guard let attemptId = pageData?.attemptId else { return }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        var payload = selectedAnswers
        for (name, values) in selectedMultiAnswers {
            for value in values {
                payload[name] = value
            }
        }
        for question in pageData?.questions ?? [] {
            if let name = question.sequenceCheckName, let value = question.sequenceCheckValue {
                payload[name] = value
            }
        }

        switch await repository.submitQuizAttempt(attemptId: attemptId, page: pageData?.page ?? 0, answers: payload) {
        case .success:
            await review(page: pageData?.page ?? 0)
        case .failure(let error): errorMessage = quizFeedbackErrorMessage(error)
        case .loading: break
        }
    }

    func review(page: Int = 0) async {
        guard let attemptId = pageData?.attemptId ?? attemptId else { return }
        switch await repository.reviewQuizAttempt(attemptId: attemptId, page: page) {
        case .success(let value):
            pageData = value
            mode = .review
        case .failure(let error): errorMessage = quizFeedbackErrorMessage(error)
        case .loading: break
        }
    }
}

@MainActor
public final class FeedbackSurveyViewModel: ObservableObject {
    enum Mode { case details, form, submitted }

    @Published var details: FeedbackDetails?
    @Published var pageData: FeedbackPage?
    @Published var responses: [String: String] = [:]
    @Published var mode: Mode = .details
    @Published var isLoading = false
    @Published var errorMessage: String?

    let feedbackId: Int
    let fallbackTitle: String?
    private let repository: QuizFeedbackRepositoryProtocol

    init(feedbackId: Int, title: String?, repository: QuizFeedbackRepositoryProtocol) {
        self.feedbackId = feedbackId
        self.fallbackTitle = title
        self.repository = repository
    }

    var title: String { details?.title ?? fallbackTitle ?? String(localized: "Feedback") }

    func loadDetails() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        switch await repository.getFeedbackDetails(feedbackId: feedbackId) {
        case .success(let value):
            details = value
            if !value.items.isEmpty {
                pageData = FeedbackPage(
                    success: true,
                    action: "details",
                    feedbackId: value.feedbackId,
                    page: 0,
                    nextPage: nil,
                    hasPreviousPage: false,
                    hasNextPage: value.pageCount > 1,
                    items: value.items
                )
            }
        case .failure(let error): errorMessage = quizFeedbackErrorMessage(error)
        case .loading: break
        }
    }

    func launch() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        let first = await repository.launchFeedback(feedbackId: feedbackId)
        switch first {
        case .success(let value):
            switch await repository.getFeedbackPage(feedbackId: feedbackId, page: value.page) {
            case .success(let page):
                pageData = page.items.isEmpty ? (pageData ?? value) : page
            case .failure(let error):
                if value.items.isEmpty {
                    errorMessage = quizFeedbackErrorMessage(error)
                    return
                } else {
                    pageData = value
                }
            case .loading:
                pageData = value
            }
            mode = .form
        case .failure(let error): errorMessage = quizFeedbackErrorMessage(error)
        case .loading: break
        }
    }

    func submitCurrentPage() async {
        let requiredMissing = pageData?.items.contains { item in
            item.hasValue && item.required && (responses[item.name]?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ?? true)
        } ?? false
        if requiredMissing {
            errorMessage = String(localized: "Please answer all required survey questions.")
            return
        }

        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        let submittedResponses = responses.filter { !$0.value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        switch await repository.submitFeedbackPage(feedbackId: feedbackId, page: pageData?.page ?? 0, responses: submittedResponses) {
        case .success(let value):
            pageData = value
            if let next = value.nextPage, next >= 0 {
                switch await repository.getFeedbackPage(feedbackId: feedbackId, page: next) {
                case .success(let page): pageData = page; responses.removeAll()
                case .failure(let error): errorMessage = quizFeedbackErrorMessage(error)
                case .loading: break
                }
            } else {
                mode = .submitted
            }
        case .failure(let error): errorMessage = quizFeedbackErrorMessage(error)
        case .loading: break
        }
    }
}


private func quizFeedbackErrorMessage(_ error: AppError) -> String {
    let raw = error.errorDescription ?? String(localized: "An unknown error occurred.")
    let normalized = raw.lowercased()

    if normalized.contains("notenrolled") {
        return String(localized: "You are not enrolled in this course.")
    }
    if normalized.contains("notattemptable") || normalized.contains("cannotattempt") || normalized.contains("can not attempt") {
        return String(localized: "You cannot start this quiz right now.")
    }
    if normalized.contains("attemptnotfound") {
        return String(localized: "Quiz attempt was not found.")
    }
    if normalized.contains("closed") {
        return String(localized: "This activity is closed.")
    }

    return raw
}
