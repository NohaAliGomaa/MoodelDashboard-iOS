import Foundation
import SwiftUI
import Combine
import WebKit

struct SurveyView: View {
    let feedbackId: Int
    let title: String?
    @StateObject private var vm: FeedbackSurveyViewModel
    @Environment(\.dismiss) private var dismiss

    init(feedbackId: Int, title: String? = nil) {
        self.feedbackId = feedbackId
        self.title = title
        _vm = StateObject(wrappedValue: AppAssembly.shared.makeFeedbackSurveyViewModel(feedbackId: feedbackId, title: title))
    }

    var body: some View {
        ZStack {
            SPAColor.surface.ignoresSafeArea()

            VStack(spacing: 0) {
                header

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 18) {
                        if let error = vm.errorMessage {
                            emptyStateView(
                                title: String(localized: "Feedback unavailable"),
                                message: error
                            )
                        } else {
                            switch vm.mode {
                            case .details:
                                detailsContent
                            case .form:
                                formContent
                            case .submitted:
                                submittedContent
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
        .overlay { if vm.isLoading { SPALoadingOverlay() } }
        .task { if vm.details == nil { await vm.loadDetails() } }
    }

    private var header: some View {
        ZStack(alignment: .bottom) {
            SPAHeaderBackground()
                .ignoresSafeArea(edges: .top)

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
                    Text(String(localized: "Feedback"))
                        .font(SPFont.label())
                        .foregroundColor(.white.opacity(0.78))

                    Text(vm.title)
                        .font(SPFont.headingL())
                        .foregroundColor(.white)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                }

                Spacer()

                Image(systemName: "text.bubble.fill")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(width: 42, height: 42)
                    .background(Color.white.opacity(0.16))
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 22)
        }
        .frame(height: 128)
        .clipShape(.rect(bottomLeadingRadius: 28, bottomTrailingRadius: 28))
        .shadow(color: SPAColor.navyMid.opacity(0.12), radius: 16, x: 0, y: 8)
    }

    private var detailsContent: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 18) {
                HStack(alignment: .top, spacing: 14) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(SPAColor.gold.opacity(0.14))
                            .frame(width: 58, height: 58)

                        Image(systemName: "square.and.pencil")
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
            }
            .padding(20)
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .stroke(SPAColor.textSecondary.opacity(0.08), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.05), radius: 16, x: 0, y: 8)

