import SwiftUI

struct ForumDiscussionRepliesView: View {
    let cmid: Int
    let discussionId: Int
    let discussionTitle: String

    @StateObject private var viewModel: LessonVideoViewModel
    @AppStorage("selected_language") private var selectedLanguage: String = "en"
    @State private var posts: [ForumPost] = []
    @State private var replyText = ""
    @State private var errorMessage: String?
    @State private var isLoading = false
    @State private var isSubmitting = false

    private var alignment: HorizontalAlignment { selectedLanguage == "ar" ? .trailing : .leading }
    private var frameAlignment: Alignment { selectedLanguage == "ar" ? .trailing : .leading }
    private var textAlignment: TextAlignment { selectedLanguage == "ar" ? .trailing : .leading }
    private var canReply: Bool { posts.first?.canReply ?? true }

    init(
        cmid: Int,
        discussionId: Int,
        discussionTitle: String,
        viewModel: LessonVideoViewModel? = nil
    ) {
        self.cmid = cmid
        self.discussionId = discussionId
        self.discussionTitle = discussionTitle
        _viewModel = StateObject(
            wrappedValue: viewModel ?? AppAssembly.shared.makeLessonVideoViewModel(cmid: cmid)
        )
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: alignment, spacing: 14) {
                headerCard

                if isLoading && posts.isEmpty {
                    loadingCard
                } else if let errorMessage, posts.isEmpty {
                    messageCard(iconName: "exclamationmark.triangle", text: errorMessage)
                } else if posts.isEmpty {
                    messageCard(iconName: "bubble.left.and.bubble.right", text: String(localized: "No replies available"))
                } else {
                    ForEach(posts) { post in
                        ForumReplyCard(post: post, selectedLanguage: selectedLanguage)
                    }
                }

                if canReply {
                    replyComposer
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
        }
        .background(SPAColor.surface.ignoresSafeArea())
        .navigationTitle(String(localized: "Discussion"))
        .navigationBarTitleDisplayMode(.inline)
        .task(id: discussionId) {
            await loadReplies()
        }
        .refreshable {
            await loadReplies()
        }
    }

    private var headerCard: some View {
        VStack(alignment: alignment, spacing: 8) {
            Text(discussionTitle)
                .font(.system(size: 20, weight: .bold))
                .foregroundColor(SPAColor.textPrimary)
                .multilineTextAlignment(textAlignment)
                .frame(maxWidth: .infinity, alignment: frameAlignment)

            Text(String(localized: "Replies"))
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(SPAColor.textSecondary)
                .frame(maxWidth: .infinity, alignment: frameAlignment)
        }
        .nativeCard()
    }

    private var loadingCard: some View {
        HStack(spacing: 10) {
            ProgressView()
            Text(String(localized: "Loading replies..."))
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(SPAColor.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .nativeCard()
    }

    private var replyComposer: some View {
        VStack(alignment: alignment, spacing: 10) {
            Text(String(localized: "Add reply"))
                .font(.system(size: 15, weight: .bold))
                .foregroundColor(SPAColor.textPrimary)
                .frame(maxWidth: .infinity, alignment: frameAlignment)

            TextField(String(localized: "Write your reply"), text: $replyText, axis: .vertical)
                .lineLimit(3...7)
                .textFieldStyle(.roundedBorder)
                .multilineTextAlignment(textAlignment)
                .disabled(isSubmitting)

            if let errorMessage, !posts.isEmpty {
                Text(errorMessage)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(SPAColor.warning)
                    .frame(maxWidth: .infinity, alignment: frameAlignment)
                    .multilineTextAlignment(textAlignment)
            }

            Button {
                Task { await submitReply() }
            } label: {
                HStack(spacing: 8) {
                    if isSubmitting {
                        ProgressView()
                            .tint(.white)
                    }

                    Text(String(localized: "Post reply"))
                        .font(.system(size: 15, weight: .bold))
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(SPAColor.gold)
                .clipShape(Capsule())
            }
            .disabled(isSubmitting || replyText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
        .nativeCard()
    }

    private func messageCard(iconName: String, text: String) -> some View {
        VStack(spacing: 10) {
            Image(systemName: iconName)
                .font(.system(size: 28, weight: .bold))
                .foregroundColor(SPAColor.gold)

            Text(text)
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(SPAColor.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 18)
        .nativeCard()
    }

    private func loadReplies() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        switch await viewModel.loadForumDiscussionReplies(cmid: cmid, discussionId: discussionId) {
        case .success(let replies):
            posts = replies.posts
        case .failure(let error):
            errorMessage = error.errorDescription
        case .loading:
            break
        }
    }

    private func submitReply() async {
        let trimmedReply = replyText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmedReply.isEmpty == false else { return }

        isSubmitting = true
        errorMessage = nil
        defer { isSubmitting = false }

        switch await viewModel.addForumReply(
            cmid: cmid,
            discussionId: discussionId,
            parentPostId: nil,
            message: trimmedReply
        ) {
        case .success:
            replyText = ""
            await loadReplies()
        case .failure(let error):
            errorMessage = error.errorDescription
        case .loading:
            break
        }
    }
}
