//
//  SignUpView.swift
//  Hawaya · Owner: Yousif Aldoy (202404213) · Sprint 2, updated Sprint 3 · Feature F1
//
//  Opened from "Create an account" on the Log in screen. The user picks a role,
//  enters name, email and password, and the account is created in Firebase.
//  Explorers then pick interests; Providers enter their business details.
//

import SwiftUI

struct SignUpView: View {
    @State private var session = UserSession.shared
    @Environment(\.dismiss) private var dismiss

    @State private var role: UserRole = .explorer
    @State private var name = ""
    @State private var email = ""
    @State private var password = ""
    @State private var showErrors = false
    @State private var serverError: String?
    @State private var isLoading = false

    // MARK: Validation

    private var nameError: String? { Validate.required(name, "Please enter your name.") }
    private var emailError: String? { Validate.email(email) }
    private var passwordError: String? { Validate.password(password) }
    private var isValid: Bool { nameError == nil && emailError == nil && passwordError == nil }

    // MARK: Screen

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                AuthHeader(title: "Create your account", subtitle: "Join Hawaya in a minute")

                if let serverError { FormErrorBanner(message: serverError) }

                Text("I want to…").font(.headline).foregroundStyle(Color.hawayaInk)
                ForEach([UserRole.explorer, .provider, .host]) { option in
                    RoleCard(role: option, isSelected: role == option) { role = option }
                }

                AuthField(label: role == .provider ? "Your full name" : "Name", icon: "person",
                          text: $name, error: showErrors ? nameError : nil)
                AuthField(label: "Email", icon: "envelope", text: $email, kind: .email,
                          error: showErrors ? emailError : nil)
                AuthField(label: "Password", icon: "lock", text: $password, kind: .newPassword,
                          error: showErrors ? passwordError : nil)

                if role == .provider {
                    Label("Next you'll add your business details and verify your email. A Hawaya supervisor then approves your account.",
                          systemImage: "checkmark.shield")
                        .font(.footnote)
                        .foregroundStyle(Color.hawayaMuted)
                }

                LoadingButton(title: "Create account", isLoading: isLoading, action: submit)
                    .padding(.top, 4)

                HStack(spacing: 4) {
                    Text("Already have an account?").foregroundStyle(Color.hawayaMuted)
                    Button("Log in") { dismiss() }
                        .fontWeight(.semibold)
                        .foregroundStyle(Color.hawayaTeal)
                }
                .font(.subheadline)
                .frame(maxWidth: .infinity, minHeight: 44)
            }
            .padding(20)
            .readableWidth()
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Color.hawayaBackground)
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: Actions

    private func submit() {
        showErrors = true
        serverError = nil
        guard isValid else { return }
        isLoading = true
        Task {
            do {
                // AppRootView then moves on to interests or business details by itself.
                try await session.signUp(
                    name: name.trimmingCharacters(in: .whitespaces),
                    email: email.trimmingCharacters(in: .whitespaces),
                    password: password,
                    role: role
                )
            } catch {
                serverError = error.localizedDescription
            }
            isLoading = false
        }
    }
}

/// One of the three "I want to…" choices.
private struct RoleCard: View {
    let role: UserRole
    let isSelected: Bool
    let action: () -> Void

    private var title: String {
        switch role {
        case .explorer: "Find things to do"
        case .provider: "List my activities"
        case .host: "Host free meetups"
        case .admin: "Hawaya staff"
        }
    }
    private var subtitle: String {
        switch role {
        case .explorer: "Discover and book activities"
        case .provider: "For studios, clubs and guides"
        case .host: "Run free community meetups"
        case .admin: "Hawaya staff"
        }
    }
    private var icon: String {
        switch role {
        case .explorer: "safari"
        case .provider: "storefront"
        case .host: "person.3"
        case .admin: "checkmark.shield"
        }
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: icon)
                    .frame(width: 44, height: 44)
                    .background(Color.hawayaTealLight, in: RoundedRectangle(cornerRadius: 12))
                    .foregroundStyle(Color.hawayaTeal)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.headline).foregroundStyle(Color.hawayaInk)
                    Text(subtitle).font(.footnote).foregroundStyle(Color.hawayaMuted)
                }
                Spacer()
                Image(systemName: isSelected ? "largecircle.fill.circle" : "circle")
                    .font(.title2)
                    .foregroundStyle(isSelected ? Color.hawayaTeal : Color.hawayaBorder)
            }
            .padding(.horizontal, 16)
            .frame(minHeight: 76)
            .background(isSelected ? Color.hawayaTealTint : Color.hawayaSurface, in: RoundedRectangle(cornerRadius: 20))
            .overlay(RoundedRectangle(cornerRadius: 20)
                .stroke(isSelected ? Color.hawayaTeal : Color.hawayaBorder, lineWidth: isSelected ? 2 : 1.5))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

#Preview {
    NavigationStack { SignUpView() }
}
