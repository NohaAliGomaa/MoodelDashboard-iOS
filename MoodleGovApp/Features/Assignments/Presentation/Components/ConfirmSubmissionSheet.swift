import SwiftUI

struct ConfirmSubmissionSheet: View {
    let assignmentTitle: String
    let courseName: String
    let deadlineText: String
    let timeRemainingBadgeText: String
    let files: [ConfirmSubmissionFile]
    let onConfirm: () async -> Bool
    let onDismiss: () -> Void

    @Environment(\.dismiss) private var dismiss

    @State private var showToast = false
    @State private var isSubmitting = false

    private var primaryFile: ConfirmSubmissionFile? { files.first }

    var body: some View {
        ZStack(alignment: .top) {
            SPAColor.surface.ignoresSafeArea()

            VStack(spacing: 0) {
                Capsule()
                    .fill(SPAColor.divider)
                    .frame(width: 44, height: 5)
                    .padding(.top, 12)
                    .padding(.bottom, 18)

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 18) {
                        submissionHeader
                        detailsCard
                        warningCard
                        actionButtons
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 28)
                }
            }

            if showToast {
                successToast
                    .padding(.horizontal, 20)
                    .padding(.top, 16)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .zIndex(1)
            }
        }
        .animation(.easeInOut(duration: 0.25), value: showToast)
    }

    private var submissionHeader: some View {
        VStack(spacing: 12) {
            ZStack(alignment: .topTrailing) {
                Circle()
                    .fill(SPAColor.gold)
                    .frame(width: 76, height: 76)
                    .overlay(
                        Image(systemName: "paperplane.fill")
                            .font(.system(size: 30, weight: .semibold))
                            .foregroundColor(.white)
                            .rotationEffect(.degrees(-18))
                    )

                Circle()
                    .fill(SPAColor.navyMid)
                    .frame(width: 26, height: 26)
                    .overlay(
                        Image(systemName: "checkmark")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(.white)
                    )
                    .offset(x: 6, y: -4)
            }

            VStack(spacing: 6) {
                Text(String(localized: "Submit Assignment?"))
                    .font(SPFont.headingL())
                    .foregroundColor(SPAColor.textPrimary)
                    .multilineTextAlignment(.center)

                Text(String(localized: "You're about to submit your assignment for final review. This action cannot be undone."))
                    .font(SPFont.bodySecondary())
                    .foregroundColor(SPAColor.textSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 4)
    }

    private var detailsCard: some View {
        VStack(spacing: 0) {
            ConfirmDetailRow(
                icon: "graduationcap.fill",
                iconColor: SPAColor.gold,
                label: "ASSIGNMENT",
                value: assignmentTitle
            )

            detailDivider

            ConfirmDetailRow(
                icon: "shield.fill",
                iconColor: SPAColor.navyMid,
                label: "COURSE",
                value: courseName
            )

            if let primaryFile {
                detailDivider

                ConfirmDetailRow(
                    icon: primaryFile.systemIcon,
                    iconColor: SPAColor.warning,
                    label: "FILE",
                    value: primaryFile.name,
                    trailing: primaryFile.sizeLabel,
                    trailingStyle: .success
                )
            }

            detailDivider

            ConfirmDetailRow(
                icon: "clock.fill",
                iconColor: SPAColor.gold,
                label: "DEADLINE",
                value: deadlineText,
                trailing: timeRemainingBadgeText,
                trailingStyle: .warning
            )
        }
        .background(SPAColor.cardBG)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(SPAColor.divider, lineWidth: 1)
        )
    }

    private var detailDivider: some View {
        Divider()
            .background(SPAColor.divider)
            .padding(.leading, 64)
    }

    private var warningCard: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(Color(hex: "#F59E0B"))
                .padding(.top, 2)

            (
                Text(String(localized: "Once submitted, "))
                    .font(SPFont.bodySecondary())
                    .foregroundColor(SPAColor.textSecondary)
                + Text(String(localized: "you cannot edit"))
                    .font(SPFont.bodySecondary())
                    .foregroundColor(SPAColor.textSecondary)
                    .underline()
                + Text(String(localized: " this assignment unless a resubmission attempt is granted by your instructor."))
                    .font(SPFont.bodySecondary())
                    .foregroundColor(SPAColor.textSecondary)
            )
            .fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(SPAColor.cardBG)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(SPAColor.divider, lineWidth: 1)
        )
    }

    private var actionButtons: some View {
        HStack(spacing: 12) {
            Button {
                dismiss()
            } label: {
                Text(String(localized: "Back To Edit"))
                    .font(SPFont.titleCard())
                    .foregroundColor(SPAColor.textPrimary)
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(SPAColor.divider, lineWidth: 1)
                    )
            }
            .buttonStyle(.plain)

            Button {
                Task { await handleConfirm() }
            } label: {
                HStack(spacing: 8) {
                    if isSubmitting {
                        ProgressView()
                            .tint(.white)
                    } else {
                        Image(systemName: "paperplane.fill")
                            .rotationEffect(.degrees(-18))
                        Text(String(localized: "Confirm Submit"))
                    }
                }
                .font(SPFont.titleCard())
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 52)
                .background(SPAColor.gold)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .shadow(color: SPAColor.gold.opacity(0.35), radius: 8, x: 0, y: 4)
            }
            .buttonStyle(.plain)
            .disabled(isSubmitting)
        }
        .padding(.top, 4)
    }

    private var successToast: some View {
        HStack(spacing: 10) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(SPAColor.success)

            Text(String(localized: "Done!"))
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(SPAColor.textPrimary)

            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .shadow(color: .black.opacity(0.12), radius: 12, x: 0, y: 4)
    }

    private func handleConfirm() async {
        guard !isSubmitting else { return }

        isSubmitting = true
        let succeeded = await onConfirm()
        isSubmitting = false

        guard succeeded else { return }

        withAnimation { showToast = true }

        try? await Task.sleep(for: .seconds(2))

        dismiss()
        onDismiss()
    }
}
