//
//  ForgetPassWordViewModel.swift
//  MoodleGovApp
//
//  Created by Noha Gomaa 97 on 24/06/2026.
//

import Foundation
import Combine

@MainActor
public final class ForgotPasswordViewModel: ObservableObject {

    @Published var email: String = ""
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    @Published var successMessage: String?
    @Published var didSendResetLink: Bool = false
    @Published var resetResult: PasswordResetResult?
    @Published var shouldShowCheckEmail = false

    private let authRepository: AuthRepositoryProtocol

    init(authRepository: AuthRepositoryProtocol) {
        self.authRepository = authRepository
    }

    var canSubmit: Bool {
        !email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !isLoading
    }

    func requestPasswordReset() async {
        let cleanIdentifier = email.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !cleanIdentifier.isEmpty else {
            errorMessage = "Please enter your username or email."
            return
        }

        isLoading = true
        errorMessage = nil
        successMessage = nil
        defer { isLoading = false }

        switch await authRepository.requestPasswordReset(email: cleanIdentifier) {
        case .success(let result):
            resetResult = result
            successMessage = result.notice?.htmlStripped

            if result.status == "emailpasswordconfirmmaybesent" || result.status == "ok" || result.status == "success" {
                shouldShowCheckEmail = true
            }

        case .failure(let error):
            errorMessage = error.errorDescription

        case .loading:
            break
        }
    }
}
