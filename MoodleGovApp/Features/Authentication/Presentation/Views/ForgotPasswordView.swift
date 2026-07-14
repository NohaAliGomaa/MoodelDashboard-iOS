//
//  ForgetPassWord.swift
//  MoodleGovApp
//
//  Created by Noha Gomaa 97 on 24/06/2026.
//

import SwiftUI

struct ForgotPasswordView: View {

    @ObservedObject private var vm: ForgotPasswordViewModel
    @Environment(\.dismiss) private var dismiss

    init(viewModel: ForgotPasswordViewModel) {
        self.vm = viewModel
    }

    var body: some View {
        ZStack {
            SPAColor.surface.ignoresSafeArea()
            
            ScrollView(showsIndicators: false) {
                headerCard
                VStack(spacing: 22) {
                   

                    resetCard

                    backToLoginRow

                    securityCard

                    supportRow
                }
                .padding(.horizontal, 20)
                .padding(.top, 60)
                .padding(.bottom, 28)
            }
        }
        .navigationDestination(isPresented: $vm.shouldShowCheckEmail) {
            CheckEmailView(viewModel: vm)
        }
        .navigationBarBackButtonHidden(true)
    }

    private var headerCard: some View {
        ZStack(alignment: .topLeading) {
            SPAHeaderBackground()

            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Button {
                        dismiss()
                    } label: {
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
                    Image(systemName: "key.fill")
                        .foregroundColor(SPAColor.gold)

                    Text("ACCOUNT RECOVERY")
                        .font(SPFont.label())
                        .foregroundColor(.white)
                        .tracking(1.2)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .background(Color.white.opacity(0.14))
                .clipShape(Capsule())

                VStack(alignment: .leading, spacing: 10) {
                    Text("Forgot Password?")
                        .font(SPFont.headingXL())
                        .foregroundColor(.white)

                    Text("Enter your registered username or email and we'll send you a secure reset link.")
                        .font(SPFont.bodyPrimary())
                        .foregroundColor(.white.opacity(0.75))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(24)
        }
        .frame(height: 244)
        .clipShape(.rect(bottomLeadingRadius: 24, bottomTrailingRadius: 24))
    }

    private var resetCard: some View {
        VStack(alignment: .leading, spacing: 20) {
            Capsule()
                .fill(SPAColor.gold)
                .frame(height: 4)
                .padding(.horizontal, 4)

            HStack(spacing: 14) {
                Circle()
                    .fill(SPAColor.navyMid)
                    .frame(width: 42, height: 42)
                    .overlay(
                        Image(systemName: "envelope.fill")
                            .foregroundColor(.white)
                    )

                VStack(alignment: .leading, spacing: 4) {
                    Text("STEP 1 OF 1")
                        .font(SPFont.label())
                        .foregroundColor(SPAColor.textSecondary)

                    Text("Enter Username or Email")
                        .font(SPFont.titleCard())
                        .foregroundColor(SPAColor.textPrimary)
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("Username or Email")
                    .font(SPFont.label())
                    .foregroundColor(SPAColor.textPrimary)

                HStack(spacing: 10) {
                    Image(systemName: "envelope")
                        .foregroundColor(SPAColor.textSecondary)

                    TextField("Enter username or email", text: $vm.email)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .font(SPFont.bodyPrimary())
                }
                .padding(.horizontal, 14)
                .frame(height: 54)
                .background(Color.white)
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(SPAColor.divider, lineWidth: 1)
                )
                .cornerRadius(14)

                Text("A secure reset link will be sent to your registered contact.")
                    .font(SPFont.bodySecondary())
                    .foregroundColor(SPAColor.textSecondary)
                    .padding(.leading, 4)
            }

            infoBox

            if let error = vm.errorMessage {
                Text(error)
                    .font(SPFont.bodySecondary())
                    .foregroundColor(.red)
            }

            if let success = vm.successMessage {
                Text(success)
                    .font(SPFont.bodySecondary())
                    .foregroundColor(SPAColor.success)
            }

            Button {
                Task {
                    await vm.requestPasswordReset()
                }
            } label: {
                HStack(spacing: 10) {
                    if vm.isLoading {
                        ProgressView()
                            .tint(.white)
                    } else {
                        Image(systemName: "paperplane.fill")
                        Text("Receive a Reset link")
                    }
                }
                .font(SPFont.titleCard())
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 15)
                .background(SPAColor.gold)
                .cornerRadius(14)
            }
            .disabled(!vm.canSubmit)
            .opacity(vm.canSubmit ? 1 : 0.6)
            .buttonStyle(.plain)
        }
        .padding(16)
        .background(Color.white)
        .cornerRadius(22)
        .shadow(color: .black.opacity(0.08), radius: 18, x: 0, y: 8)
    }

    private var infoBox: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "info.circle.fill")
                .foregroundColor(SPAColor.gold)

            Text("Check your inbox and spam folder. The reset link expires in 30 minutes.")
                .font(SPFont.bodySecondary())
                .foregroundColor(.brown)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .background(SPAColor.gold.opacity(0.08))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(SPAColor.gold.opacity(0.25), lineWidth: 1)
        )
        .cornerRadius(14)
    }

    private var backToLoginRow: some View {
        HStack(spacing: 4) {
            Text("Remember your password?")
                .font(SPFont.bodySecondary())
                .foregroundColor(SPAColor.textSecondary)

            Button {
                dismiss()
            } label: {
                Text("Back to Login")
                    .font(SPFont.bodySecondary())
                    .foregroundColor(SPAColor.navyMid)
            }
        }
        .padding(.top, 12)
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
        .shadow(color: .black.opacity(0.05), radius: 10, x: 0, y: 4)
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
