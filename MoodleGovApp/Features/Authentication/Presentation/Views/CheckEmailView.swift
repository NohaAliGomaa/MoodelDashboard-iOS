//
//  CheckEmailView.swift
//  MoodleGovApp
//
//  Created by Noha Gomaa 97 on 24/06/2026.
//

import SwiftUI

struct CheckEmailView: View {

    @ObservedObject var viewModel: ForgotPasswordViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            SPAColor.surface.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                headerCard
                VStack(spacing: 22) {
                   
                    successCard
                    buttonsSection
                    securityCard
                    supportRow
                }
                .padding(.horizontal, 20)
                .padding(.top, 60)
                .padding(.bottom, 28)
            }
        }
        .navigationBarBackButtonHidden(true)
    }

    private var headerCard: some View {
        ZStack(alignment: .topLeading) {
            SPAHeaderBackground()

            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Button { dismiss() } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundColor(.white)
                            .frame(width: 42, height: 42)
                            .background(Color.white.opacity(0.12))
                            .clipShape(Circle())
                    }

                    Spacer()

                    HStack(spacing: 8) {
                        AcademyLogoImage(size: 32)

                        Text("sharjah_police_academy")
                            .font(SPFont.label())
                            .foregroundColor(.white)
                            .tracking(0.5)
                    }
                }

                HStack(spacing: 8) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(SPAColor.success)

                    Text("EMAIL SENT")
                        .font(SPFont.label())
                        .foregroundColor(.white)
                        .tracking(1.2)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .background(SPAColor.success.opacity(0.25))
                .clipShape(Capsule())

                VStack(alignment: .leading, spacing: 10) {
                    Text("Check Your Email")
                        .font(SPFont.headingXL())
                        .foregroundColor(.white)

                    Text("We've sent password reset instructions to your email address.")
                        .font(SPFont.bodyPrimary())
                        .foregroundColor(.white.opacity(0.75))
                }
            }
            .padding(24)
        }
        .frame(height: 244)
        .clipShape(.rect(bottomLeadingRadius: 24, bottomTrailingRadius: 24))
    }

    private var successCard: some View {
        VStack(spacing: 24) {
            Capsule()
                .fill(SPAColor.success)
                .frame(height: 4)
                .padding(.horizontal, 4)

            ZStack {
                Circle()
                    .fill(SPAColor.success.opacity(0.12))
                    .frame(width: 112, height: 112)

                Circle()
                    .stroke(SPAColor.success.opacity(0.18), lineWidth: 8)
                    .frame(width: 92, height: 92)

                Image(systemName: "envelope.fill")
                    .font(.system(size: 40))
                    .foregroundColor(SPAColor.success)

                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 28))
                    .foregroundColor(SPAColor.success)
                    .background(Color.white.clipShape(Circle()))
                    .offset(x: 34, y: 22)
            }

            HStack(spacing: 8) {
                Circle().fill(SPAColor.success).frame(width: 7, height: 7)

                Text("RESET LINK SENT SUCCESSFULLY")
                    .font(SPFont.label())
                    .foregroundColor(SPAColor.success)
                    .tracking(0.8)

                Circle().fill(SPAColor.success).frame(width: 7, height: 7)
            }

            sentToCard

            nextStepsSection

            warningBox
        }
        .padding(16)
        .background(Color.white)
        .cornerRadius(22)
        .shadow(color: .black.opacity(0.08), radius: 18, x: 0, y: 8)
    }

    private var sentToCard: some View {
        HStack(spacing: 14) {
            Circle()
                .fill(SPAColor.navyMid)
                .frame(width: 46, height: 46)
                .overlay(
                    Image(systemName: "envelope.fill")
                        .foregroundColor(.white)
                )

            VStack(alignment: .leading, spacing: 4) {
                Text("SENT TO")
                    .font(SPFont.label())
                    .foregroundColor(SPAColor.textSecondary)
                    .tracking(1)

                Text(viewModel.email)
                    .font(SPFont.titleCard())
                    .foregroundColor(SPAColor.textPrimary)
            }

            Spacer()

            Image(systemName: "checkmark.circle.fill")
                .foregroundColor(SPAColor.success)
        }
        .padding(16)
        .background(SPAColor.surface)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(SPAColor.divider, lineWidth: 1)
        )
        .cornerRadius(16)
    }

    private var nextStepsSection: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("NEXT STEPS")
                .font(SPFont.label())
                .foregroundColor(SPAColor.textSecondary)
                .tracking(1)

            stepRow(number: "1", title: "Check your email inbox", subtitle: "Look for an email from Sharjah Police Academy")
            stepRow(number: "2", title: "Click the reset link", subtitle: "The link is valid for 30 minutes only")
            stepRow(number: "3", title: "Create a new password", subtitle: "Use a strong and unique password")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func stepRow(number: String, title: LocalizedStringKey, subtitle: LocalizedStringKey) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Circle()
                .fill(SPAColor.gold)
                .frame(width: 34, height: 34)
                .overlay(
                    Text(number)
                        .font(SPFont.titleCard())
                        .foregroundColor(.white)
                )

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(SPFont.titleCard())
                    .foregroundColor(SPAColor.textPrimary)

                Text(subtitle)
                    .font(SPFont.bodySecondary())
                    .foregroundColor(SPAColor.textSecondary)
            }

            Spacer()
        }
    }
    private var warningBox: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(SPAColor.gold)

            Text("Didn't receive it? Check your spam folder or tap resend below.")
                .font(SPFont.bodySecondary())
                .foregroundColor(.brown)
        }
        .padding(14)
        .background(SPAColor.gold.opacity(0.08))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(SPAColor.gold.opacity(0.25), lineWidth: 1)
        )
        .cornerRadius(14)
    }

    private var buttonsSection: some View {
        VStack(spacing: 14) {
            Button {
                dismiss()
                dismiss()
            } label: {
                Text("Back to Login")
                    .font(SPFont.titleCard())
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 15)
                    .background(SPAColor.gold)
                    .cornerRadius(14)
            }

            Button {
                Task {
                    await viewModel.requestPasswordReset()
                }
            } label: {
                HStack {
                    Image(systemName: "arrow.clockwise")
                    Text("Resend Email")
                }
                .font(SPFont.titleCard())
                .foregroundColor(SPAColor.textPrimary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 15)
                .background(Color.white)
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(SPAColor.divider, lineWidth: 1)
                )
                .cornerRadius(14)
            }
        }
    }

    private var securityCard: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(SPAColor.navyMid)
                .frame(width: 42, height: 42)
                .overlay(
                    Image(systemName: "lock.shield.fill")
                        .foregroundColor(.white)
                )

            VStack(alignment: .leading, spacing: 2) {
                Text("SECURITY & PRIVACY")
                    .font(SPFont.titleCard())
                    .foregroundColor(SPAColor.textPrimary)

                Text("Encrypted and monitored by SP IT Security")
                    .font(SPFont.bodySecondary())
                    .foregroundColor(SPAColor.textSecondary)
            }

            Spacer()
        }
        .padding(14)
        .background(Color.white)
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(SPAColor.divider, lineWidth: 1)
        )
    }

    private var supportRow: some View {
        HStack(spacing: 4) {
            Text("Need help?")
                .font(SPFont.bodySecondary())
                .foregroundColor(SPAColor.textSecondary)

            Text("Contact Support")
                .font(SPFont.bodySecondary())
                .foregroundColor(SPAColor.navyMid)
        }
    }
}
