import Foundation

protocol QuizFeedbackRepositoryProtocol {
    func getQuizDetails(quizId: Int) async -> AppResult<QuizDetails>
    func startQuizAttempt(quizId: Int) async -> AppResult<QuizAttemptPage>
    func getQuizAttemptPage(quizId: Int?, attemptId: Int?, page: Int) async -> AppResult<QuizAttemptPage>
    func submitQuizAttempt(attemptId: Int, page: Int, answers: [String: String]) async -> AppResult<QuizAttemptPage>
    func reviewQuizAttempt(attemptId: Int, page: Int) async -> AppResult<QuizAttemptPage>

    func getFeedbackDetails(feedbackId: Int) async -> AppResult<FeedbackDetails>
    func launchFeedback(feedbackId: Int) async -> AppResult<FeedbackPage>
    func getFeedbackPage(feedbackId: Int, page: Int) async -> AppResult<FeedbackPage>
    func submitFeedbackPage(feedbackId: Int, page: Int, responses: [String: String]) async -> AppResult<FeedbackPage>
}
