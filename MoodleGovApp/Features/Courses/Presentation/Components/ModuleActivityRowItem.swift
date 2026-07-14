import SwiftUI

// MARK: - Activity Row Item
struct ModuleActivityRowItem: View {
    let activity: ModuleActivity
    let courseId: Int
    let hasCertificate: Bool
    let courseTitle: String?

    @State private var showCertificateAlert = false
    @State private var showAvailabilityAlert = false
    @AppStorage("selected_language") private var selectedLanguage: String = "en"

    private var type: String { activity.activityType.lowercased() }
    private var modName: String { (activity.modname ?? "").lowercased() }

    private var isLocked: Bool {
        activity.moduleLocked || !activity.activityAvailable
    }

    private var isCompleted: Bool {
        if let completion = activity.activityCompletion,
           completion.hasCompletion {
            return completion.isComplete
        }

        let status = activity.activityStatus
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()

        return status == "completed" || status == "complete"
    }

    private var completionInfo: ActivityCompletionInfo? {
        activity.activityCompletion
    }

    private var completionCriteria: [ActivityCompletionCriterion] {
        completionInfo?.criteria ?? []
    }

    private var showsCompletionRequirements: Bool {
        guard activity.activityIsCurrent,
              let completionInfo,
              completionInfo.hasCompletion,
              !completionCriteria.isEmpty else {
            return false
        }

        return true
    }

    private var isHighlighted: Bool {
        activity.activityIsCurrent && !isLocked
    }

    private var activityStatusText: String {
        if isLocked {
            return activity.availabilityMessage?.nilIfEmpty ?? String(localized: "Locked")
        }

        if let stateLabel = completionInfo?.stateLabel.nilIfEmpty {
            return displayStatusText(stateLabel)
        }

        return displayStatusText(activity.activityStatus.nilIfEmpty ?? "not_started")
    }

    private var activityStatusColor: Color {
        if isLocked { return SPAColor.textSecondary }
        if isCompleted { return SPAColor.success }
        return SPAColor.gold
    }
    private var isReading: Bool {
        type.contains("reading")
        || type.contains("resource")
        || type.contains("page")
        || type.contains("book")
        || type.contains("url")
        || modName == "resource"
        || modName == "page"
        || modName == "book"
        || modName == "url"
        || modName == "lesson"
        || modName == "label"
    }

    private var isLabel: Bool {
        type.contains("label") || modName == "label"
    }

    private var isQuiz: Bool {
        type.contains("exam") || type.contains("quiz") || modName == "quiz" || modName == "realtimequiz"
    }

    private var isSurvey: Bool {
        type.contains("survey") || type.contains("feedback") || modName == "feedback"
    }

    private var isAssignment: Bool {
        modName == "assign" || (type.contains("assignment") && modName != "workshop")
    }

    private var isVideo: Bool {
        type.contains("video") || type.contains("scorm") || modName == "scorm"
    }
    private var isScorm: Bool {
        type.contains("scorm") || modName == "scorm"
    }

    private var isCertificate: Bool {
        type.contains("certificate") || modName.contains("certificate")
    }

    private var isAttendance: Bool {
        type.contains("attendance") || modName == "attendance"
    }

    private var certificateExists: Bool {
        certificateIsCompleted
    }

    private var certificateIsCompleted: Bool {
        let status = activity.activityStatus.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let blocked = ["pending", "not stored", "not_stored", "not complete", "not_complete", "incomplete", "not_started", "not started"]
        if blocked.contains(status) { return false }
        return isCompleted || hasCertificate || status == "completed" || status == "complete" || status == "available"
    }

    private var iconName: String {
        if isLocked { return "lock.fill" }
        if isReading { return "book.fill" }
        if isQuiz { return "questionmark.circle.fill" }
        if isSurvey { return "list.bullet.clipboard.fill" }
        if isAssignment { return "doc.text.fill" }
        if isVideo { return "play.fill" }
        if isCertificate { return "rosette" }
        if isAttendance { return "person.crop.circle.badge.checkmark" }
        return "circle.fill"
    }

