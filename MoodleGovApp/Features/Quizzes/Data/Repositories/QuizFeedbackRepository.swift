import Foundation

final class QuizFeedbackRepository: QuizFeedbackRepositoryProtocol {
    private let api: APIServiceProtocol
    init(api: APIServiceProtocol) { self.api = api }

    func getQuizDetails(quizId: Int) async -> AppResult<QuizDetails> {
        await api.getQuizDetails(quizId: quizId).map { $0.toQuizDetails(fallbackQuizId: quizId) }
    }

    func startQuizAttempt(quizId: Int) async -> AppResult<QuizAttemptPage> {
        await api.processQuiz(action: "start", quizId: quizId, attemptId: nil, page: nil, answers: [:]).map { $0.toQuizAttemptPage() }
    }

    func getQuizAttemptPage(quizId: Int?, attemptId: Int?, page: Int) async -> AppResult<QuizAttemptPage> {
        await api.processQuiz(action: "page", quizId: quizId, attemptId: attemptId, page: page, answers: [:]).map { $0.toQuizAttemptPage() }
    }

    func submitQuizAttempt(attemptId: Int, page: Int, answers: [String: String]) async -> AppResult<QuizAttemptPage> {
        await api.processQuiz(action: "submit", quizId: nil, attemptId: attemptId, page: page, answers: answers).map { $0.toQuizAttemptPage() }
    }

    func reviewQuizAttempt(attemptId: Int, page: Int) async -> AppResult<QuizAttemptPage> {
        await api.processQuiz(action: "review", quizId: nil, attemptId: attemptId, page: page, answers: [:]).map { $0.toQuizAttemptPage() }
    }

    func getFeedbackDetails(feedbackId: Int) async -> AppResult<FeedbackDetails> {
        await api.getFeedbackDetails(feedbackId: feedbackId).map { $0.toFeedbackDetails(fallbackFeedbackId: feedbackId) }
    }

    func launchFeedback(feedbackId: Int) async -> AppResult<FeedbackPage> {
        await api.submitFeedback(action: "launch", feedbackId: feedbackId, page: nil, responses: [:]).map { $0.toFeedbackPage(fallbackFeedbackId: feedbackId) }
    }

    func getFeedbackPage(feedbackId: Int, page: Int) async -> AppResult<FeedbackPage> {
        await api.submitFeedback(action: "page", feedbackId: feedbackId, page: page, responses: [:]).map { $0.toFeedbackPage(fallbackFeedbackId: feedbackId) }
    }

    func submitFeedbackPage(feedbackId: Int, page: Int, responses: [String: String]) async -> AppResult<FeedbackPage> {
        await api.submitFeedback(action: "submit_page", feedbackId: feedbackId, page: page, responses: responses).map { $0.toFeedbackPage(fallbackFeedbackId: feedbackId) }
    }
}
