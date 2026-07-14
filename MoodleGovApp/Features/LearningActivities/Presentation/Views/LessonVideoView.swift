import SwiftUI

/// Activity entry point. It loads the lesson once, then routes to either the
/// isolated SCORM feature or the standard activity renderer.
struct LessonVideoView: View {
    let cmid: Int
    let courseId: Int?
    let fallbackWebViewURL: String?
    let forceReadingMode: Bool
    let isScormActivity: Bool

    @StateObject private var viewModel: LessonVideoViewModel

    init(
        cmid: Int,
        courseId: Int? = nil,
        fallbackWebViewURL: String? = nil,
        forceReadingMode: Bool = false,
        isScormActivity: Bool = false,
        viewModel: LessonVideoViewModel? = nil
    ) {
        self.cmid = cmid
        self.courseId = courseId
        self.fallbackWebViewURL = fallbackWebViewURL
        self.forceReadingMode = forceReadingMode
        self.isScormActivity = isScormActivity
        _viewModel = StateObject(
            wrappedValue: viewModel ?? AppAssembly.shared.makeLessonVideoViewModel(
                cmid: cmid,
                loadsFromLessonEndpoint: isScormActivity
            )
        )
    }

    var body: some View {
        Group {
            if ScormActivityMatcher.isScorm(viewModel.lesson) {
                ScormActivityView(cmid: cmid, courseId: courseId, viewModel: viewModel)
            } else {
                StandardLessonActivityView(
                    cmid: cmid,
                    courseId: courseId,
                    fallbackWebViewURL: fallbackWebViewURL,
                    forceReadingMode: forceReadingMode,
                    viewModel: viewModel
                )
            }
        }
    }
}
