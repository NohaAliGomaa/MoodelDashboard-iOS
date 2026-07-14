import Foundation
import SwiftUI
import Combine
import WebKit

struct QuizView: View {
    let quizId: Int
    let title: String?
    @StateObject private var vm: QuizAttemptViewModel
    @Environment(\.dismiss) private var dismiss

    init(quizId: Int, title: String? = nil) {
        self.quizId = quizId
        self.title = title
        _vm = StateObject(wrappedValue: AppAssembly.shared.makeQuizAttemptViewModel(quizId: quizId, title: title))
    }

    var body: some View {
        ZStack {
            SPAColor.surface.ignoresSafeArea()

            VStack(spacing: 0) {
                simpleHeader(title: vm.mode == .review ? String(localized: "Quiz Review") : vm.title)

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 18) {
                        if let error = vm.errorMessage {
                            emptyStateView(
                                title: String(localized: "No questions available"),
                                message: error
                            )
                        } else {
                            switch vm.mode {
                            case .details:
                                quizDetailsContent
                            case .attempt:
                                quizAttemptContent(reviewMode: false)
                            case .review:
                                quizAttemptContent(reviewMode: true)
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 22)
                    .padding(.bottom, 40)
                }
            }
        }
        .navigationBarHidden(true)
        .safeAreaInset(edge: .bottom) {
            if vm.mode == .details && vm.errorMessage == nil {
                bottomQuizActionButton
            }
        }
        .overlay { if vm.isLoading { SPALoadingOverlay() } }
        .task { if vm.details == nil { await vm.loadDetails() } }
    }