    var body: some View {
        Group {
            if isLocked {
                Button { showAvailabilityAlert = true } label: { rowContent }
                    .alert(String(localized: "Unavailable"), isPresented: $showAvailabilityAlert) {
                        Button(String(localized: "OK"), role: .cancel) { }
                    } message: {
                        Text(activity.availabilityMessage?.nilIfEmpty ?? String(localized: "This activity is not available yet."))
                    }
            } else if isLabel {
                NavigationLink {
                    LessonVideoView(
                        cmid: activity.cmid,
                        courseId: courseId,
                        fallbackWebViewURL: activity.webviewUrl,
                        forceReadingMode: true
                    )
                } label: {
                    rowContent
                }
            } else if isReading {
                NavigationLink {
                    LessonVideoView(
                        cmid: activity.cmid,
                        courseId: courseId,
                        fallbackWebViewURL: activity.webviewUrl,
                        forceReadingMode: true
                    )
                } label: {
                    rowContent
                }
            } else if modName == "realtimequiz" {
                NavigationLink {
                    LessonVideoView(
                        cmid: activity.cmid,
                        courseId: courseId,
                        fallbackWebViewURL: activity.webviewUrl,
                        forceReadingMode: true
                    )
                } label: {
                    rowContent
                }
            } else if isQuiz {
                NavigationLink {
                    QuizView(
                        quizId: activity.assignid == 0 ? activity.cmid : activity.assignid,
                        title: activity.activityTitle
                    )
                } label: {
                    rowContent
                }
            } else if isSurvey {
                NavigationLink {
                    SurveyView(
                        feedbackId: activity.assignid == 0 ? activity.cmid : activity.assignid,
                        title: activity.activityTitle
                    )
                } label: {
                    rowContent
                }
            } else if modName == "workshop" {
                NavigationLink {
                    LessonVideoView(
                        cmid: activity.cmid,
                        courseId: courseId,
                        fallbackWebViewURL: activity.webviewUrl,
                        forceReadingMode: true
                    )
                } label: {
                    rowContent
                }
            } else if isAssignment {
                NavigationLink {
                    AssignmentDetailsView(
                        assignmentId: activity.assignid == 0 ? activity.cmid : activity.assignid,
                        courseId: courseId
                    )
                } label: {
                    rowContent
                }
            } else if isVideo {
                NavigationLink {
                    LessonVideoView(
                        cmid: activity.cmid,
                        courseId: courseId,
                        fallbackWebViewURL: activity.webviewUrl,
                        isScormActivity: isScorm
                    )
                } label: {
                    rowContent
                }
            } else if isAttendance {
                NavigationLink {
                    AttendanceView(cmid: activity.cmid, title: activity.activityTitle)
                } label: {
                    rowContent
                }
            } else if isCertificate {
                if certificateExists {
                    TrainingCertificateCard(
                        title: courseTitle?.nilIfEmpty ?? activity.activityTitle,
                        instructor: nil,
                        completedDate: nil,
                        grade: nil,
                        isAvailable: certificateIsCompleted,
                        viewUrl: activity.webviewUrl,
                        certificateId: activity.cmid,
                        profileVM: AppAssembly.shared.makeProfileViewModel()
                    )
                    .padding(.vertical, 12)
                } else {
                    Button {
                        showCertificateAlert = true
                    } label: {
                        rowContent
                    }
                    .alert(String(localized: "certificate"), isPresented: $showCertificateAlert) {
                        Button(String(localized: "OK"), role: .cancel) { }
                    } message: {
                        Text(String(localized: "certificate_not_available"))
                    }
                }
            } else {
                NavigationLink {
                    LessonVideoView(
                        cmid: activity.cmid,
                        courseId: courseId,
                        fallbackWebViewURL: activity.webviewUrl,
                        forceReadingMode: true
                    )
                } label: {
                    rowContent
                }
            }
        }
        .buttonStyle(.plain)
    }

    private var rowContent: some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack(alignment: .top, spacing: 14) {
                Circle()
                    .fill(iconBackground)
                    .frame(width: 46, height: 46)
                    .overlay(
                        Image(systemName: isLocked ? "lock.fill" : "play.fill")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(iconColor)
                    )

                VStack(alignment: .leading, spacing: 5) {
                    Text(activity.activityTitle)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(isLocked ? SPAColor.textSecondary : SPAColor.textPrimary)
                        .lineLimit(3)
                        .multilineTextAlignment(.leading)

                    if !activitySubtitle.isEmpty {
                        Text(activitySubtitle)
                            .font(.system(size: 14, weight: .regular))
                            .foregroundColor(SPAColor.textSecondary)
                            .lineLimit(2)
                    }

                    Text(activityStatusText)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(activityStatusColor)
                        .padding(.top, 4)
                }

                Spacer(minLength: 0)
            }

