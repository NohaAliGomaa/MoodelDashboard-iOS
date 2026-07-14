import SwiftUI

struct TrainingCertificateCard: View {
    let title: String
    let instructor: String?
    let completedDate: String?
    let grade: Int?
    let isAvailable: Bool
    let viewUrl: String?
    let certificateId: Int?
    let profileVM: ProfileViewModel?

    @State private var safariURL: URL?

    private var statusText: String {
        isAvailable ? String(localized: "Completed successfully") : String(localized: "Pending")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 5) {
                    Text(title.nilIfEmpty ?? String(localized: "Course"))
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(SPAColor.textPrimary)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)

                    certificateInfoLine(icon: "person.fill", text: instructor?.nilIfEmpty ?? String(localized: "Instructor"))
                    certificateInfoLine(icon: "calendar", text: completedDate?.nilIfEmpty ?? String(localized: "Pending Date"))
                }

                Spacer(minLength: 8)

                Circle()
                    .fill(isAvailable ? SPAColor.success.opacity(0.16) : SPAColor.textSecondary.opacity(0.12))
                    .frame(width: 38, height: 38)
                    .overlay(
                        Image(systemName: isAvailable ? "checkmark" : "clock.fill")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(isAvailable ? SPAColor.success : SPAColor.textSecondary)
                    )
            }

            HStack(alignment: .center, spacing: 10) {
                Text(statusText)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(isAvailable ? SPAColor.success : SPAColor.warning)
                    .lineLimit(1)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background((isAvailable ? SPAColor.success : SPAColor.warning).opacity(0.08))
                    .clipShape(Capsule())

                Spacer(minLength: 8)

                if let grade {
                    HStack(spacing: 4) {
                        Image(systemName: "star.fill")
                        Text("\(grade)%")
                    }
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(SPAColor.success)
                }

                Button { openCertificate() } label: {
                    Text(String(localized: "View Certificate"))
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(.white)
                        .lineLimit(1)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 9)
                        .background(isAvailable ? SPAColor.gold : Color(.systemGray4))
                        .clipShape(Capsule())
                }
                .disabled(!isAvailable)
            }
        }
        .padding(14)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(SPAColor.divider.opacity(0.55), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.04), radius: 8, x: 0, y: 3)
        .sheet(isPresented: Binding(get: { safariURL != nil }, set: { if !$0 { safariURL = nil } })) {
            if let safariURL { InAppSafariView(url: safariURL) }
        }
    }

    private func certificateInfoLine(icon: String, text: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(SPAColor.textSecondary)
                .frame(width: 13)

            Text(text)
                .font(.system(size: 11))
                .foregroundColor(SPAColor.textSecondary)
                .lineLimit(1)
        }
    }

    private func openCertificate() {
        guard isAvailable else { return }

        Task {
            if let profileVM {
                if profileVM.certificates.isEmpty {
                    await profileVM.loadProfile()
                }

                if let profileCertificate = matchingProfileCertificate(in: profileVM.certificates),
                   let urlString = profileCertificate.viewUrl?.nilIfEmpty,
                   let url = URL(string: urlString) {
                    safariURL = url
                    return
                }

                if let certificateId {
                    await profileVM.viewCertificate(cmid: certificateId)

                    if let urlString = profileVM.certificateViewResult?.downloadUrl.nilIfEmpty,
                       let url = URL(string: urlString) {
                        safariURL = url
                        return
                    }
                }
            }

            if let urlString = viewUrl?.nilIfEmpty,
               let url = URL(string: urlString) {
                safariURL = url
            }
        }
    }

    private func matchingProfileCertificate(in certificates: [UserCertificate]) -> UserCertificate? {
        if let certificateId,
           let exact = certificates.first(where: { $0.cmid == certificateId || $0.id == certificateId }) {
            return exact
        }

        let normalizedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !normalizedTitle.isEmpty else { return nil }

        return certificates.first { certificate in
            certificate.courseName.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == normalizedTitle
        }
    }
}