    private var bottomQuizActionButton: some View {
        VStack(spacing: 0) {
            Divider()
                .background(SPAColor.textSecondary.opacity(0.12))

            Button {
                Task { await vm.startOrResume() }
            } label: {
                HStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(Color.white.opacity(0.22))
                            .frame(width: 38, height: 38)

                        Image(systemName: vm.attemptId == nil ? "play.fill" : "arrow.clockwise")
                            .font(.system(size: 15, weight: .bold))
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        Text(vm.attemptId == nil ? String(localized: "Start Quiz") : String(localized: "Continue Quiz"))
                            .font(SPFont.titleCard())

                        Text(String(localized: "Your answers are saved as you move through the quiz"))
                            .font(SPFont.label())
                            .foregroundColor(.white.opacity(0.82))
                            .lineLimit(1)
                    }

                    Spacer()

                    Image(systemName: "chevron.right")
                        .font(.system(size: 14, weight: .bold))
                }
                .foregroundColor(.white)
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
                .frame(maxWidth: .infinity)
                .background(
                    (vm.details?.canAttempt ?? true) ? SPAColor.gold : SPAColor.textSecondary.opacity(0.5)
                )
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .shadow(color: SPAColor.gold.opacity((vm.details?.canAttempt ?? true) ? 0.24 : 0), radius: 14, x: 0, y: 8)
            }
            .disabled(!(vm.details?.canAttempt ?? true))
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 12)
        }
        .background(.ultraThinMaterial)
    }

    private func simpleHeader(title: String) -> some View {
        ZStack(alignment: .bottom) {
            SPAHeaderBackground()
                .ignoresSafeArea(edges: .top)

            VStack(spacing: 16) {
                HStack(spacing: 14) {
                    Button { dismiss() } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.white)
                            .frame(width: 40, height: 40)
                            .background(Color.white.opacity(0.16))
                            .clipShape(Circle())
                            .overlay(Circle().stroke(Color.white.opacity(0.20), lineWidth: 1))
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text(vm.mode == .review ? String(localized: "Review mode") : String(localized: "Learning activity"))
                            .font(SPFont.label())
                            .foregroundColor(.white.opacity(0.78))

                        Text(title)
                            .font(SPFont.headingL())
                            .foregroundColor(.white)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                    }

                    Spacer()

                    Image(systemName: vm.mode == .details ? "doc.text.magnifyingglass" : "checklist")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(width: 42, height: 42)
                        .background(Color.white.opacity(0.16))
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 22)
        }
        .frame(height: 128)
        .clipShape(.rect(bottomLeadingRadius: 28, bottomTrailingRadius: 28))
        .shadow(color: SPAColor.navyMid.opacity(0.12), radius: 16, x: 0, y: 8)
    }

    private var quizDetailsContent: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 18) {
                HStack(alignment: .top, spacing: 14) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(SPAColor.gold.opacity(0.14))
                            .frame(width: 58, height: 58)

                        Image(systemName: "doc.text.fill")
                            .font(.system(size: 24, weight: .semibold))
                            .foregroundColor(SPAColor.gold)
                    }

                    VStack(alignment: .leading, spacing: 7) {
                        Text(vm.details?.courseName ?? String(localized: "Course"))
                            .font(SPFont.labelCategory())
                            .foregroundColor(SPAColor.textSecondary)

                        Text(vm.title)
                            .font(SPFont.headingL())
                            .foregroundColor(SPAColor.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Spacer()
                }

                if let intro = vm.details?.intro, !intro.isEmpty {
                    Text(intro)
                        .font(SPFont.bodyPrimary())
                        .foregroundColor(SPAColor.textSecondary)
                        .lineSpacing(3)
                        .fixedSize(horizontal: false, vertical: true)
                }

                HStack(spacing: 12) {
                    infoPill(icon: "star.fill", title: String(localized: "Grade"), value: gradeText)
                    infoPill(icon: "arrow.counterclockwise", title: String(localized: "Attempts"), value: attemptsText)
                }
            }
            .padding(20)
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .stroke(SPAColor.textSecondary.opacity(0.08), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.05), radius: 16, x: 0, y: 8)

            if let attempts = vm.details?.attempts, !attempts.isEmpty {
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        Text(String(localized: "Previous Attempts"))
                            .font(SPFont.titleCard())
                            .foregroundColor(SPAColor.textPrimary)

                        Spacer()

                        Text("\(attempts.count)")
                            .font(SPFont.label())
                            .foregroundColor(SPAColor.gold)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(SPAColor.gold.opacity(0.12))
                            .clipShape(Capsule())
                    }

                    ForEach(attempts) { attempt in
                        HStack(spacing: 12) {
                            ZStack {
                                Circle()
                                    .fill(SPAColor.navyMid.opacity(0.08))
                                    .frame(width: 42, height: 42)

                                Text("#\(attempt.attemptId)")
                                    .font(SPFont.label())
                                    .foregroundColor(SPAColor.navyMid)
                            }

                            VStack(alignment: .leading, spacing: 4) {
                                Text(String(localized: "Attempt"))
                                    .font(SPFont.label())
                                    .foregroundColor(SPAColor.textSecondary)

                                Text(attempt.state.capitalized)
                                    .font(SPFont.titleCard())
                                    .foregroundColor(SPAColor.textPrimary)
                            }

                            Spacer()

                            if attempt.state.lowercased() == "finished" {
                                Button {
                                    Task {
                                        vm.pageData = QuizAttemptPage(
                                            success: true,
                                            action: "review",
                                            attemptId: attempt.attemptId,
                                            page: 0,
                                            nextPage: nil,
                                            state: attempt.state,
                                            questions: []
                                        )
                                        await vm.review(page: 0)
                                    }
                                } label: {
                                    HStack(spacing: 6) {
                                        Text(String(localized: "Review"))
                                        Image(systemName: "chevron.right")
                                    }
                                    .font(SPFont.label())
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 8)
                                    .background(SPAColor.navyMid)
                                    .clipShape(Capsule())
                                }
                            }
                        }
                        .padding(14)
                        .background(SPAColor.surface)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                }
                .padding(20)
                .background(Color.white)
                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .stroke(SPAColor.textSecondary.opacity(0.08), lineWidth: 1)
                )
                .shadow(color: .black.opacity(0.04), radius: 12, x: 0, y: 6)
            }
        }
    }

    private func quizAttemptContent(reviewMode: Bool) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            if let page = vm.pageData {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(reviewMode ? String(localized: "Review answers") : String(localized: "Answer the questions"))
                            .font(SPFont.titleCard())
                            .foregroundColor(SPAColor.textPrimary)

                        Text(String(format: String(localized: "Page %d"), page.page + 1))
                            .font(SPFont.label())
                            .foregroundColor(SPAColor.textSecondary)
                    }

                    Spacer()

                    if let state = page.state {
                        Text(state.capitalized)
                            .font(SPFont.label())
                            .foregroundColor(reviewMode ? SPAColor.success : SPAColor.navyMid)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background((reviewMode ? SPAColor.success : SPAColor.navyMid).opacity(0.10))
                            .clipShape(Capsule())
                    }
                }
                .padding(18)
                .background(Color.white)
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .stroke(SPAColor.textSecondary.opacity(0.08), lineWidth: 1)
                )
                .shadow(color: .black.opacity(0.035), radius: 10, x: 0, y: 5)

                if page.questions.isEmpty {
                    emptyStateView(
                        title: String(localized: "No questions available"),
                        message: String(localized: "There are no questions returned for this quiz.")
                    )
                } else {
                    ForEach(page.questions) { question in
                        questionCard(question, reviewMode: reviewMode)
                    }

                    if reviewMode {
                        Button {
                            vm.mode = .details
                        } label: {
                            HStack {
                                Image(systemName: "chevron.left")
                                Text(String(localized: "Back to Details"))
                            }
                            .font(SPFont.titleCard())
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(SPAColor.navyMid)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        }
                    } else {
                        HStack(spacing: 12) {
                            if let next = page.nextPage, next >= 0 {
                                Button {
                                    Task { await vm.loadPage(next) }
                                } label: {
                                    HStack {
                                        Text(String(localized: "Next Page"))
                                        Image(systemName: "arrow.right")
                                    }
                                    .font(SPFont.titleCard())
                                    .foregroundColor(SPAColor.navyMid)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 16)
                                    .background(Color.white)
                                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                                            .stroke(SPAColor.navyMid.opacity(0.14), lineWidth: 1)
                                    )
                                }
                            }

                            Button {
                                Task { await vm.submitCurrentPage() }
                            } label: {
                                HStack {
                                    Text(String(localized: "Submit Quiz"))
                                    Image(systemName: "checkmark.circle.fill")
                                }
                                .font(SPFont.titleCard())
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 16)
                                .background(SPAColor.gold)
                                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                                .shadow(color: SPAColor.gold.opacity(0.22), radius: 12, x: 0, y: 7)
                            }
                        }
                    }
                }
            } else {
                emptyStateView(
                    title: String(localized: "No questions available"),
                    message: String(localized: "Start the quiz to load questions.")
                )
            }
        }
    }

    private func questionCard(_ question: QuizQuestion, reviewMode: Bool) -> some View {
        if question.needsHTMLRendering {
            return AnyView(
                QuizHTMLQuestionCard(
                    question: question,
                    reviewMode: reviewMode,
                    selectedAnswers: Binding(
                        get: { vm.selectedAnswers },
                        set: { vm.selectedAnswers = $0 }
                    )
                )
            )
        }

        return AnyView(VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(String(format: String(localized: "Question %@"), question.number))
                    .font(SPFont.labelCategory())
                    .foregroundColor(SPAColor.textSecondary)

                Spacer()

                if let mark = question.maxMark {
                    Text(String(format: String(localized: "%d pts"), Int(mark)))
                        .font(SPFont.label())
                        .foregroundColor(SPAColor.gold)
                }
            }

            Text(question.text)
                .font(SPFont.titleCard())
                .foregroundColor(SPAColor.textPrimary)

            if question.options.isEmpty && question.textInputs.isEmpty && question.matchInputs.isEmpty {
                Text(question.status.isEmpty ? String(localized: "No answer field returned.") : question.status)
                    .font(SPFont.bodyPrimary())
                    .foregroundColor(SPAColor.textSecondary)
            }

            ForEach(question.options) { option in
                let isSelected = question.allowsMultipleAnswers
                ? (vm.selectedMultiAnswers[option.name]?.contains(option.value) ?? false)
                : (vm.selectedAnswers[option.name] == option.value)

                Button {
                    guard !reviewMode else { return }

                    if question.allowsMultipleAnswers {
                        var values = vm.selectedMultiAnswers[option.name] ?? []
                        if values.contains(option.value) {
                            values.remove(option.value)
                        } else {
                            values.insert(option.value)
                        }
                        vm.selectedMultiAnswers[option.name] = values
                        vm.selectedAnswers[option.name] = values.sorted().joined(separator: ",")
                    } else {
                        vm.selectedAnswers[option.name] = option.value
                    }
                } label: {
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: question.allowsMultipleAnswers ? (isSelected ? "checkmark.square.fill" : "square") : (isSelected ? "largecircle.fill.circle" : "circle"))
                            .foregroundColor(isSelected ? SPAColor.gold : SPAColor.textSecondary)

                        Text(option.label)
                            .font(SPFont.bodyPrimary())
                            .foregroundColor(SPAColor.textPrimary)

                        Spacer()
                    }
                    .padding(12)
                    .background(isSelected ? SPAColor.gold.opacity(0.10) : SPAColor.surface)
                    .cornerRadius(12)
                }
                .disabled(reviewMode)
            }

            ForEach(question.matchInputs) { match in
                VStack(alignment: .leading, spacing: 8) {
                    Text(match.prompt)
                        .font(SPFont.bodyPrimary())
                        .foregroundColor(SPAColor.textPrimary)

                    Menu {
                        ForEach(match.options) { option in
                            Button(option.label) {
                                vm.selectedAnswers[match.name] = option.value
                            }
                        }
                    } label: {
                        HStack {
                            Text(match.options.first(where: { $0.value == vm.selectedAnswers[match.name] })?.label ?? String(localized: "Choose answer"))
                                .font(SPFont.bodyPrimary())
                                .foregroundColor(SPAColor.textPrimary)

                            Spacer()

                            Image(systemName: "chevron.down")
                                .foregroundColor(SPAColor.textSecondary)
                        }
                        .padding(12)
                        .background(SPAColor.surface)
                        .cornerRadius(12)
                    }
                    .disabled(reviewMode)
                }
            }

            ForEach(question.textInputs) { input in
                VStack(alignment: .leading, spacing: 8) {
                    Text(input.placeholder)
                        .font(SPFont.label())
                        .foregroundColor(SPAColor.textSecondary)

                    TextField(input.placeholder, text: Binding(
                        get: { vm.selectedAnswers[input.name] ?? "" },
                        set: { vm.selectedAnswers[input.name] = $0 }
                    ), axis: .vertical)
                    .font(SPFont.bodyPrimary())
                    .lineLimit(input.isLongText ? 4...8 : 1...3)
                    .padding(12)
                    .background(SPAColor.surface)
                    .cornerRadius(12)
                    .disabled(reviewMode)
                }
            }
        }
        .padding(20)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(SPAColor.textSecondary.opacity(0.08), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.045), radius: 14, x: 0, y: 7))
    }

    private var gradeText: String {
        guard let grade = vm.details?.grade else { return String(localized: "N/A") }
        return grade.truncatingRemainder(dividingBy: 1) == 0 ? "\(Int(grade))" : "\(grade)"
    }

    private var attemptsText: String {
        guard let allowed = vm.details?.attemptsAllowed else { return String(localized: "Unlimited") }
        return allowed == 0 ? String(localized: "Unlimited") : "\(allowed)"
    }
}

extension QuizQuestion {
    var needsHTMLRendering: Bool {
        let htmlLower = html.lowercased()
        let typeLower = type.lowercased()
        return typeLower.contains("dd")
            || typeLower.contains("drag")
            || htmlLower.contains("dropbackground")
            || htmlLower.contains("draghome")
            || htmlLower.contains("draghomes")
            || htmlLower.contains("ddarea")
            || htmlLower.contains("place")
            || htmlLower.contains("answercontainer")
    }
}
