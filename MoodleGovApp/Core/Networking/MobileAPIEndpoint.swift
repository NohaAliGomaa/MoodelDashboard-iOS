import Foundation
import Security

enum MobileAPIEndpoint: CaseIterable {
    /// Auth/Get Token (Login)
    case getTokenLogin
    /// Auth/Site Info
    case siteInfo
    /// Auth/Forgot Password
    case forgotPassword
    /// Read — Dashboard & Courses/Participant Dashboard (all)
    case participantDashboardAll
    /// Read — Dashboard & Courses/Participant Dashboard (filter=active)
    case participantDashboardFilterActive
    /// Read — Dashboard & Courses/Course Overview
    case courseOverview
    /// Read — Dashboard & Courses/Course Resources
    case courseResources
    /// Read — Dashboard & Courses/Calendar Events
    case calendarEvents
    /// Read — Dashboard & Courses/Library
    case library
    /// Read — Learning Activities/Activity
    case activity
    /// Read — Lesson & Assignments/Video Lesson
    case videoLesson
    /// Read — Lesson & Assignments/Assignment Details
    case assignmentDetails
    /// Read — Lesson & Assignments/Tasks
    case tasks
    /// Read — Lesson & Assignments/Grades
    case grades
    /// Read — Profile & Notifications/User Profile
    case userProfile
    /// Read — Profile & Notifications/Notifications
    case notifications
    /// Read — Profile & Notifications/Notifications (unread only)
    case notificationsUnreadOnly
    /// Write — Profile/Edit Profile — Load (save=0)
    case editProfileLoadSave0
    /// Write — Profile/Edit Profile — Save (save=1)
    case editProfileSaveSave1
    /// Write — Profile/Set Language (en)
    case setLanguageEn
    /// Write — Profile/Profile Photo — Upload Draft
    case profilePhotoUploadDraft
    /// Write — Profile/Profile Photo — Apply
    case profilePhotoApply
    /// Write — Assignments/Assignment Submit — Pre-fill (save=0)
    case assignmentSubmitPreFillSave0
    /// Write — Assignments/Assignment Submit — File Upload Draft
    case assignmentSubmitFileUploadDraft
    /// Write — Assignments/Assignment Submit — File (submit=1)
    case assignmentSubmitFileSubmit1
    /// Write — Assignments/Assignment Submit — Online Text (submit=1)
    case assignmentSubmitOnlineTextSubmit1
    /// Exams — Native Quiz/Get Quiz Details
    case getQuizDetails
    /// Exams — Native Quiz/Start Attempt (action=start)
    case startAttemptActionStart
    /// Exams — Native Quiz/Get Attempt Page (action=page)
    case getAttemptPageActionPage
    /// Exams — Native Quiz/Submit Attempt (action=submit)
    case submitAttemptActionSubmit
    /// Exams — Native Quiz/Review Attempt (action=review)
    case reviewAttemptActionReview
    /// Feedback / Survey/Get Feedback Details
    case getFeedbackDetails
    /// Feedback / Survey/Launch Feedback (action=launch)
    case launchFeedbackActionLaunch
    /// Feedback / Survey/Get Feedback Page (action=page)
    case getFeedbackPageActionPage
    /// Feedback / Survey/Submit Feedback Page (action=submit_page)
    case submitFeedbackPageActionSubmitPage
    /// Certificate/Get Certificate
    case getCertificate
    /// Certificate/Download Certificate PDF
    case downloadCertificatePdf
    /// Write — Activity & Notifications/Mark Activity Complete
    case markActivityComplete
    /// Write — Activity & Notifications/Mark All Notifications Read
    case markAllNotificationsRead

