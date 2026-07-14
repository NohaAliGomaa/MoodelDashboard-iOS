import SwiftUI
import AVKit
import WebKit
import UIKit
import Combine

/// Renders standard learning activities. Package-player state and persistence
/// are owned by their dedicated feature and are absent from this type.
struct StandardLessonActivityView: View {
    let cmid: Int
    let courseId: Int?
    let fallbackWebViewURL: String?
    let forceReadingMode: Bool

    @ObservedObject private var vm: LessonVideoViewModel

    @Environment(\.dismiss) private var dismiss
    @AppStorage("selected_language") private var selectedLanguage: String = "en"
    @State private var navigationSelection: Int? = nil
    @Environment(\.presentationMode) private var presentationMode

    init(
        cmid: Int,
        courseId: Int? = nil,
        fallbackWebViewURL: String? = nil,
        forceReadingMode: Bool = false,
        viewModel: LessonVideoViewModel
    ) {
        self.cmid = cmid
        self.courseId = courseId
        self.fallbackWebViewURL = fallbackWebViewURL
        self.forceReadingMode = forceReadingMode
        _vm = ObservedObject(wrappedValue: viewModel)
    }

    private var lesson: Lesson? { vm.lesson }
    private var shouldShowCompletionRequirements: Bool {
        guard let completion = lesson?.activityCompletion else {
            return false
        }

        let tracking = completion.tracking?
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()

        return completion.hasCompletion?.value == true &&
               tracking == "automatic" &&
               !(completion.criteria ?? []).isEmpty
    }

    private var shouldShowMarkAsCompleted: Bool {
        guard let lesson else { return false }
        return !vm.isCompleted && !ScormActivityMatcher.isScorm(lesson)
    }

    private var fallbackWebURL: URL? {
        (
            lesson?.contentUrl?.nilIfEmpty
            ?? lesson?.launchUrl?.nilIfEmpty
            ?? lesson?.documentUrl?.nilIfEmpty
            ?? fallbackWebViewURL?.nilIfEmpty
        )
        .flatMap(URL.init(string:))
    }
    private func goBackToCourseOverview() {
        navigationSelection = nil
        presentationMode.wrappedValue.dismiss()
    }

