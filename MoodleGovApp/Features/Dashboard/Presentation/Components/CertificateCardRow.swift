import SwiftUI

struct CertificateCardRow: View {
    let cert: UserCertificate

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(String(localized: String.LocalizationValue(cert.courseName)))
                        .font(.system(size: 15, weight: .bold)).foregroundColor(SPAColor.textPrimary)
                        .lineLimit(2).fixedSize(horizontal: false, vertical: true)

                    HStack(spacing: 6) {
                        Image(systemName: "person.fill").font(.system(size: 12)).foregroundColor(SPAColor.textSecondary)
                        Text(String(localized: String.LocalizationValue(cert.instructorName ?? String(localized: "Instructor"))))
                            .font(.system(size: 13)).foregroundColor(SPAColor.textSecondary)
                    }

                    HStack(spacing: 6) {
                        Image(systemName: "calendar").font(.system(size: 12)).foregroundColor(SPAColor.textSecondary)
                        Text(String(localized: String.LocalizationValue(cert.completedAtFormatted ?? String(localized: "Pending Date"))))
                            .font(.system(size: 13)).foregroundColor(SPAColor.textSecondary)
                    }
                }
                Spacer()
                Circle()
                    .fill(SPAColor.success.opacity(0.12)).frame(width: 34, height: 34)
                    .overlay(Image(systemName: "checkmark").font(.system(size: 14, weight: .bold)).foregroundColor(SPAColor.success))
                    .padding(.trailing, 2)
            }

            Divider().background(SPAColor.divider).padding(.top, 2)

            HStack {
                if cert.isAvailable {
                    Text(String(localized: "Completed successfully"))
                        .font(.system(size: 12, weight: .medium)).foregroundColor(SPAColor.success)
                        .padding(.horizontal, 12).padding(.vertical, 6)
                        .background(SPAColor.success.opacity(0.08)).cornerRadius(20)
                    Spacer()
                    Button(action: {}) {
                        Text(String(localized: "View Certificate"))
                            .font(.system(size: 13, weight: .bold)).foregroundColor(.white)
                            .padding(.horizontal, 20).padding(.vertical, 8)
                            .background(SPAColor.navyMid).cornerRadius(12)
                    }
                } else {
                    Text(String(localized: String.LocalizationValue(cert.pendingMessage ?? String(localized: "Certificate is pending"))))
                        .font(.system(size: 12, weight: .medium)).foregroundColor(SPAColor.warning)
                        .padding(.horizontal, 12).padding(.vertical, 6)
                        .background(SPAColor.warning.opacity(0.08)).cornerRadius(20)
                    Spacer()
                    Button(action: {}) {
                        Text(String(localized: "View Certificate"))
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(SPAColor.textSecondary.opacity(0.6))
                            .padding(.horizontal, 20).padding(.vertical, 8)
                            .background(Color(.systemGray5)).cornerRadius(12)
                    }
                    .disabled(true)
                }
            }
            .padding(.top, 2)
        }
        .padding(16).background(Color.white).cornerRadius(16)
        .shadow(color: .black.opacity(0.03), radius: 6, x: 0, y: 3)
    }
}