            if showsCompletionRequirements {
                completionRequirementsView
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 15)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(isHighlighted ? SPAColor.gold.opacity(0.75) : Color.clear, lineWidth: 1.25)
        )
        .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .opacity(isLocked ? 0.62 : 1)
    }

    @ViewBuilder
    private var completionRequirementsView: some View {
        if completionInfo != nil {
            VStack(alignment: .leading, spacing: 12) {
                Text(completionRequirementsHeading)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(SPAColor.textPrimary)
                    .multilineTextAlignment(.leading)

                ForEach(completionCriteria) { criterion in
                    HStack(alignment: .top, spacing: 9) {
                        Image(systemName: criterion.met ? "checkmark.circle.fill" : "play.fill")
                            .font(.system(size: criterion.met ? 18 : 13, weight: .bold))
                            .foregroundColor(criterion.met ? SPAColor.success : SPAColor.textSecondary)
                            .frame(width: 20, height: 20)

                        Text(criterionText(criterion))
                            .font(.system(size: 13, weight: .regular))
                            .foregroundColor(SPAColor.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)

                        Spacer(minLength: 0)
                    }
                }
            }
            .padding(.top, 2)
        }
    }

    private func criterionText(_ criterion: ActivityCompletionCriterion) -> String {
        let text = [criterion.prefix.nilIfEmpty, criterion.label.nilIfEmpty]
            .compactMap { $0 }
            .joined(separator: " ")

        return replacingMoodlePlaceholder(in: text)
    }

    private var completionRequirementsHeading: String {
        guard let heading = completionInfo?.criteriaHeading.nilIfEmpty else {
            return String(localized: "Completion requirements")
        }

        return replacingMoodlePlaceholder(in: heading)
    }

    private func replacingMoodlePlaceholder(in text: String) -> String {
        text
            .replacingOccurrences(of: "{$a}", with: activity.activityTitle)
            .replacingOccurrences(of: "{a$}", with: activity.activityTitle)
    }

    private func displayStatusText(_ status: String) -> String {
        switch status.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() {
        case "not_started", "not started":
            return String(localized: "not_started")
        case "completed", "complete":
            return String(localized: "completed")
        default:
            return status
        }
    }

    private var iconBackground: Color {
        if isLocked { return SPAColor.textSecondary.opacity(0.10) }
        return SPAColor.gold.opacity(0.10)
    }

    private var iconColor: Color {
        if isLocked { return SPAColor.textSecondary }
        return SPAColor.gold
    }

    private var localizedActivityType: String {
        let key = activityTypeLocalizationKey
        return String(localized: String.LocalizationValue(key))
    }

    private var activityTypeLocalizationKey: String {
        if modName == "workshop" { return selectedLanguage == "ar" ? "ورشة عمل" : "Workshop" }
        if modName == "label" { return selectedLanguage == "ar" ? "ملصق" : "Label" }
        if modName == "lesson" { return selectedLanguage == "ar" ? "درس" : "Lesson" }
        if modName == "page" { return selectedLanguage == "ar" ? "صفحة" : "Page" }
        if modName == "realtimequiz" { return selectedLanguage == "ar" ? "اختبار مباشر" : "Realtime Quiz" }
        if isReading { return "reading" }
        if isQuiz { return "quiz" }
        if isSurvey { return "survey" }
        if isAssignment { return "assignment" }
        if isVideo { return modName == "scorm" || type.contains("scorm") ? "scorm" : "video" }
        if isCertificate { return "certificate" }
        if isAttendance { return "attendance" }
        if type.contains("file") { return "file" }
        if type.contains("lesson") { return "lesson" }
        return activity.activityType
    }

    private var activitySubtitle: String {
        var parts: [String] = []

        if let localizedType = localizedActivityType.nilIfEmpty {
            parts.append(localizedType)
        }

        if let duration = activity.activityDuration, !duration.isEmpty {
            parts.append(duration)
        }

        if let dueDate = activity.activityDueDate {
            parts.append(dueDate.formattedUnixDate)
        }

        return parts.joined(separator: " · ")
    }
}
