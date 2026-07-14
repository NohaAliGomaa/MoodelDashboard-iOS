import SwiftUI
import Foundation
import UIKit
import AVKit
import WebKit

// MARK: - Main native activity renderer

struct NativeActivityView: View {
    let lesson: Lesson
    let isBusy: Bool
    let onMarkComplete: () -> Void
    let onPrevious: () -> Void
    let onNext: () -> Void
    let onProcess: (_ action: String, _ payload: [String: Any]) -> Void
    private var kind: String {
        (payload?.type ?? lesson.resolvedNativeKind).lowercased()
    }

    private var isCompleted: Bool {
        lesson.activityCompletion?.isComplete?.value
            ?? lesson.isCompleted
    }
    @AppStorage("selected_language") private var selectedLanguage: String = "en"
    @State private var selectedChapterId: Int?
    @State private var selectedLessonPageIndex: Int?
    @State private var textInput: String = ""
    @State private var titleInput: String = ""
    @State private var selectedSessionId: String = ""
    @State private var selectedStatusId: String = ""
    @State private var selectedDiscussionId: String?
    @State private var replyText: String = ""
    @State private var discussionTitle: String = ""
    @State private var discussionMessage: String = ""
    @StateObject private var nativeGameModalBridge = NativeGameModalBridge()

    private var payload: AnyActivityPayload? {
        guard let raw = lesson.nativePayload?.data(using: .utf8) else { return nil }
        return try? JSONDecoder().decode(AnyActivityPayload.self, from: raw)
    }