    var body: some View {
        ZStack(alignment: .top) {
            SPAColor.surface.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    lessonHeader
                    nativePlayerSection

                    VStack(spacing: 18) {
                        if isReadingActivity {
                            if lesson?.shouldRenderNative != true, readingDescriptionText != nil {
                                readingDescriptionCard
                            }

                            // Native activities render their own fixed footer. Plain reading
                            // activities need this card here so the completion action is never lost.
                            if lesson?.shouldRenderNative != true {
                                progressBottomCard
                            }
                        } else {
                            if lesson?.description?.nilIfEmpty != nil {
                                aboutCard
                            }

                            if hasObjectives {
                                objectivesCard
                            }

                            if lesson?.fileAccessNote?.nilIfEmpty != nil {
                                fileAccessNoteCard
                            }

                            if shouldShowCompletionRequirements,
                               let completion = lesson?.activityCompletion {

                                VStack(alignment: .leading, spacing: 16) {
                                    if let heading = completion.criteriaHeading?
                                        .trimmingCharacters(in: .whitespacesAndNewlines),
                                       !heading.isEmpty {

                                        Text(heading)
                                            .font(.system(size: 17, weight: .bold))
                                            .foregroundColor(SPAColor.textPrimary)
                                    }

                                    if let stateLabel = completion.stateLabel?
                                        .trimmingCharacters(in: .whitespacesAndNewlines),
                                       !stateLabel.isEmpty {

                                        Text(stateLabel)
                                            .font(.system(size: 13, weight: .semibold))
                                            .foregroundColor(
                                                completion.isComplete?.value == true
                                                ? SPAColor.success
                                                : SPAColor.warning
                                            )
                                    }

                                    ForEach(
                                        Array((completion.criteria ?? []).enumerated()),
                                        id: \.offset
                                    ) { _, criterion in

                                        HStack(alignment: .top, spacing: 12) {
                                            Image(
                                                systemName: criterion.met?.value == true
                                                ? "checkmark.circle.fill"
                                                : "circle"
                                            )
                                            .font(.system(size: 20, weight: .semibold))
                                            .foregroundColor(
                                                criterion.met?.value == true
                                                ? SPAColor.success
                                                : SPAColor.textSecondary
                                            )

                                            VStack(alignment: .leading, spacing: 3) {
                                                if let prefix = criterion.prefix?
                                                    .trimmingCharacters(in: .whitespacesAndNewlines),
                                                   !prefix.isEmpty {

                                                    Text(prefix)
                                                        .font(.system(size: 12, weight: .bold))
                                                        .foregroundColor(SPAColor.textSecondary)
                                                }

                                                if let label = criterion.label?
                                                    .trimmingCharacters(in: .whitespacesAndNewlines),
                                                   !label.isEmpty {

                                                    Text(label)
                                                        .font(.system(size: 14, weight: .semibold))
                                                        .foregroundColor(SPAColor.textPrimary)
                                                }
                                            }

                                            Spacer()
                                        }
                                    }
                                }
                                .padding(20)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Color.white)
                                .cornerRadius(22)
                                .shadow(
                                    color: .black.opacity(0.06),
                                    radius: 14,
                                    x: 0,
                                    y: 6
                                )
                            }

                            progressBottomCard
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 20)
                    .padding(.bottom, 46)
                }
            }
        }
        .refreshable {
            await vm.load()
        }
        .navigationBarBackButtonHidden(true)
        .navigationBarHidden(true)
        .task {
            if vm.lesson == nil {
                await vm.load()
            }
        }
        .refreshOnReconnect(screenName: "ActivityScreen") {
            guard !vm.isLoading else {
                print("[Connectivity] reconnect refresh skipped: request already running")
                return
            }
            await vm.load()
        }
        .overlay {
            if vm.isLoading {
                SPALoadingOverlay()
            }
        }

        .alert(
            String(localized: "Unable to complete activity"),
            isPresented: Binding(
                get: { vm.errorMessage != nil },
                set: { if !$0 { vm.errorMessage = nil } }
            )
        ) {
            Button(String(localized: "OK"), role: .cancel) {
                vm.errorMessage = nil
            }
        } message: {
            Text(vm.errorMessage ?? "")
        }
        .alert(
            String(localized: "Completed"),
            isPresented: Binding(
                get: { vm.successMessage != nil },
                set: { if !$0 { vm.successMessage = nil } }
            )
        ) {
            Button(String(localized: "OK"), role: .cancel) {
                vm.successMessage = nil
            }
        } message: {
            Text(vm.successMessage ?? String(localized: "Activity marked as completed"))
        }
     
        .environment(\.locale, Locale(identifier: selectedLanguage))
        .environment(\.layoutDirection, selectedLanguage == "ar" ? .rightToLeft : .leftToRight)
        .id(selectedLanguage)
    }

    private var lessonHeader: some View {
        VStack(alignment: .leading, spacing: 18) {
            Button { goBackToCourseOverview() } label: {
                Image(systemName: selectedLanguage == "ar" ? "chevron.right" : "chevron.left")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(.white)
                    .frame(width: 44, height: 44)
                    .background(Color.white.opacity(0.16))
                    .clipShape(Circle())
            }
            .padding(.top, 22)

            HStack(spacing: 10) {
                if let badge = moduleBadgeText.nilIfEmpty {
                    Text(badge.uppercased())
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 7)
                        .background(Color.white.opacity(0.20))
                        .clipShape(Capsule())
                }

                if let moduleTitle = lesson?.moduleTitle.nilIfEmpty {
                    Text(moduleTitle)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.white.opacity(0.76))
                        .lineLimit(1)
                }
            }

            if let title = lesson?.activityTitle.nilIfEmpty {
                Text(title)
                    .font(.system(size: 28, weight: .bold))
                    .foregroundColor(.white)
                    .lineLimit(3)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack(spacing: 15) {
                if let type = lesson?.activityType.nilIfEmpty {
                    Label(localizedLessonActivityType(type), systemImage: isReadingActivity ? "book.fill" : "play.fill")
                }

                if !durationText.isEmpty {
                    Label(durationText, systemImage: "clock.fill")
                }

                if let position = lesson?.lessonPosition.nilIfEmpty {
                    Label(position, systemImage: "checklist")
                }
            }
            .font(.system(size: 12, weight: .medium))
            .foregroundColor(.white)

            if displayProgressPercent > 0 {
                HStack(spacing: 12) {
                    ProgressView(value: Double(displayProgressPercent), total: 100)
                        .tint(SPAColor.gold)

                    Text("\(displayProgressPercent)% \(String(localized: "done"))")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.white.opacity(0.62))
                }
                .padding(.top, 4)
            }
        }
        .padding(.horizontal, 22)
        .padding(.bottom, 24)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(SPAHeaderBackground().ignoresSafeArea(edges: .top))
    }

    private var nativePlayerSection: some View {
        ZStack {
            SPAColor.navyDark

             if let lesson, lesson.shouldRenderNative {
                  NativeActivityView(
                      lesson: lesson,
                      isBusy: vm.isMarkingComplete,
                      onMarkComplete: { Task { await vm.markCompleted() } },
                      onPrevious: {
                          if let prev = lesson.previousCmid, lesson.hasPrevious == true {
                              Task { await vm.load(cmid: prev) }
                          }
                      },
                      onNext: {
                          if let next = lesson.nextCmid, lesson.hasNext == true {
                              Task { await vm.load(cmid: next) }
                          }
                      },
                      onProcess: { action, payload in Task { await vm.processNativeAction(action: action, payload: payload) } }
                  )
              } else if let url = primaryVideoURL {
                  VideoPlayer(player: AVPlayer(url: url))
              } else if let webURL = fallbackWebURL {
                  LessonWebView(url: webURL)
              } else if let image = primaryImageURL {
                  AsyncImage(url: image) { phase in
                      if case .success(let image) = phase {
                          image.resizable().scaledToFill()
                      } else {
                          emptyPlayerPlaceholder
                      }
                  }
              } else {
                  emptyPlayerPlaceholder
              }

             if !isReadingActivity {
                 VStack {
                     HStack {
                         Text(String(localized: "Live Training"))
                             .font(.system(size: 12, weight: .bold))
                             .foregroundColor(.white)
                             .padding(.horizontal, 14)
                             .padding(.vertical, 7)
                             .background(Color.black.opacity(0.36))
                             .clipShape(Capsule())

                         Spacer()

                         HStack(spacing: 5) {
                             Image(systemName: "arrow.up.left.and.arrow.down.right")
                                 .font(.system(size: 10, weight: .bold))
                             Text(String(localized: "Full Screen"))
                         }
                         .font(.system(size: 12, weight: .medium))
                         .foregroundColor(.white)
                         .padding(.horizontal, 12)
                         .padding(.vertical, 7)
                         .background(Color.black.opacity(0.30))
                         .clipShape(Capsule())
                     }

                     Spacer()
                 }
                 .padding(16)
             }

        }
        .frame(height: playerHeight)
        .clipped()
    }

    private var emptyPlayerPlaceholder: some View {
        VStack(spacing: 14) {
            Circle()
                .fill(Color.white.opacity(0.18))
                .frame(width: 88, height: 88)
                .overlay(Circle().stroke(Color.white.opacity(0.34), lineWidth: 8))
                .overlay(
                    Image(systemName: isReadingActivity ? "book.fill" : "play.fill")
                        .font(.system(size: 32, weight: .bold))
                        .foregroundColor(.white)
                )

            Text(String(localized: "No content available"))
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(.white.opacity(0.72))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var readingDescriptionCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(String(localized: "Description"))
                .font(.system(size: 17, weight: .bold))
                .foregroundColor(SPAColor.textPrimary)

            if let description = readingDescriptionText {
                Text(description)
                    .font(.system(size: 14))
                    .foregroundColor(SPAColor.textSecondary)
                    .lineSpacing(4)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white)
        .cornerRadius(22)
        .shadow(color: .black.opacity(0.06), radius: 14, x: 0, y: 6)
    }

    private var aboutCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(String(localized: "About this Lesson"))
                .font(.system(size: 17, weight: .bold))
                .foregroundColor(SPAColor.textPrimary)

            if let description = lesson?.description?.nilIfEmpty {
                Text(description)
                    .font(.system(size: 14))
                    .foregroundColor(SPAColor.textSecondary)
                    .lineSpacing(4)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack(spacing: 8) {
                if let type = lesson?.activityType.nilIfEmpty {
                    lessonTag(localizedLessonActivityType(type))
                }

                if let mod = lesson?.modname?.nilIfEmpty {
                    lessonTag(mod)
                }

                if !durationText.isEmpty {
                    lessonTag(durationText)
                }
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white)
        .cornerRadius(22)
        .shadow(color: .black.opacity(0.06), radius: 14, x: 0, y: 6)
    }

    private func lessonTag(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 12, weight: .semibold))
            .foregroundColor(SPAColor.navyMid)
            .lineLimit(1)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(SPAColor.navyMid.opacity(0.10))
            .clipShape(Capsule())
    }

    private var objectivesCard: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text(String(localized: "Learning Objectives"))
                .font(.system(size: 17, weight: .bold))
                .foregroundColor(SPAColor.textPrimary)

            ForEach(Array(validObjectives.enumerated()), id: \.offset) { _, obj in
                HStack(alignment: .top, spacing: 14) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 26))
                        .foregroundColor(SPAColor.success)

                    Text(obj)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(SPAColor.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)

                    Spacer()
                }
            }
        }
        .padding(20)
        .background(Color.white)
        .cornerRadius(22)
        .shadow(color: .black.opacity(0.06), radius: 14, x: 0, y: 6)
    }

    private var progressBottomCard: some View {
        VStack(spacing: 16) {
            if displayProgressPercent > 0 {
                HStack(spacing: 12) {
                    Text(String(localized: "MODULE PROGRESS"))
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(SPAColor.textSecondary)

                    ProgressView(
                        value: Double(displayProgressPercent),
                        total: 100
                    )
                    .tint(SPAColor.gold)

                    Text("\(displayProgressPercent)%")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(SPAColor.navyMid)
                }
            }

            if let lesson {
                HStack(spacing: 12) {
                    Button {
                        if let previousCmid = lesson.previousCmid,
                           lesson.hasPrevious == true {

                            Task {
                                await vm.load(cmid: previousCmid)
                            }
                        }
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "chevron.left")
                            Text(String(localized: "Previous"))
                        }
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(SPAColor.navyMid)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Color.white)
                        .cornerRadius(12)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(
                                    Color.black.opacity(0.06),
                                    lineWidth: 1
                                )
                        )
                    }
                    .disabled(lesson.hasPrevious != true)

                    Button {
                        if let nextCmid = lesson.nextCmid,
                           lesson.hasNext == true {

                            Task {
                                await vm.load(cmid: nextCmid)
                            }
                        }
                    } label: {
                        HStack(spacing: 8) {
                            Text(String(localized: "Next Lesson"))
                            Image(systemName: "chevron.right")
                        }
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(SPAColor.gold)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Color.white)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(
                                    SPAColor.gold,
                                    lineWidth: 1.4
                                )
                        )
                    }
                    .disabled(lesson.hasNext != true)
                }

                if shouldShowMarkAsCompleted {
                    Button {
                        Task {
                            await vm.markCompleted()
                        }
                    } label: {
                        HStack(spacing: 10) {
                            if vm.isMarkingComplete {
                                ProgressView()
                                    .tint(.white)
                            } else {
                                Image(systemName: "checkmark")
                                Text(String(localized: "Mark as Completed"))
                            }
                        }
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 56)
                        .background(SPAColor.gold)
                        .cornerRadius(16)
                    }
                    .disabled(vm.isMarkingComplete)
                }
            }
        }
        .padding(20)
        .background(Color.white)
        .cornerRadius(22)
        .shadow(
            color: .black.opacity(0.08),
            radius: 18,
            x: 0,
            y: 8
        )
    }

    @ViewBuilder
    private var fileAccessNoteCard: some View {
        if let note = lesson?.fileAccessNote?.nilIfEmpty {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "info.circle.fill")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(SPAColor.gold)
                    .padding(.top, 2)

                Text(note)
                    .font(SPFont.bodySecondary())
                    .foregroundColor(SPAColor.textSecondary)
                    .lineSpacing(3)

                Spacer(minLength: 0)
            }
            .padding(16)
            .background(SPAColor.gold.opacity(0.06))
            .cornerRadius(18)
        }
    }

    private var displayProgressPercent: Int {
        clampPercent(vm.progressPercent)
    }

    private func clampPercent(_ value: Int) -> Int {
        min(max(value, 0), 100)
    }

    private var moduleBadgeText: String {
        let moduleNumber = lesson?.moduleNumber ?? 0
        if moduleNumber > 0 {
            return "\(String(localized: "Module")) \(moduleNumber)"
        }
        if let type = lesson?.activityType.nilIfEmpty { return localizedLessonActivityType(type) }
        return ""
    }

    private var isReadingActivity: Bool {
        if forceReadingMode { return true }

        let kind = [lesson?.mediaKind, lesson?.activityType, lesson?.modname]
            .compactMap { $0?.lowercased() }
            .joined(separator: " ")

        return kind.contains("reading")
            || kind.contains("resource")
            || kind.contains("file")
            || kind.contains("page")
            || kind.contains("book")
            || kind.contains("url")
    }

    private func localizedLessonActivityType(_ value: String) -> String {
        let lowered = value.lowercased()
        let key: String
        if lowered.contains("reading") { key = "reading" }
        else if lowered.contains("resource") { key = "resource" }
        else if lowered.contains("file") { key = "file" }
        else if lowered.contains("quiz") || lowered.contains("exam") { key = "quiz" }
        else if lowered.contains("survey") || lowered.contains("feedback") { key = "survey" }
        else if lowered.contains("assignment") || lowered.contains("assign") { key = "assignment" }
        else if lowered.contains("certificate") { key = "certificate" }
        else if lowered.contains("attendance") { key = "attendance" }
        else if lowered.contains("video") { key = "video" }
        else if lowered.contains("lesson") { key = "lesson" }
        else { return value }
        return String(localized: String.LocalizationValue(key))
    }

    private var readingDescriptionText: String? {
        lesson?.description?.nilIfEmpty
    }

    private var playerHeight: CGFloat {
        if lesson?.shouldRenderNative == true { return max(UIScreen.main.bounds.height * 0.82, 680) }
        return isReadingActivity ? max(UIScreen.main.bounds.height * 0.58, 430) : 210
    }

    private var primaryVideoURL: URL? {
        if let value = lesson?.videoUrl?.nilIfEmpty, let url = URL(string: value) { return url }
        if let value = videoFiles.first?.url, let url = URL(string: value) { return url }
        return nil
    }

    private var primaryImageURL: URL? {
        if let value = lesson?.imageUrl?.nilIfEmpty, let url = URL(string: value) { return url }
        if let value = imageFiles.first?.url, let url = URL(string: value) { return url }
        return nil
    }

    private var imageFiles: [LessonMediaFile] {
        lesson?.mediaFiles.filter { isImageFile($0) } ?? []
    }

    private var videoFiles: [LessonMediaFile] {
        lesson?.mediaFiles.filter { isVideoFile($0) } ?? []
    }

    private var validObjectives: [String] {
        lesson?.learningObjectives.compactMap { $0.nilIfEmpty } ?? []
    }

    private var hasObjectives: Bool {
        !validObjectives.isEmpty
    }

    private func isImageFile(_ file: LessonMediaFile) -> Bool {
        let kind = (file.mediaKind ?? "").lowercased()
        let mime = (file.mimetype ?? "").lowercased()
        return kind == "image" || mime.hasPrefix("image/")
    }

    private func isVideoFile(_ file: LessonMediaFile) -> Bool {
        let kind = (file.mediaKind ?? "").lowercased()
        let mime = (file.mimetype ?? "").lowercased()
        return kind == "video" || mime.hasPrefix("video/")
    }

    private var durationText: String {
        let seconds = lesson?.durationSeconds ?? 0
        guard seconds > 0 else { return "" }

        let minutes = seconds / 60
        let rest = seconds % 60

        return rest == 0
        ? "\(minutes) \(String(localized: "min"))"
        : String(format: "%d:%02d", minutes, rest)
    }

}
