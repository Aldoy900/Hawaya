//
//  AccountSettingsView.swift
//  Hawaya · Owner: Yousif Aldoy (202404213) · Sprint 4 · Feature F1
//
//  Profile → Account: change password, and delete the account for good.
//  Both ask for the current password first, as Firebase requires.
//

import SwiftUI

// MARK: - Change password

struct ChangePasswordView: View {
    @State private var session = UserSession.shared
    @Environment(\.dismiss) private var dismiss

    @State private var current = ""
    @State private var new = ""
    @State private var confirm = ""
    @State private var showErrors = false
    @State private var serverError: String?
    @State private var isLoading = false
    @State private var done = false

    private var currentError: String? { Validate.required(current, "Enter your current password.") }
    private var newError: String? {
        if let error = Validate.password(new) { return error }
        return new == current ? "Choose a password different from the current one." : nil
    }
    private var confirmError: String? { confirm == new ? nil : "The passwords don't match." }
    private var isValid: Bool { currentError == nil && newError == nil && confirmError == nil }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                AuthHeader(title: "Change password", subtitle: "Use at least 8 characters", icon: "key.fill")

                if let serverError { FormErrorBanner(message: serverError) }

                AuthField(label: "Current password", icon: "lock", text: $current, kind: .password,
                          error: showErrors ? currentError : nil)
                AuthField(label: "New password", icon: "lock.rotation", text: $new, kind: .newPassword,
                          error: showErrors ? newError : nil)
                AuthField(label: "Confirm new password", icon: "lock.rotation", text: $confirm, kind: .newPassword,
                          error: showErrors ? confirmError : nil)

                LoadingButton(title: "Save new password", isLoading: isLoading, action: save)
                    .padding(.top, 4)
            }
            .padding(20)
            .readableWidth()
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Color.hawayaBackground)
        .navigationBarTitleDisplayMode(.inline)
        .alert("Password changed", isPresented: $done) {
            Button("OK") { dismiss() }
        } message: {
            Text("Use your new password next time you log in.")
        }
    }

    private func save() {
        showErrors = true
        serverError = nil
        guard isValid else { return }
        isLoading = true
        Task {
            do {
                try await session.changePassword(current: current, new: new)
                done = true
            } catch {
                serverError = error.localizedDescription
            }
            isLoading = false
        }
    }
}

// MARK: - Delete account

struct DeleteAccountView: View {
    @State private var session = UserSession.shared

    @State private var password = ""
    @State private var showErrors = false
    @State private var serverError: String?
    @State private var isLoading = false
    @State private var askConfirm = false

    private var passwordError: String? { Validate.required(password, "Enter your password to confirm.") }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                AuthHeader(title: "Delete account",
                           subtitle: "This can't be undone",
                           icon: "person.crop.circle.badge.xmark")

                VStack(alignment: .leading, spacing: 8) {
                    Text("Deleting your account removes:").font(.headline)
                    Label("Your login (\(session.email))", systemImage: "envelope")
                    Label("Your profile, interests and saved activities", systemImage: "heart")
                    if session.role == .provider {
                        Label("Your business details", systemImage: "storefront")
                    }
                }
                .font(.subheadline)
                .hawayaCard()

                if let serverError { FormErrorBanner(message: serverError) }

                AuthField(label: "Password", icon: "lock", text: $password, kind: .password,
                          error: showErrors ? passwordError : nil)

                Button {
                    showErrors = true
                    serverError = nil
                    if passwordError == nil { askConfirm = true }
                } label: {
                    if isLoading {
                        ProgressView().tint(.white)
                    } else {
                        Text("Delete my account")
                    }
                }
                .font(.headline)
                .frame(maxWidth: .infinity, minHeight: 52)
                .foregroundStyle(.white)
                .background(Color.hawayaErrorFill, in: Capsule())
                .disabled(isLoading)
            }
            .padding(20)
            .readableWidth()
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Color.hawayaBackground)
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog("Delete your Hawaya account?", isPresented: $askConfirm, titleVisibility: .visible) {
            Button("Delete account", role: .destructive, action: delete)
        } message: {
            Text("Your account and data are removed for good.")
        }
    }

    private func delete() {
        isLoading = true
        Task {
            do {
                try await session.deleteAccount(password: password)   // AppRootView then shows Log in
            } catch {
                serverError = error.localizedDescription
            }
            isLoading = false
        }
    }
}

#Preview("Change password") {
    NavigationStack { ChangePasswordView() }
}

#Preview("Delete account") {
    NavigationStack { DeleteAccountView() }
}