    private var alignment: HorizontalAlignment { selectedLanguage == "ar" ? .trailing : .leading }
    private var textAlignment: TextAlignment { selectedLanguage == "ar" ? .trailing : .leading }
    private var frameAlignment: Alignment { selectedLanguage == "ar" ? .trailing : .leading }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView(showsIndicators: false) {
                VStack(alignment: alignment, spacing: 16) {
                    titleCard

                    switch kind {
                    case "lesson": lessonView
                    case "page": nativeHtmlReadingView
                    case "label": labelReadingView
                    case "book": bookView
                    case "glossary": glossaryView
                    case "folder": folderView
                    case "resource": resourceView
                    case "url": urlView
                    case "attendance", "subjectattendance": attendanceView
                    case "chat": chatView
                    case "forum": forumView
                    case "workshop": workshopView
                    case "realtimequiz", "realquiz", "realquize", "realqiuze": realtimeQuizView
                    case "wiki": wikiView
                    case "lti": ltiView
                    default: fallbackNativeView
                    }
                }
                .padding(20)
            }
            if kind == "chat" {
                chatFixedComposer
            }
            if kind == "forum" {
                forumFixedAddDiscussion
            }
            footerButtons
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 16)
                .background(Color.white.shadow(color: .black.opacity(0.08), radius: 10, x: 0, y: -4))
        }
        .overlay {
            if let modal = nativeGameModalBridge.modal {
                NativeGameModalOverlay(modal: modal) { answerId in
                    nativeGameModalBridge.answer(answerId)
                }
            }
        }
        .background(SPAColor.surface)
        .onAppear { setupDefaults() }
    }
    private var forumFixedAddDiscussion: some View {
        VStack(spacing: 8) {
            TextField(LocalizedStringKey("Discussion title"), text: $discussionTitle)
                .textFieldStyle(.roundedBorder)

            TextField(LocalizedStringKey("Message"), text: $discussionMessage, axis: .vertical)
                .lineLimit(2...4)
                .textFieldStyle(.roundedBorder)

            Button {
                onProcess("add_discussion", [
                    "title": discussionTitle,
                    "subject": discussionTitle,
                    "message": discussionMessage,
                    "content": discussionMessage,
                    "text": discussionMessage
                ])
                discussionTitle = ""
                discussionMessage = ""
            } label: {
                primaryActionLabel(String(localized: "Add Discussion"))
            }
            .disabled(
                isBusy ||
                discussionTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
                discussionMessage.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            )
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 10)
        .background(Color.white)
    }
    private var chatFixedComposer: some View {
        HStack(spacing: 10) {
            TextField(LocalizedStringKey("Message"), text: $textInput)
                .textFieldStyle(.roundedBorder)

            Button {
                onProcess("send", ["message": textInput])
                textInput = ""
            } label: {
                Text(String(localized: "Send"))
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 10)
                    .background(SPAColor.gold)
                    .cornerRadius(12)
            }
            .disabled(isBusy || textInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 10)
        .background(Color.white)
    }
    private var shouldShowManualCompletionButton: Bool {
        !isCompleted && !ScormActivityMatcher.isScorm(lesson)
    }
    private func forumDiscussionCard(_ discussion: NativeForumDiscussion) -> some View {
        let discussionId = discussion.discussion ?? discussion.postid ?? Int(discussion.id) ?? 0
        return NavigationLink {
            ForumDiscussionRepliesView(
                cmid: lesson.cmid,
                discussionId: discussionId,
                discussionTitle: discussion.subject ?? discussion.name
            )
        } label: {
            VStack(alignment: alignment, spacing: 10) {
                HStack(alignment: .top, spacing: 12) {
                    VStack(alignment: alignment, spacing: 8) {
                        Text(discussion.subject ?? discussion.name)
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(SPAColor.textPrimary)
                            .frame(maxWidth: .infinity, alignment: frameAlignment)

                        HTMLText(discussion.message ?? "")
                            .font(.system(size: 14))
                            .foregroundColor(SPAColor.textSecondary)
                            .frame(maxWidth: .infinity, alignment: frameAlignment)
                    }

                    Image(systemName: selectedLanguage == "ar" ? "chevron.left" : "chevron.right")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(SPAColor.textSecondary)
                        .padding(.top, 4)
                }
            }
            .nativeCard()
        }
        .buttonStyle(.plain)
    }
    private var titleCard: some View {
        VStack(alignment: alignment, spacing: 8) {
            HStack {
                Image(systemName: iconName)
                    .foregroundColor(SPAColor.gold)
                Text(localizedKindTitle)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(SPAColor.gold)
                Spacer(minLength: 0)
            }
            Text(lesson.activityTitle)
                .font(.system(size: 20, weight: .bold))
                .foregroundColor(SPAColor.textPrimary)
                .multilineTextAlignment(textAlignment)
                .frame(maxWidth: .infinity, alignment: frameAlignment)
            if let desc = lesson.description?.nilIfEmpty, !["page", "label", "book", "glossary"].contains(kind) {
                HTMLText(desc)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(SPAColor.textSecondary)
                    .multilineTextAlignment(textAlignment)
                    .frame(maxWidth: .infinity, alignment: frameAlignment)
            }
        }
        .nativeCard()
    }

    private var bookView: some View {
        let chapters = payload?.chapters ?? []
        let selected = chapters.first(where: { $0.id == selectedChapterId }) ?? chapters.first
        return VStack(alignment: alignment, spacing: 14) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(chapters) { chapter in
                        Button { selectedChapterId = chapter.id } label: {
                            Text(chapter.title ?? "Chapter \(chapter.pagenum ?? chapter.id)")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(selected?.id == chapter.id ? .white : SPAColor.gold)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 9)
                                .background((selected?.id == chapter.id ? SPAColor.gold : SPAColor.gold.opacity(0.12)))
                                .clipShape(Capsule())
                        }
                    }
                }
            }
            if let selected {
                Text(selected.title ?? "")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(SPAColor.textPrimary)
                    .frame(maxWidth: .infinity, alignment: frameAlignment)
                readingHtmlView(selected.html ?? "")
            } else {
                emptyState("No chapters available")
            }
        }
    }

    private var lessonView: some View {
        let wrappers = lessonPages()
        let selectedIndex = selectedLessonPageIndex ?? 0
        let selected = (wrappers.indices.contains(selectedIndex) ? wrappers[selectedIndex] : wrappers.first)
        return VStack(alignment: alignment, spacing: 12) {
            if wrappers.isEmpty { emptyState("No pages available") }
            else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(0..<wrappers.count, id: \.self) { index in
                            let wrapper = wrappers[index]
                            Button { selectedLessonPageIndex = index } label: {
                                Text(wrapper.page.title ?? "Page \(index + 1)")
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundColor((selected?.id == wrapper.id) ? .white : SPAColor.gold)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 9)
                                    .background(((selected?.id == wrapper.id) ? SPAColor.gold : SPAColor.gold.opacity(0.12)))
                                    .clipShape(Capsule())
                            }
                        }
                    }
                }
                if let page = selected?.page {
                    Text(page.title ?? "").font(.system(size: 18, weight: .bold)).foregroundColor(SPAColor.textPrimary).frame(maxWidth: .infinity, alignment: frameAlignment)
                    readingHtmlView(page.contents ?? "")
                    ForEach(topLevelMediaURLs, id: \.absoluteString) { url in
                        NativeMediaPreview(url: url, title: lesson.activityTitle)
                    }
                }
            }
        }
    }

    private var labelReadingView: some View {
        let html = payload?.html?.nilIfEmptyForNativeActivity
            ?? lesson.description?.nilIfEmptyForNativeActivity
        let mediaURL = preferredLabelMediaURL(from: html)
        let htmlAlreadyContainsPlayer = html.map { containsEmbeddedMedia(in: $0) } ?? false

        return VStack(alignment: alignment, spacing: 12) {
            if let html {
                htmlContentOnly(html)
            }

            // A label can receive the same video through content_url, video_url,
            // and launch_url. Render only the first preferred video.
            if !htmlAlreadyContainsPlayer, let mediaURL {
                NativeMediaPreview(url: mediaURL, title: lesson.activityTitle)
            }

            if html == nil && mediaURL == nil {
                emptyState("No content available")
            }
        }
    }

    private var nativeHtmlReadingView: some View {
        VStack(alignment: alignment, spacing: 12) {
            let html = payload?.html?.nilIfEmptyForNativeActivity
                ?? lesson.description?.nilIfEmptyForNativeActivity
            let javascript = payload?.javascript?.nilIfEmptyForNativeActivity

            if let html {
                if let javascript {
                    // Interactive Moodle pages can provide a small HTML mount point and
                    // the complete game/application in `native.javascript`. Rendering the
                    // HTML alone leaves an empty placeholder, so execute both together in
                    // a real WKWebView and let its content height drive the SwiftUI layout.
                    InteractiveNativeHTMLCard(
                        html: html,
                        javascript: javascript,
                        baseURL: nativePageBaseURL,
                        gameModalBridge: nativeGameModalBridge
                    )
                } else {
                    readingHtmlView(html)
                }
            } else {
                emptyState("No content available")
            }

            ForEach(topLevelMediaURLs, id: \.absoluteString) { url in
                NativeMediaPreview(url: url, title: lesson.activityTitle)
            }
        }
    }

    private var nativePageBaseURL: URL? {
        if let raw = extractString("webview_url")?.nilIfEmptyForNativeActivity,
           let url = URL(string: raw) {
            return url.deletingLastPathComponent()
        }
        return URL(string: "https://psa.intellectilearn.net")
    }

    private func lessonPages() -> [NativeLessonPageWrapper] {
        guard let raw = lesson.nativePayload?.data(using: .utf8) else { return [] }
        guard let obj = try? JSONSerialization.jsonObject(with: raw) as? [String: Any], let pagesAny = obj["pages"] else { return [] }
        guard let data = try? JSONSerialization.data(withJSONObject: pagesAny, options: []) else { return [] }
        return (try? JSONDecoder().decode([NativeLessonPageWrapper].self, from: data)) ?? []
    }
    @ViewBuilder
    private var footerButtons: some View {

        VStack(spacing: 16) {

            // Progress
            HStack(spacing: 12) {

                Text(String(localized: "MODULE PROGRESS"))
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(SPAColor.textSecondary)

                ProgressView(
                    value: Double(lesson.moduleProgressPercent),
                    total: 100
                )
                .tint(SPAColor.gold)

                Text("\(lesson.moduleProgressPercent)%")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(SPAColor.navyMid)
            }

            // Mark Complete
            if shouldShowManualCompletionButton {
                Button(action: onMarkComplete) {
                    HStack {
                        if isBusy {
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
                .disabled(isBusy)
            }

            // Previous / Next

            HStack(spacing: 12) {

                Button(action: onPrevious) {

                    HStack {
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
                            .stroke(Color.black.opacity(0.08))
                    )
                }
                .disabled(!(lesson.hasPrevious == true))

                Button(action: onNext) {

                    HStack {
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
                            .stroke(SPAColor.gold, lineWidth: 1.3)
                    )
                }
                .disabled(!(lesson.hasNext == true))
            }
        }
    }
    private var glossaryView: some View {
        VStack(alignment: alignment, spacing: 12) {
            let entries = payload?.entries ?? []
            if entries.isEmpty { emptyState("No glossary entries available") }
            ForEach(entries) { entry in
                VStack(alignment: alignment, spacing: 8) {
                    Text(entry.concept ?? "Term")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(SPAColor.textPrimary)
                        .frame(maxWidth: .infinity, alignment: frameAlignment)
                    HTMLText(entry.definition ?? "")
                        .font(.system(size: 14))
                        .foregroundColor(SPAColor.textSecondary)
                        .frame(maxWidth: .infinity, alignment: frameAlignment)
                    if let user = entry.userfullname?.nilIfEmpty {
                        Text(user).font(.system(size: 12, weight: .medium)).foregroundColor(SPAColor.gold)
                    }
                }.nativeCard()
            }
//            actionComposer(action: "add_entry", titlePlaceholder: "Concept", bodyPlaceholder: "Definition")
        }
    }

    private var resourceView: some View {
        let nativeFiles = payload?.files ?? []
        let files: [NativeFolderFile] = !nativeFiles.isEmpty ? nativeFiles : lesson.mediaFiles.map {
            NativeFolderFile(filename: $0.filename, name: $0.filename, url: $0.url, mimetype: $0.mimetype, filesize: $0.filesize)
        }
        return VStack(alignment: alignment, spacing: 12) {
            if files.isEmpty { emptyState("No files available") }
            ForEach(files) { file in
                if let urlString = file.url, let url = URL(string: urlString) {
                    NavigationLink {
                        ResourceFilePreviewScreen(url: url, title: file.filename ?? file.name ?? lesson.activityTitle, mimetype: file.mimetype)
                    } label: {
                        resourceFileRow(file)
                    }
                    .buttonStyle(.plain)
                } else {
                    resourceFileRow(file)
                }
            }
        }
    }

    private func resourceFileRow(_ file: NativeFolderFile) -> some View {
        HStack(spacing: 12) {
            Image(systemName: resourceIcon(for: file))
                .font(.system(size: 22, weight: .semibold))
                .foregroundColor(SPAColor.gold)
                .frame(width: 48, height: 48)
                .background(SPAColor.gold.opacity(0.10))
                .clipShape(RoundedRectangle(cornerRadius: 14))

            VStack(alignment: alignment, spacing: 4) {
                Text(file.filename ?? file.name ?? "File")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(SPAColor.textPrimary)
                    .lineLimit(2)
                    .frame(maxWidth: .infinity, alignment: frameAlignment)

                if let filesize = file.filesize, filesize > 0 {
                    Text(ByteCountFormatter.string(fromByteCount: Int64(filesize), countStyle: .file))
                        .font(.system(size: 12))
                        .foregroundColor(SPAColor.textSecondary)
                        .frame(maxWidth: .infinity, alignment: frameAlignment)
                } else if let mime = file.mimetype {
                    Text(mime)
                        .font(.system(size: 12))
                        .foregroundColor(SPAColor.textSecondary)
                        .frame(maxWidth: .infinity, alignment: frameAlignment)
                }
            }

            Image(systemName: selectedLanguage == "ar" ? "chevron.left" : "chevron.right")
                .foregroundColor(SPAColor.textSecondary)
        }
        .nativeCard()
    }

    private func resourceIcon(for file: NativeFolderFile) -> String {
        let mime = (file.mimetype ?? "").lowercased()
        let name = (file.filename ?? file.name ?? "").lowercased()
        if mime.hasPrefix("video/") || name.hasSuffix(".mp4") || name.hasSuffix(".mov") { return "play.circle.fill" }
        if mime.hasPrefix("audio/") { return "waveform.circle.fill" }
        if mime.hasPrefix("image/") { return "photo.fill" }
        if mime.contains("pdf") || name.hasSuffix(".pdf") { return "doc.richtext.fill" }
        return "doc.fill"
    }

    private var folderView: some View {
        let files = payload?.files ?? []
        return VStack(alignment: alignment, spacing: 12) {
            if files.isEmpty { emptyState("No files available") }
            ForEach(files) { file in
                HStack(spacing: 12) {
                    Image(systemName: "doc.fill").foregroundColor(SPAColor.gold)
                    VStack(alignment: alignment, spacing: 4) {
                        Text(file.filename ?? file.name ?? "File")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(SPAColor.textPrimary)
                        if let mime = file.mimetype { Text(mime).font(.system(size: 12)).foregroundColor(SPAColor.textSecondary) }
                    }
                    Spacer()
                }.nativeCard()
            }
        }
    }

    private var urlView: some View {
        let mediaURL = preferredURLActivityMediaURL
        let openURL = preferredURLActivityOpenURL

        return VStack(alignment: alignment, spacing: 12) {
            if let desc = lesson.description?.nilIfEmptyForNativeActivity {
                // Render the description only. Do not scan it again for lesson URLs,
                // otherwise the same YouTube video can be added twice.
                htmlContentOnly(desc)
            }

            if let mediaURL {
                NativeMediaPreview(url: mediaURL, title: lesson.activityTitle)
            } else if let openURL {
                Link(destination: openURL) {
                    secondaryActionLabel(String(localized: "Open link"))
                }
                .nativeCard()
            } else {
                emptyState("No link available")
            }
        }
    }

    private var attendanceView: some View {
        VStack(alignment: alignment, spacing: 12) {
            let sessions = payload?.sessions ?? []
            let statuses = payload?.statuses ?? []
            if sessions.isEmpty { emptyState("No attendance sessions available") }
            ForEach(sessions) { session in
                VStack(alignment: alignment, spacing: 8) {
                    Text(session.description?.nilIfEmpty ?? "Attendance session")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(SPAColor.textPrimary)
                        .frame(maxWidth: .infinity, alignment: frameAlignment)
                    Text(session.userStatusSet == true ? "Already marked" : "Not marked yet")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(session.userStatusSet == true ? .green : SPAColor.warning)
                        .frame(maxWidth: .infinity, alignment: frameAlignment)
                    if session.userStatusSet != true, !statuses.isEmpty {
                        ForEach(statuses) { status in
                            Button { onProcess("take", ["sessionid": session.id, "statusid": status.id]) } label: {
                                Text(status.description ?? status.acronym ?? "Present")
                                    .font(.system(size: 15, weight: .bold))
                                    .foregroundColor(.white)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(SPAColor.gold)
                                    .clipShape(Capsule())
                            }.disabled(isBusy)
                        }
                    }
                }.nativeCard()
            }
        }
    }

    private var chatView: some View {
        VStack(alignment: alignment, spacing: 12) {
            let messages = payload?.messages ?? []

            if messages.isEmpty {
                emptyState("No messages available")
            }

            ForEach(messages) { message in
                VStack(alignment: alignment, spacing: 6) {
                    Text(message.message ?? "")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(SPAColor.textPrimary)
                        .frame(maxWidth: .infinity, alignment: frameAlignment)

                    if let timestamp = message.timestamp {
                        Text(timestamp)
                            .font(.system(size: 11))
                            .foregroundColor(SPAColor.textSecondary)
                            .frame(maxWidth: .infinity, alignment: frameAlignment)
                    }
                }
                .nativeCard()
            }
        }
    }

    private var forumView: some View {
        VStack(alignment: alignment, spacing: 12) {
            let discussions = payload?.discussions ?? []

            if discussions.isEmpty {
                emptyState("No discussions available")
            }

            ForEach(discussions) { discussion in
                forumDiscussionCard(discussion)
            }
        }
    }
    

    private var workshopView: some View {
        VStack(alignment: alignment, spacing: 12) {
            if let desc = lesson.description?.nilIfEmptyForNativeActivity {
                readingHtmlView(desc)
            }

            let phases = (payload?.userPlan?.userplan?.phases ?? [:])
                .values
                .sorted { ($0.code ?? 0) < ($1.code ?? 0) }

            if phases.isEmpty {
                emptyState("No workshop plan available")
            }

            ForEach(phases) { phase in
                VStack(alignment: alignment, spacing: 10) {
                    HTMLText(phase.title)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(SPAColor.textPrimary)
                        .frame(maxWidth: .infinity, alignment: frameAlignment)

                    if phase.active == true {
                        Text(String(localized: "Active"))
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(SPAColor.gold)
                            .frame(maxWidth: .infinity, alignment: frameAlignment)
                    }

                    ForEach((phase.tasks ?? [:]).values.map { $0 }) { task in
                        VStack(alignment: alignment, spacing: 8) {
                            HTMLText(task.title)
                                .font(.system(size: 13))
                                .foregroundColor(SPAColor.textSecondary)
                                .frame(maxWidth: .infinity, alignment: frameAlignment)

                            if let details = task.details?.nilIfEmptyForNativeActivity {
                                readingHtmlView(details)
                            }

                            if let link = task.link?.nilIfEmptyForNativeActivity {
                                HTMLText("""
                                <p><a href="\(link)">\(task.title.strippingHTML)</a></p>
                                """)
                                .frame(maxWidth: .infinity, alignment: frameAlignment)
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: frameAlignment)
                .nativeCard()
            }

            workshopActionsView
        }
    }
    @ViewBuilder
    private var workshopActionsView: some View {
        let actions = payload?.actions ?? []
        if actions.contains("add_submission") {
            actionComposer(action: "add_submission", titlePlaceholder: "Submission title", bodyPlaceholder: "Submission content")
        }
        if actions.contains("update_submission") {
            actionComposer(action: "update_submission", titlePlaceholder: "Submission ID", bodyPlaceholder: "Updated content")
        }
    }

    private var realtimeQuizView: some View {
        VStack(alignment: alignment, spacing: 12) {
            if let note = payload?.note?.nilIfEmptyForNativeActivity {
                Text(note)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(SPAColor.textSecondary)
                    .frame(maxWidth: .infinity, alignment: frameAlignment)
                    .nativeCard()
            }

            let questions = payload?.questions ?? []
            if !questions.isEmpty {
                ForEach(questions) { question in
                    VStack(alignment: alignment, spacing: 8) {
                        Text("\(String(localized: "Question")) \(question.questionnum ?? question.id)")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(SPAColor.gold)
                            .frame(maxWidth: .infinity, alignment: frameAlignment)
                        HTMLText(question.questiontext ?? "")
                            .font(.system(size: 14))
                            .foregroundColor(SPAColor.textPrimary)
                            .frame(maxWidth: .infinity, alignment: frameAlignment)
                        if let seconds = question.questiontime?.nilIfEmptyForNativeActivity {
                            Text("\(seconds)s")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(SPAColor.textSecondary)
                                .frame(maxWidth: .infinity, alignment: frameAlignment)
                        }
                    }.nativeCard()
                }
            }

            if questions.isEmpty {
                emptyState("No quiz content available")
            }
        }
    }

    private var wikiView: some View {
        VStack(alignment: alignment, spacing: 12) {
            let pages = payload?.pages ?? []
            if pages.isEmpty { emptyState("No wiki pages available") }
            ForEach(pages) { page in
                VStack(alignment: alignment, spacing: 8) {
                    Text(page.title ?? "Wiki page").font(.system(size: 16, weight: .bold)).foregroundColor(SPAColor.textPrimary)
                    HTMLText(page.content ?? "").font(.system(size: 14)).foregroundColor(SPAColor.textSecondary)
                }.nativeCard()
            }
//            actionComposer(action: "edit_page", titlePlaceholder: "Page title", bodyPlaceholder: "Page content")
        }
    }

    private var ltiView: some View {
        let endpoint = payload?.launchEndpoint?.nilIfEmptyForNativeActivity
        let tool = payload?.toolUrl?.nilIfEmptyForNativeActivity

        let urls = [endpoint, tool, lesson.videoUrl, lesson.contentUrl, lesson.launchUrl]
            .compactMap { $0?.nilIfEmptyForNativeActivity }
            .compactMap { URL(string: $0) }

        return VStack(alignment: alignment, spacing: 12) {
            // Display direct video files (mp4, hls, etc.) and YouTube videos
            ForEach(urls.filter { $0.isVideoLike || $0.isYouTubeLike }, id: \.absoluteString) { url in
                NativeMediaPreview(url: url, title: lesson.activityTitle)
            }

            if let openUrl = urls.first {
                Link(destination: openUrl) {
                    secondaryActionLabel(String(localized: "Open external tool"))
                }
                .nativeCard()
            } else {
                emptyState("External tool is not available")
            }
        }
    }
    private var fallbackNativeView: some View {
        VStack(alignment: alignment, spacing: 12) {
            if let html = payload?.html?.nilIfEmpty { htmlCard(html) }
            else if let desc = lesson.description?.nilIfEmpty { htmlCard(desc) }
            else { emptyState("No native content available") }
        }
    }

    private var completionButton: some View {
        Button(action: onMarkComplete) {
            Text(isBusy ? String(localized: "Saving...") : String(localized: "Mark as completed"))
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 15)
                .background(SPAColor.gold)
                .clipShape(Capsule())
        }
        .disabled(isBusy)
    }

    private func htmlCard(_ html: String) -> some View { HTMLText(html).nativeCard() }

    private func htmlContentOnly(_ html: String) -> some View {
        Group {
            if html.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false {
                NativeHTMLContentView(html: html)
                    .frame(minHeight: 260)
                    .nativeCard()
            }
        }
    }

    private func containsEmbeddedMedia(in html: String) -> Bool {
        let value = html.lowercased()

        if value.contains("<video") || value.contains("<source") {
            return true
        }

        if value.contains("<iframe") {
            return value.contains("youtube.com")
                || value.contains("youtu.be")
                || value.contains(".mp4")
                || value.contains(".m3u8")
                || value.contains(".mov")
                || value.contains(".m4v")
        }

        return false
    }

    private func firstMediaURL(from rawValues: [String?]) -> URL? {
        for rawValue in rawValues {
            guard let value = rawValue?.nilIfEmptyForNativeActivity,
                  let url = URL(string: value),
                  url.scheme?.hasPrefix("http") == true,
                  url.isDirectVideo || url.isYouTubeLike else {
                continue
            }
            return url
        }
        return nil
    }

    private func firstMediaURL(in text: String?) -> URL? {
        guard let text,
              let detector = try? NSDataDetector(
                types: NSTextCheckingResult.CheckingType.link.rawValue
              ) else {
            return nil
        }

        let nsText = text as NSString
        var result: URL?

        detector.enumerateMatches(
            in: text,
            range: NSRange(location: 0, length: nsText.length)
        ) { match, _, stop in
            guard let url = match?.url,
                  url.isDirectVideo || url.isYouTubeLike else {
                return
            }

            result = url
            stop.pointee = true
        }

        return result
    }

    private func preferredLabelMediaURL(from html: String?) -> URL? {
        // Priority: explicit video, content, then launch fallback.
        firstMediaURL(from: [
            lesson.videoUrl,
            lesson.contentUrl,
            lesson.launchUrl,
            extractString("video_url"),
            extractString("content_url"),
            extractString("launch_url"),
            extractString("webview_url")
        ]) ?? firstMediaURL(in: html)
    }

    private var preferredURLActivityMediaURL: URL? {
        firstMediaURL(from: [
            lesson.videoUrl,
            lesson.contentUrl,
            lesson.launchUrl,
            payload?.externalUrl,
            extractString("video_url"),
            extractString("content_url"),
            extractString("launch_url"),
            extractString("webview_url")
        ])
    }

    private var preferredURLActivityOpenURL: URL? {
        [
            lesson.launchUrl,
            lesson.contentUrl,
            lesson.videoUrl,
            payload?.externalUrl,
            extractString("launch_url"),
            extractString("content_url"),
            extractString("video_url"),
            extractString("webview_url")
        ]
        .compactMap { $0?.nilIfEmptyForNativeActivity }
        .compactMap(URL.init(string:))
        .first
    }

    private func readingHtmlView(_ html: String) -> some View {
        VStack(alignment: alignment, spacing: 12) {
            htmlContentOnly(html)

            let urls = mediaUrls(from: html)
            ForEach(urls, id: \.absoluteString) { url in
                NativeMediaPreview(url: url, title: lesson.activityTitle)
            }
        }
    }
    private struct InteractiveNativeHTMLCard: View {
        let html: String
        let javascript: String
        let baseURL: URL?
        @ObservedObject var gameModalBridge: NativeGameModalBridge

        @State private var contentHeight: CGFloat = 760

        var body: some View {
            NativeInteractiveHTMLView(
                html: html,
                javascript: javascript,
                baseURL: baseURL,
                contentHeight: $contentHeight,
                gameModalBridge: gameModalBridge
            )
            .frame(height: min(max(contentHeight, 620), 5_000))
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 18))
            .overlay(
                RoundedRectangle(cornerRadius: 18)
                    .stroke(Color.black.opacity(0.08), lineWidth: 1)
            )
        }
    }

    private struct NativeInteractiveHTMLView: UIViewRepresentable {
        let html: String
        let javascript: String
        let baseURL: URL?
        @Binding var contentHeight: CGFloat
        @ObservedObject var gameModalBridge: NativeGameModalBridge

        func makeCoordinator() -> Coordinator {
            Coordinator(parent: self)
        }

        func makeUIView(context: Context) -> WKWebView {
            let contentController = WKUserContentController()
            contentController.add(context.coordinator, name: "nativeContentHeight")
            contentController.add(context.coordinator, name: "nativeGameModal")
            contentController.addUserScript(
                WKUserScript(
                    source: Self.heightReporterScript,
                    injectionTime: .atDocumentEnd,
                    forMainFrameOnly: true
                )
            )
            contentController.addUserScript(
                WKUserScript(
                    source: NativeInteractiveGameBridge.enhancementScript,
                    injectionTime: .atDocumentEnd,
                    forMainFrameOnly: true
                )
            )

            let config = WKWebViewConfiguration()
            config.userContentController = contentController
            config.preferences.javaScriptEnabled = true
            config.defaultWebpagePreferences.allowsContentJavaScript = true
            config.allowsInlineMediaPlayback = true
            config.mediaTypesRequiringUserActionForPlayback = []

            let webView = WKWebView(frame: .zero, configuration: config)
            webView.navigationDelegate = context.coordinator
            webView.uiDelegate = context.coordinator
            webView.scrollView.isScrollEnabled = false
            webView.scrollView.bounces = false
            webView.scrollView.contentInsetAdjustmentBehavior = .never
            webView.backgroundColor = .clear
            webView.isOpaque = false
            return webView
        }

        func updateUIView(_ webView: WKWebView, context: Context) {
            context.coordinator.parent = self
            let signature = "\(html.hashValue):\(javascript.hashValue):\(baseURL?.absoluteString ?? "")"
            guard signature != context.coordinator.loadedSignature else { return }
            context.coordinator.loadedSignature = signature
            context.coordinator.pendingJavaScript = javascript
            webView.loadHTMLString(Self.document(html: html), baseURL: baseURL)
        }

        static func dismantleUIView(_ webView: WKWebView, coordinator: Coordinator) {
            webView.stopLoading()
            webView.configuration.userContentController.removeScriptMessageHandler(forName: "nativeContentHeight")
            webView.configuration.userContentController.removeScriptMessageHandler(forName: "nativeGameModal")
            webView.navigationDelegate = nil
            webView.uiDelegate = nil
        }

        final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler {
            var parent: NativeInteractiveHTMLView
            var pendingJavaScript: String = ""
            var loadedSignature: String = ""
            private weak var webView: WKWebView?

            init(parent: NativeInteractiveHTMLView) {
                self.parent = parent
            }

            func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
                self.webView = webView
                parent.gameModalBridge.attach(webView: webView)

                let script = pendingJavaScript
                guard !script.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                    runGameEnhancements(on: webView)
                    return
                }

                // Evaluate the API-provided JavaScript after the HTML mount point exists.
                // This supports canvas games, buttons, modals and other interactive pages.
                webView.evaluateJavaScript(script) { _, error in
                    #if DEBUG
                    if let error {
                        print("🔴 [Native page] JavaScript failed: \(error.localizedDescription)")
                    } else {
                        print("🟢 [Native page] Interactive JavaScript rendered")
                    }
                    #endif
                    self.runGameEnhancements(on: webView)
                }
            }

            private func runGameEnhancements(on webView: WKWebView) {
                webView.evaluateJavaScript("window.__nativeEnhanceGameLayout && window.__nativeEnhanceGameLayout();")
                webView.evaluateJavaScript("window.__nativeHookGameModals && window.__nativeHookGameModals();")
                webView.evaluateJavaScript(
                    "setTimeout(function(){window.__nativeReportHeight && window.__nativeReportHeight();},120);"
                )
            }

            func userContentController(
                _ userContentController: WKUserContentController,
                didReceive message: WKScriptMessage
            ) {
                if message.name == "nativeContentHeight" {
                    handleContentHeight(message)
                    return
                }

                guard message.name == "nativeGameModal",
                      let body = message.body as? [String: Any],
                      let question = body["question"] as? String,
                      !question.isEmpty else { return }

                let title = (body["title"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                let subtitle = (body["subtitle"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
                let modalId = (body["modalId"] as? String) ?? UUID().uuidString
                let buttons = Self.parseModalButtons(from: body["buttons"])

                let modal = NativeGameModalState(
                    modalId: modalId,
                    title: title,
                    question: question,
                    subtitle: subtitle,
                    buttons: buttons
                )

                DispatchQueue.main.async {
                    self.parent.gameModalBridge.present(modal)
                }
            }

            private func handleContentHeight(_ message: WKScriptMessage) {
                let value: CGFloat?
                if let number = message.body as? NSNumber {
                    value = CGFloat(truncating: number)
                } else if let text = message.body as? String, let number = Double(text) {
                    value = CGFloat(number)
                } else {
                    value = nil
                }

                guard let height = value, height.isFinite, height > 0 else { return }
                let normalized = min(max(height + 8, 620), 5_000)
                DispatchQueue.main.async {
                    if abs(self.parent.contentHeight - normalized) > 2 {
                        self.parent.contentHeight = normalized
                    }
                }
            }

            private static func parseModalButtons(from value: Any?) -> [NativeGameModalButton] {
                guard let rawButtons = value as? [[String: Any]] else {
                    return [
                        NativeGameModalButton(id: "true", label: "صح"),
                        NativeGameModalButton(id: "false", label: "خطأ")
                    ]
                }

                return rawButtons.compactMap { item in
                    guard let label = (item["label"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines),
                          !label.isEmpty else { return nil }
                    let id = (item["id"] as? String) ?? label
                    return NativeGameModalButton(id: id, label: label)
                }
            }

            func webView(
                _ webView: WKWebView,
                createWebViewWith configuration: WKWebViewConfiguration,
                for navigationAction: WKNavigationAction,
                windowFeatures: WKWindowFeatures
            ) -> WKWebView? {
                // Keep target=_blank links inside the activity instead of opening
                // an empty second WKWebView that SwiftUI does not retain.
                if navigationAction.targetFrame == nil,
                   let url = navigationAction.request.url,
                   url.absoluteString != "about:blank" {
                    webView.load(URLRequest(url: url))
                }
                return nil
            }
        }

        private static func document(html: String) -> String {
            """
            <!doctype html>
            <html lang="ar" dir="rtl">
            <head>
              <meta charset="utf-8">
              <meta name="viewport" content="width=device-width,initial-scale=1,maximum-scale=1,user-scalable=no,viewport-fit=cover">
              <style>
                :root { color-scheme: light; }
                * { box-sizing: border-box; }
                html, body {
                  width: 100%; margin: 0; padding: 0; overflow-x: hidden;
                  background: #ffffff; color: #111827;
                  font-family: Tahoma, Arial, -apple-system, BlinkMacSystemFont, sans-serif;
                  direction: rtl; text-align: right;
                  -webkit-text-size-adjust: 100%;
                }
                body { min-height: 100%; padding: 0 0 14px; }
                img, video, iframe, canvas { max-width: 100% !important; }
                canvas { height: auto !important; touch-action: manipulation; }
                button, select, input, textarea {
                  font-family: Tahoma, Arial, -apple-system, sans-serif !important;
                  font-size: 16px;
                }

                /* Moodle native games: compact mobile control deck above the board. */
                .native-game-hide-on-mobile {
                  display: none !important;
                }

                .native-game-stats-row {
                  display: flex !important;
                  flex-wrap: wrap !important;
                  justify-content: center !important;
                  align-items: center !important;
                  gap: 10px !important;
                  margin-bottom: 10px !important;
                  padding: 0 4px !important;
                }

                .native-game-stats-row .ms-badges,
                #psa-sl-canvas-game-01 > .native-game-stats-row {
                  display: grid !important;
                  grid-template-columns: repeat(3, minmax(0, 1fr)) !important;
                  gap: 8px !important;
                  width: 100% !important;
                }

                .native-game-stats-row .ms-badge,
                #psa-sl-canvas-game-01 > .native-game-stats-row > div {
                  border: 1px solid #e5e7eb !important;
                  border-radius: 12px !important;
                  background: #f8fafc !important;
                  padding: 8px 6px !important;
                  text-align: center !important;
                  min-height: 54px !important;
                }

                .native-game-control-deck {
                  display: grid !important;
                  grid-template-columns: repeat(6, minmax(0, 1fr)) !important;
                  gap: 8px !important;
                  background: linear-gradient(135deg, #b58900 0%, #d4a20a 100%) !important;
                  border-radius: 16px !important;
                  padding: 12px !important;
                  margin-bottom: 12px !important;
                  width: 100% !important;
                  box-sizing: border-box !important;
                }

                .native-game-control-deck > button,
                .native-game-control-deck .native-game-actions-strip > button,
                .native-game-control-deck .ms-button-row > button {
                  min-height: 48px !important;
                  padding: 10px 8px !important;
                  font-size: 13px !important;
                  font-weight: 800 !important;
                  border-radius: 12px !important;
                  border: 0 !important;
                  background: #fff !important;
                  color: #111827 !important;
                  box-shadow: 0 2px 6px rgba(0,0,0,.12) !important;
                  margin: 0 !important;
                  width: 100% !important;
                  font-family: Tahoma, Arial, sans-serif !important;
                  line-height: 1.25 !important;
                }

                .native-game-control-deck > label {
                  grid-column: 1 / -1 !important;
                  display: flex !important;
                  flex-wrap: wrap !important;
                  justify-content: center !important;
                  align-items: center !important;
                  gap: 8px !important;
                  background: rgba(255,255,255,.22) !important;
                  border: 1px solid rgba(255,255,255,.45) !important;
                  border-radius: 12px !important;
                  padding: 8px !important;
                  color: #fff !important;
                  font-weight: 800 !important;
                  margin: 0 !important;
                }

                .native-game-control-deck > label select {
                  min-height: 44px !important;
                  border: 0 !important;
                  border-radius: 10px !important;
                  background: #fff !important;
                  color: #111827 !important;
                  font-weight: 800 !important;
                  padding: 8px 10px !important;
                  flex: 1 1 180px !important;
                }

                .native-game-actions-strip {
                  display: contents !important;
                }

                .native-game-actions-strip > button:nth-child(1):nth-last-child(3),
                .native-game-control-deck > button:nth-child(1):nth-last-child(5) {
                  grid-column: span 3 !important;
                }

                .native-game-actions-strip > button:nth-child(2):nth-last-child(2),
                .native-game-control-deck > button:nth-child(2):nth-last-child(4) {
                  grid-column: span 3 !important;
                }

                .native-game-actions-strip > button:nth-child(1):nth-last-child(2) {
                  grid-column: span 3 !important;
                }

                .native-game-actions-strip > button:nth-child(2):nth-last-child(1) {
                  grid-column: span 3 !important;
                }

                .native-game-actions-strip > button:nth-child(1):nth-last-child(3),
                .native-game-actions-strip > button:nth-child(2):nth-last-child(2),
                .native-game-actions-strip > button:nth-child(3):nth-last-child(1) {
                  grid-column: span 2 !important;
                }

                .native-game-dpad,
                .native-game-control-deck .ms-control-pad {
                  grid-column: 1 / -1 !important;
                  display: grid !important;
                  grid-template-columns: repeat(4, minmax(0, 1fr)) !important;
                  gap: 8px !important;
                  width: 100% !important;
                  margin: 0 !important;
                }

                .native-game-dpad .ms-arrow,
                .native-game-control-deck .ms-arrow {
                  min-height: 52px !important;
                  font-size: 22px !important;
                  border-radius: 12px !important;
                  border: 0 !important;
                  background: #fff !important;
                  color: #111827 !important;
                  box-shadow: 0 2px 6px rgba(0,0,0,.12) !important;
                }

                .native-game-control-deck .ms-button-row {
                  grid-column: 1 / -1 !important;
                  display: grid !important;
                  grid-template-columns: repeat(2, minmax(0, 1fr)) !important;
                  gap: 8px !important;
                  width: 100% !important;
                }

                [id^="psa-"][id*="game"] {
                  width: 100% !important;
                  max-width: none !important;
                  margin: 0 auto !important;
                  padding: 10px !important;
                  border: 0 !important;
                  border-radius: 18px !important;
                  box-shadow: none !important;
                  overflow: hidden !important;
                }
                [id^="psa-"][id*="game"] > * {
                  max-width: 100% !important;
                  min-width: 0 !important;
                }
                #psa-sl-canvas-game-01 > div:first-child {
                  margin-bottom: 10px !important;
                  border-radius: 14px !important;
                }
                #psa-sl-canvas-game-01 > .native-game-stats-row {
                  grid-template-columns: repeat(2, minmax(0, 1fr)) !important;
                }
                #psa-sl-canvas-game-01 > .native-game-stats-row > div:last-child {
                  display: none !important;
                }
                #psa-sl-canvas-game-01 .native-game-control-deck > button:nth-child(1),
                #psa-sl-canvas-game-01 .native-game-control-deck > button:nth-child(2) {
                  grid-column: span 3 !important;
                }
                #psa-sl-canvas-game-01 .native-game-control-deck > button:nth-child(3),
                #psa-sl-canvas-game-01 .native-game-control-deck > button:nth-child(4),
                #psa-sl-canvas-game-01 .native-game-control-deck > button:nth-child(5) {
                  grid-column: span 2 !important;
                }
                #psa-sl-canvas-game-01 canvas {
                  width: 100% !important;
                  max-width: 760px !important;
                  display: block !important;
                }

                #moodleSnakeStrategyGame,
                [data-ms-game] {
                  width: 100% !important;
                  max-width: none !important;
                  margin: 0 auto !important;
                }
                #moodleSnakeStrategyGame .ms-shell {
                  padding: 0 !important;
                  border: 0 !important;
                  box-shadow: none !important;
                  background: transparent !important;
                }
                #moodleSnakeStrategyGame .native-game-compact-header .ms-actions {
                  display: none !important;
                }
                #moodleSnakeStrategyGame .native-game-compact-header .ms-subtitle,
                #moodleSnakeStrategyGame .native-game-compact-header .ms-kicker {
                  display: none !important;
                }
                #moodleSnakeStrategyGame .ms-body {
                  display: flex !important;
                  flex-direction: column !important;
                  gap: 12px !important;
                }
                #moodleSnakeStrategyGame .ms-game-card {
                  display: flex !important;
                  flex-direction: column !important;
                  gap: 10px !important;
                }
                #moodleSnakeStrategyGame .ms-scorebar {
                  display: flex !important;
                  flex-direction: column !important;
                  gap: 8px !important;
                }
                #moodleSnakeStrategyGame .ms-scorebar .ms-actions:empty {
                  display: none !important;
                }
                #moodleSnakeStrategyGame .ms-canvas-area,
                #moodleSnakeStrategyGame .ms-canvas-frame {
                  width: 100% !important;
                }
                #moodleSnakeStrategyGame canvas {
                  width: 100% !important;
                  max-width: 720px !important;
                  display: block !important;
                }
                #moodleSnakeStrategyGame .ms-quiz-modal,
                [data-native-modal-hidden="1"] {
                  visibility: hidden !important;
                  pointer-events: none !important;
                }

                @media (max-width: 700px) {
                  [id^="psa-"][id*="game"] { padding: 6px !important; }
                  .native-game-control-deck > button,
                  .native-game-control-deck .ms-arrow {
                    min-height: 46px !important;
                    font-size: 12px !important;
                  }
                }
              </style>
            </head>
            <body>
              <main id="native-page-host">\(html)</main>
            </body>
            </html>
            """
        }

        private static let heightReporterScript = #"""
        (function () {
          function reportHeight() {
            try {
              var doc = document.documentElement;
              var body = document.body;
              var height = Math.max(
                doc ? doc.scrollHeight : 0,
                doc ? doc.offsetHeight : 0,
                body ? body.scrollHeight : 0,
                body ? body.offsetHeight : 0
              );
              if (window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers.nativeContentHeight) {
                window.webkit.messageHandlers.nativeContentHeight.postMessage(height);
              }
            } catch (_) {}
          }
          window.__nativeReportHeight = reportHeight;
          window.addEventListener('load', function(){ setTimeout(reportHeight, 40); });
          window.addEventListener('resize', function(){ setTimeout(reportHeight, 40); });
          document.addEventListener('DOMContentLoaded', function(){ setTimeout(reportHeight, 40); });
          if (window.ResizeObserver) {
            new ResizeObserver(function(){ setTimeout(reportHeight, 20); }).observe(document.documentElement);
          }
          setTimeout(reportHeight, 80);
        })();
        """#
    }

    struct NativeHTMLContentView: UIViewRepresentable {
        let html: String

        func makeUIView(context: Context) -> WKWebView {
            let config = WKWebViewConfiguration()
            config.allowsInlineMediaPlayback = true
            config.mediaTypesRequiringUserActionForPlayback = []
            let webView = WKWebView(frame: .zero, configuration: config)
            webView.scrollView.isScrollEnabled = true
            webView.scrollView.bounces = false
            webView.backgroundColor = .clear
            webView.isOpaque = false
            return webView
        }

        func updateUIView(_ webView: WKWebView, context: Context) {
            let wrapped = """
            <!doctype html>
            <html>
            <head>
              <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0">
              <style>
                html,body{margin:0;padding:0;background:transparent;font-family:-apple-system,BlinkMacSystemFont,'Segoe UI',Tahoma,sans-serif;font-size:16px;line-height:1.55;color:#1f2937;direction:auto;}
                img,video,iframe{max-width:100%;border:0;border-radius:14px;}
                video,iframe{width:100%;min-height:220px;background:#000;}
                table{width:100%;border-collapse:collapse;display:block;overflow-x:auto;}
                td,th{border:1px solid #ddd;padding:8px;}
              </style>
            </head>
            <body>
              \(html)
            </body>
            </html>
            """
            webView.loadHTMLString(wrapped, baseURL: URL(string: "https://psa.intellectilearn.net"))
        }
    }

    private var topLevelMediaURLs: [URL] {
        var found: [URL] = []

        func add(_ raw: String?) {
            guard let raw = raw?.nilIfEmptyForNativeActivity,
                  let url = URL(string: raw),
                  url.scheme?.hasPrefix("http") == true else { return }

            // Collect direct video files (mp4, hls, etc.) and YouTube videos
            if (url.isVideoLike || url.isYouTubeLike),
               found.contains(where: { $0.absoluteString == url.absoluteString }) == false {
                found.append(url)
            }
        }

        add(lesson.contentUrl)
        add(lesson.videoUrl)
        add(lesson.launchUrl)
        add(extractString("content_url"))
        add(extractString("video_url"))
        add(extractString("launch_url"))
        add(extractString("webview_url"))

        return found
    }

    private func mediaUrls(from text: String) -> [URL] {
        var found: [URL] = []
        func add(_ raw: String?) {
            guard let raw, let url = URL(string: raw), url.scheme?.hasPrefix("http") == true else { return }
            // Collect direct video files (mp4, hls, etc.) and YouTube videos
            if (url.isVideoLike || url.isYouTubeLike), found.contains(where: { $0.absoluteString == url.absoluteString }) == false { found.append(url) }
        }
        add(lesson.contentUrl)
        add(lesson.videoUrl)
        add(lesson.launchUrl)
        if let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue) {
            let ns = text as NSString
            detector.enumerateMatches(in: text, range: NSRange(location: 0, length: ns.length)) { match, _, _ in
                // Add direct video files and YouTube videos from detected links
                if let url = match?.url, (url.isVideoLike || url.isYouTubeLike), found.contains(where: { $0.absoluteString == url.absoluteString }) == false { found.append(url) }
            }
        }
        return found
    }

    private func emptyState(_ text: String) -> some View {
        VStack(spacing: 10) {
            Image(systemName: "tray").font(.system(size: 28, weight: .bold)).foregroundColor(SPAColor.gold)
            Text(LocalizedStringKey(text)).font(.system(size: 14, weight: .semibold)).foregroundColor(SPAColor.textSecondary).multilineTextAlignment(.center)
        }.frame(maxWidth: .infinity).padding(.vertical, 18).nativeCard()
    }

    private func actionComposer(action: String, titlePlaceholder: String?, bodyPlaceholder: String) -> some View {
        VStack(alignment: alignment, spacing: 10) {
            Text(localizedAction(action)).font(.system(size: 15, weight: .bold)).foregroundColor(SPAColor.textPrimary)
            if let titlePlaceholder {
                TextField(LocalizedStringKey(titlePlaceholder), text: $titleInput).textFieldStyle(.roundedBorder)
            }
            TextField(LocalizedStringKey(bodyPlaceholder), text: $textInput, axis: .vertical).lineLimit(3...6).textFieldStyle(.roundedBorder)
            Button {
                var payload: [String: Any] = [:]
                if let titlePlaceholder, !titleInput.isEmpty {
                    if action == "add_post" || action == "update_submission" { payload["id"] = titleInput; payload["discussionid"] = titleInput; payload["submissionid"] = titleInput }
                    else { payload["title"] = titleInput; payload["subject"] = titleInput; payload["concept"] = titleInput }
                }
                payload["message"] = textInput
                payload["content"] = textInput
                payload["text"] = textInput
                payload["definition"] = textInput
                onProcess(action, payload)
                textInput = ""; titleInput = ""
            } label: { primaryActionLabel(localizedAction(action)) }.disabled(isBusy || textInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }.nativeCard()
    }

    private func primaryActionLabel(_ text: String) -> some View { Text(text).font(.system(size: 15, weight: .bold)).foregroundColor(.white).frame(maxWidth: .infinity).padding(.vertical, 12).background(SPAColor.gold).clipShape(Capsule()) }
    private func secondaryActionLabel(_ text: String) -> some View { Text(LocalizedStringKey(text)).font(.system(size: 15, weight: .bold)).foregroundColor(SPAColor.gold).frame(maxWidth: .infinity).padding(.vertical, 12).overlay(Capsule().stroke(SPAColor.gold, lineWidth: 1.2)) }

    private var iconName: String {
        switch kind {
        case "book": return "book.fill"
        case "glossary": return "text.book.closed.fill"
        case "attendance", "subjectattendance": return "checkmark.circle.fill"
        case "chat": return "message.fill"
        case "forum": return "bubble.left.and.bubble.right.fill"
        case "folder": return "folder.fill"
        case "wiki": return "pencil.and.list.clipboard"
        case "workshop": return "doc.text.fill"
        case "url": return "link"
        case "lesson": return "doc.text.fill"
        default: return "doc.richtext.fill"
        }
    }
    private var localizedKindTitle: String { String(localized: String.LocalizationValue(kind.replacingOccurrences(of: "_", with: " ").capitalized)) }
    private func localizedAction(_ action: String) -> String {
        let key = action.replacingOccurrences(of: "_", with: " ").capitalized
        return String(localized: String.LocalizationValue(key))
    }

    private func setupDefaults() {
        if selectedChapterId == nil { selectedChapterId = payload?.chapters?.first?.id }
        if selectedLessonPageIndex == nil { selectedLessonPageIndex = 0 }
        if selectedSessionId.isEmpty { selectedSessionId = payload?.sessions?.first?.id ?? "" }
        if selectedStatusId.isEmpty { selectedStatusId = payload?.statuses?.first?.id ?? "" }
    }

    private var liveActivityURL: URL? {
        [lesson.launchUrl, extractString("webview_url"), extractString("launch_url"), payload?.externalUrl]
            .compactMap { $0?.nilIfEmptyForNativeActivity }
            .compactMap(URL.init(string:))
            .first
    }

    private func extractString(_ key: String) -> String? {
        guard let raw = lesson.nativePayload?.data(using: .utf8), let obj = try? JSONSerialization.jsonObject(with: raw) as? [String: Any] else { return nil }
        return obj[key] as? String
    }
}