            Button {
                Task { await vm.launch() }
            } label: {
                HStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(Color.white.opacity(0.22))
                            .frame(width: 38, height: 38)

                        Image(systemName: "arrow.right")
                            .font(.system(size: 15, weight: .bold))
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        Text(String(localized: "Start Feedback"))
                            .font(SPFont.titleCard())

                        Text(String(localized: "Share your answers in a few simple steps"))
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
                .background((vm.details?.canSubmit ?? true) ? SPAColor.gold : SPAColor.textSecondary.opacity(0.5))
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .shadow(color: SPAColor.gold.opacity((vm.details?.canSubmit ?? true) ? 0.24 : 0), radius: 14, x: 0, y: 8)
            }
            .disabled(!(vm.details?.canSubmit ?? true))
        }
    }

    private var formContent: some View {
        VStack(alignment: .leading, spacing: 18) {
            if let page = vm.pageData, !page.items.isEmpty {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(String(localized: "Feedback Questions"))
                            .font(SPFont.titleCard())
                            .foregroundColor(SPAColor.textPrimary)

                        Text(String(format: String(localized: "%d items"), page.items.count))
                            .font(SPFont.label())
                            .foregroundColor(SPAColor.textSecondary)
                    }

                    Spacer()

                    Image(systemName: "checklist")
                        .foregroundColor(SPAColor.gold)
                        .frame(width: 38, height: 38)
                        .background(SPAColor.gold.opacity(0.12))
                        .clipShape(Circle())
                }
                .padding(18)
                .background(Color.white)
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .stroke(SPAColor.textSecondary.opacity(0.08), lineWidth: 1)
                )
                .shadow(color: .black.opacity(0.035), radius: 10, x: 0, y: 5)

                ForEach(page.items) { item in
                    surveyItemView(item)
                }

                Button {
                    Task { await vm.submitCurrentPage() }
                } label: {
                    HStack {
                        Text(String(localized: "Submit Feedback"))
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
            } else {
                emptyStateView(
                    title: String(localized: "No questions available"),
                    message: String(localized: "There are no questions returned for this feedback.")
                )
            }
        }
    }

    private var submittedContent: some View {
        VStack(spacing: 24) {
            emptyStateView(
                title: String(localized: "Feedback Submitted"),
                message: String(localized: "Thank you for sharing your feedback."),
                systemImage: "checkmark.seal.fill"
            )

            Button {
                vm.mode = .details
                Task { await vm.loadDetails() }
            } label: {
                HStack {
                    Image(systemName: "chevron.left")
                    Text(String(localized: "Back to Details"))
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

    @ViewBuilder
    private func surveyItemView(_ item: FeedbackItem) -> some View {
        if item.type == "label" {
            if !item.label.isEmpty {
                Text(item.label)
                    .font(SPFont.titleCard())
                    .foregroundColor(SPAColor.gold)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding(18)
                    .background(SPAColor.gold.opacity(0.08))
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(SPAColor.gold.opacity(0.16), lineWidth: 1)
                    )
            }
        } else if item.type.lowercased().contains("multichoice") {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top, spacing: 6) {
                    Text(item.label)
                        .font(SPFont.titleCard())
                        .foregroundColor(SPAColor.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)

                    if item.required {
                        Text("*")
                            .font(SPFont.titleCard())
                            .foregroundColor(SPAColor.warning)
                    }
                }

                VStack(spacing: 10) {
                    ForEach(item.options) { option in
                        let isCheckbox = item.type.lowercased().contains("check") || item.presentation.lowercased().hasPrefix("c")
                        let selectedValues = Set((vm.responses[item.name] ?? "").split(separator: ",").map { String($0) })
                        let isSelected = isCheckbox ? selectedValues.contains(option.value) : (vm.responses[item.name] == option.value)

                        Button {
                            if isCheckbox {
                                var values = selectedValues
                                if values.contains(option.value) {
                                    values.remove(option.value)
                                } else {
                                    values.insert(option.value)
                                }
                                vm.responses[item.name] = values.sorted().joined(separator: ",")
                            } else {
                                vm.responses[item.name] = option.value
                            }
                        } label: {
                            HStack(alignment: .top, spacing: 12) {
                                Image(systemName: isCheckbox ? (isSelected ? "checkmark.square.fill" : "square") : (isSelected ? "largecircle.fill.circle" : "circle"))
                                    .font(.system(size: 19, weight: .semibold))
                                    .foregroundColor(isSelected ? SPAColor.gold : SPAColor.textSecondary)

                                Text(option.label)
                                    .font(SPFont.bodyPrimary())
                                    .foregroundColor(SPAColor.textPrimary)
                                    .fixedSize(horizontal: false, vertical: true)

                                Spacer()
                            }
                            .padding(14)
                            .background(isSelected ? SPAColor.gold.opacity(0.12) : SPAColor.surface)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .stroke(isSelected ? SPAColor.gold.opacity(0.32) : SPAColor.textSecondary.opacity(0.07), lineWidth: 1)
                            )
                        }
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
            .shadow(color: .black.opacity(0.04), radius: 12, x: 0, y: 6)
        } else {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top, spacing: 6) {
                    Text(item.label)
                        .font(SPFont.titleCard())
                        .foregroundColor(SPAColor.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)

                    if item.required {
                        Text("*")
                            .font(SPFont.titleCard())
                            .foregroundColor(SPAColor.warning)
                    }
                }

                TextField(String(localized: "Write your answer"), text: Binding(
                    get: { vm.responses[item.name] ?? "" },
                    set: { vm.responses[item.name] = $0 }
                ), axis: .vertical)
                .font(SPFont.bodyPrimary())
                .lineLimit(4...8)
                .padding(14)
                .background(SPAColor.surface)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(SPAColor.textSecondary.opacity(0.08), lineWidth: 1)
                )
            }
            .padding(20)
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .stroke(SPAColor.textSecondary.opacity(0.08), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.04), radius: 12, x: 0, y: 6)
        }
    }
} // end SurveyView
