import Foundation

struct MobileGradesDTO: Decodable {
    let overallPerformancePercent: FlexibleDouble?
    let completedCount: Int?
    let certificatesCount: Int?
    let pendingCount: Int?
    let assessments: [MobileAssessmentDTO]?
    let completedPrograms: [MobileCompletedProgramDTO]?
    enum CodingKeys: String, CodingKey { case overallPerformancePercent = "overall_performance_percent", completedCount = "completed_count", certificatesCount = "certificates_count", pendingCount = "pending_count", assessments, completedPrograms = "completed_programs" }
}

struct MobileAssessmentDTO: Decodable {
    let id: Int?
    let title: String?
    let type: String?
    let courseName: String?
    let gradeRaw: FlexibleDouble?
    let gradeMax: FlexibleDouble?
    let gradePercent: FlexibleDouble?
    let gradeLabel: String?
    let status: String?
    let cmid: Int?
    enum CodingKeys: String, CodingKey { case id, title, type, courseName = "course_name", gradeRaw = "grade_raw", gradeMax = "grade_max", gradePercent = "grade_percent", gradeLabel = "grade_label", status, cmid }
}

struct MobileCompletedProgramDTO: Decodable { let courseTitle: String?; let courseImage: String?; let instructorName: String?; let completionDate: FlexibleString?; let finalGradePercent: FlexibleDouble?; let certificateStatus: String?; let certificateUrl: String?; enum CodingKeys: String, CodingKey { case courseTitle = "course_title", courseImage = "course_image", instructorName = "instructor_name", completionDate = "completion_date", finalGradePercent = "final_grade_percent", certificateStatus = "certificate_status", certificateUrl = "certificate_url" } }

extension MobileAssessmentDTO { func toDomain() -> AssessmentResult { let t = (type ?? "").lowercased(); let at: AssessmentType = t.contains("quiz") ? .quiz : (t.contains("exam") ? .examination : .report); let label = gradeLabel ?? status ?? "Pending Review"; let st: AssessmentStatus = label.lowercased().contains("excellent") ? .excellent : (label.lowercased().contains("good") ? .veryGood : .pendingReview); return AssessmentResult(id: id ?? cmid ?? abs((title ?? "assessment").hashValue), cmid: cmid, title: title ?? "Assessment", courseName: courseName ?? "", type: at, score: gradePercent?.value.map(Int.init) ?? gradeRaw?.value.map(Int.init), maxScore: Int(gradeMax?.value ?? 100), status: st) } }

extension MobileCompletedProgramDTO { func toDomain() -> CompletedProgram { CompletedProgram(title: courseTitle ?? "Program", instructor: instructorName, completedDate: completionDate?.value, finalGrade: finalGradePercent?.value.map(Int.init), imageUrl: courseImage, certificateUrl: certificateUrl, isCertificateAvailable: !(certificateUrl ?? "").isEmpty && (certificateStatus ?? "").lowercased() != "pending") } }

extension MobileGradesDTO { func toDomain() -> GradesScreenData { GradesScreenData(overallPerformance: Int(overallPerformancePercent?.value ?? 0), completedCount: completedCount ?? 0, certificatesCount: certificatesCount ?? 0, pendingCount: pendingCount ?? 0, assessments: (assessments ?? []).map{$0.toDomain()}, completedPrograms: (completedPrograms ?? []).map{$0.toDomain()}) } }
