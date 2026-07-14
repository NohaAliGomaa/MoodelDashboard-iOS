import Foundation

// MARK: - Quiz / Feedback Flow

struct QuizDetails: Identifiable {
    var id: Int { quizId }
    let quizId: Int
    let cmid: Int?
    let courseId: Int?
    let courseName: String
    let title: String
    let intro: String
    let grade: Double?
    let attemptsAllowed: Int?
    let canAttempt: Bool
    let bestGrade: Double?
    let attempts: [QuizAttemptSummary]
}

struct QuizAttemptSummary: Identifiable {
    let attemptId: Int
    let state: String
    let timeStart: Int?
    let timeFinish: Int?
    let sumGrades: Double?
    var id: Int { attemptId }
}

struct QuizAttemptPage {
    let success: Bool
    let action: String
    let attemptId: Int
    let page: Int
    let nextPage: Int?
    let state: String?
    let questions: [QuizQuestion]
}

struct QuizQuestion: Identifiable {
    let slot: Int
    let number: String
    let type: String
    let status: String
    let maxMark: Double?
    let html: String
    let text: String
    let answerName: String?
    let sequenceCheckName: String?
    let sequenceCheckValue: String?
    let options: [QuizAnswerOption]
    let textInputs: [QuizTextInput]
    let matchInputs: [QuizMatchInput]
    let allowsMultipleAnswers: Bool
    var id: Int { slot }
}

struct QuizAnswerOption: Identifiable, Hashable {
    let id: String
    let name: String
    let label: String
    let value: String
}

struct QuizTextInput: Identifiable, Hashable {
    let id: String
    let name: String
    let placeholder: String
    let isLongText: Bool
}

struct QuizMatchInput: Identifiable, Hashable {
    let id: String
    let name: String
    let prompt: String
    let options: [QuizAnswerOption]
}

struct FeedbackDetails: Identifiable {
    var id: Int { feedbackId }
    let feedbackId: Int
    let cmid: Int?
    let courseId: Int?
    let courseName: String
    let title: String
    let intro: String
    let completed: Bool?
    let canSubmit: Bool
    let pageCount: Int
    let items: [FeedbackItem]
}

struct FeedbackPage {
    let success: Bool
    let action: String
    let feedbackId: Int
    let page: Int
    let nextPage: Int?
    let hasPreviousPage: Bool
    let hasNextPage: Bool
    let items: [FeedbackItem]
}

struct FeedbackItem: Identifiable {
    let id: String
    let itemId: Int
    let name: String
    let label: String
    let type: String
    let html: String
    let presentation: String
    let required: Bool
    let hasValue: Bool
    let options: [FeedbackOption]
}

struct FeedbackOption: Identifiable, Hashable {
    let id: String
    let label: String
    let value: String
}