    var wsfunction: String? {
        switch self {
        case .getTokenLogin: return nil
        case .siteInfo: return "core_webservice_get_site_info"
        case .forgotPassword: return "core_auth_request_password_reset"
        case .participantDashboardAll: return "local_mobileapi_get_participant_dashboard"
        case .participantDashboardFilterActive: return "local_mobileapi_get_participant_dashboard"
        case .courseOverview: return "local_mobileapi_get_course_overview"
        case .courseResources: return "local_mobileapi_get_course_resources"
        case .calendarEvents: return "local_mobileapi_get_calendar_events"
        case .library: return "local_mobileapi_get_library"
        case .activity: return "local_mobileapi_get_activity"
        case .videoLesson: return "local_mobileapi_get_lesson"
        case .assignmentDetails: return "local_mobileapi_get_assignment_details"
        case .tasks: return "local_mobileapi_get_tasks"
        case .grades: return "local_mobileapi_get_grades"
        case .userProfile: return "local_mobileapi_get_user_profile"
        case .notifications: return "local_mobileapi_get_notifications"
        case .notificationsUnreadOnly: return "local_mobileapi_get_notifications"
        case .editProfileLoadSave0: return "local_mobileapi_update_user_profile"
        case .editProfileSaveSave1: return "local_mobileapi_update_user_profile"
        case .setLanguageEn: return "local_mobileapi_update_user_profile"
        case .profilePhotoUploadDraft: return "core_files_upload"
        case .profilePhotoApply: return "core_user_update_picture"
        case .assignmentSubmitPreFillSave0: return "local_mobileapi_submit_assignment"
        case .assignmentSubmitFileUploadDraft: return "core_files_upload"
        case .assignmentSubmitFileSubmit1: return "local_mobileapi_submit_assignment"
        case .assignmentSubmitOnlineTextSubmit1: return "local_mobileapi_submit_assignment"
        case .getQuizDetails: return "local_mobileapi_get_quiz_details"
        case .startAttemptActionStart: return "local_mobileapi_process_quiz"
        case .getAttemptPageActionPage: return "local_mobileapi_process_quiz"
        case .submitAttemptActionSubmit: return "local_mobileapi_process_quiz"
        case .reviewAttemptActionReview: return "local_mobileapi_process_quiz"
        case .getFeedbackDetails: return "local_mobileapi_get_feedback_details"
        case .launchFeedbackActionLaunch: return "local_mobileapi_submit_feedback"
        case .getFeedbackPageActionPage: return "local_mobileapi_submit_feedback"
        case .submitFeedbackPageActionSubmitPage: return "local_mobileapi_submit_feedback"
        case .getCertificate: return "local_mobileapi_get_certificate"
        case .downloadCertificatePdf: return "{{moodle_url}}/local/mobileapi/certificate_download.php?token={{token}}&wstoken={{token}}&cmid={{certificate_cmid}}"
        case .markActivityComplete: return "local_mobileapi_mark_activity_complete"
        case .markAllNotificationsRead: return "local_mobileapi_mark_notifications_read"
        }
    }

    var method: String {
        switch self {
        case .getTokenLogin: return "POST"
        case .siteInfo: return "GET"
        case .forgotPassword: return "POST"
        case .participantDashboardAll: return "GET"
        case .participantDashboardFilterActive: return "GET"
        case .courseOverview: return "GET"
        case .courseResources: return "GET"
        case .calendarEvents: return "GET"
        case .library: return "GET"
        case .activity: return "GET"
        case .videoLesson: return "GET"
        case .assignmentDetails: return "GET"
        case .tasks: return "GET"
        case .grades: return "GET"
        case .userProfile: return "GET"
        case .notifications: return "GET"
        case .notificationsUnreadOnly: return "GET"
        case .editProfileLoadSave0: return "GET"
        case .editProfileSaveSave1: return "POST"
        case .setLanguageEn: return "POST"
        case .profilePhotoUploadDraft: return "POST"
        case .profilePhotoApply: return "POST"
        case .assignmentSubmitPreFillSave0: return "POST"
        case .assignmentSubmitFileUploadDraft: return "POST"
        case .assignmentSubmitFileSubmit1: return "POST"
        case .assignmentSubmitOnlineTextSubmit1: return "POST"
        case .getQuizDetails: return "GET"
        case .startAttemptActionStart: return "POST"
        case .getAttemptPageActionPage: return "POST"
        case .submitAttemptActionSubmit: return "POST"
        case .reviewAttemptActionReview: return "POST"
        case .getFeedbackDetails: return "GET"
        case .launchFeedbackActionLaunch: return "POST"
        case .getFeedbackPageActionPage: return "POST"
        case .submitFeedbackPageActionSubmitPage: return "POST"
        case .getCertificate: return "GET"
        case .downloadCertificatePdf: return "GET"
        case .markActivityComplete: return "GET"
        case .markAllNotificationsRead: return "GET"
        }
    }

    var isTokenLogin: Bool { self == .getTokenLogin }
}
