import Foundation

// MARK: - Grades

struct GradesScreenData: Codable {
    let overallPerformance: Int
    let completedCount: Int
    let certificatesCount: Int
    let pendingCount: Int
    let assessments: [AssessmentResult]
    let completedPrograms: [CompletedProgram]
}

struct AssessmentResult: Codable, Identifiable {
    let id: Int
    /// Course module id returned by the grades endpoint when available.
    /// For quizzes this is the safest value to open QuizView, because the
    /// quiz details endpoint in the app is already wired from course cards
    /// with the activity cmid when assignid is not present.
    let cmid: Int?
    let title: String
    let courseName: String
    let type: AssessmentType
    let score: Int?
    let maxScore: Int
    let status: AssessmentStatus

    var quizNavigationId: Int { cmid ?? id }
}

enum AssessmentType: String, Codable {
    case report = "REPORT"
    case quiz = "QUIZ"
    case examination = "EXAMINATION"
}

enum AssessmentStatus: String, Codable {
    case excellent = "Excellent"
    case veryGood = "Very Good"
    case pendingReview = "Pending Review"
}

struct CompletedProgram: Codable, Identifiable {
    var id: Int { abs(title.hashValue) }
    let title: String
    let instructor: String?
    let completedDate: String?
    let finalGrade: Int?
    let imageUrl: String?
    let certificateUrl: String?
    let isCertificateAvailable: Bool
}

struct GradesTable: Codable {
    let courseId: Int?
    let userId: Int?
    let items: [GradeTableItem]
    var finalGradePercent: Int? { items.compactMap(\.scorePercent).last }
}

struct GradeTableItem: Codable, Identifiable {
    let id: Int
    let title: String
    let type: String?
    let gradeText: String?
    let rangeText: String?
    let percentageText: String?
    let scorePercent: Int?
    let maxGrade: Double?
}

struct GradeItem: Codable, Identifiable {
    let id: Int
    let title: String
    let type: String?
    let scorePercent: Int?
}

struct CourseGradeSummary: Codable {
    let courseId: Int
    let grade: String?
    let rawGrade: String?
}
