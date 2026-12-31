//
//  LoginView.swift
//  Hawaya · Owner: Yousif Aldoy (202404213) · Sprint 3 · Feature F1
//
//  The first screen of the app. Existing users log in with Firebase;
//  new users tap "Create an account" to open Sign up.
//

import SwiftUI

struct LoginView: View {
    @State private var session = UserSession.shared

    @State private var email = ""
    @State private var password = ""
    @State private var showErrors = false     // field errors only appear after the first tap
    @State private var serverError: String?  // e.g. "Email or password is incorrect."
    @State private var isLoading = false
    @State private var resetMessage: String?

    private var emailError: String? { showErrors ? Validate.email(email) : nil }
    private var passwordError: String? {
        showErrors ? Validate.required(password, "Enter your password.") : nil
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                AuthHeader(title: "Welcome back", subtitle: "Log in to discover and book hobbies in Bahrain")

                if let serverError { FormErrorBanner(message: serverError) }

                AuthField(label: "Email", icon: "envelope", text: $email, kind: .email, error: emailError)
                AuthField(label: "Password", icon: "lock", text: $password, kind: .password, error: passwordError)

                Button("Forgot password?", action: resetPassword)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.hawayaTeal)
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .trailing)

                if let resetMessage {
                    Text(resetMessage)
                        .font(.footnote)
                        .foregroundStyle(Color.hawayaMuted)
                }

                LoadingButton(title: "Log in", isLoading: isLoading, action: logIn)

                HStack(spacing: 4) {
                    Text("New to Hawaya?").foregroundStyle(Color.hawayaMuted)
                    NavigationLink("Create an account") { SignUpView() }
                        .fontWeight(.semibold)
                        .foregroundStyle(Color.hawayaTeal)
                }
                .font(.subheadline)
                .frame(maxWidth: .infinity, minHeight: 44)

                if !AuthService.isFirebaseOn {
                    Text("Local mode: Firebase is not connected yet, so any email and password work. Log in as \(AuthService.localSupervisorEmail) to see the supervisor screen.")
                        .font(.caption)
                        .foregroundStyle(Color.hawayaMuted)
                        .frame(maxWidth: .infinity)
                        .multilineTextAlignment(.center)
                }
            }
            .padding(20)
            .readableWidth()
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Color.hawayaBackground)
    }

    private func logIn() {
        showErrors = true
        serverError = nil
        guard Validate.email(email) == nil, !password.isEmpty else { return }
        isLoading = true
        Task {
            do {
                try await session.logIn(email: email.trimmingCharacters(in: .whitespaces), password: password)
            } catch {
                serverError = error.localizedDescription
            }
            isLoading = false
        }
    }

    private func resetPassword() {
        guard Validate.email(email) == nil else {
            resetMessage = "Type your email above first, then tap Forgot password."
            return
        }
        Task {
            do {
                try await AuthService.sendPasswordReset(email: email.trimmingCharacters(in: .whitespaces))
                resetMessage = "We sent a reset link to \(email)."
            } catch {
                resetMessage = error.localizedDescription
            }
        }
    }
}

#Preview {
    NavigationStack { LoginView() }
}
