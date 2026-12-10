//
//  SignUpView.swift
//  Hawaya · Owner: Yousif Aldoy (202404213) · Sprint 2 · Feature F1
//
//  First screen of the app: pick a role, enter name, email and password,
//  then create the account. Wrong input shows a red message under the field.
//

import SwiftUI

struct SignUpView: View {
    @State private var session = UserSession.shared

    @State private var role: UserRole = .explorer
    @State private var name = ""
    @State private var email = ""
    @State private var password = ""
    @State private var isSigningIn = false      // false = create account, true = sign in
    @State private var showErrors = false        // errors only appear after the first tap
    @State private var goToOnboarding = false

    // MARK: Validation

    private var nameError: String? {
        !isSigningIn && name.trimmingCharacters(in: .whitespaces).isEmpty ? "Please enter your name." : nil
    }
    private var emailError: String? {
        email.contains("@") && email.contains(".") ? nil : "Enter a valid email, like name@example.com."
    }
    private var passwordError: String? {
        password.count >= 8 ? nil : "Password needs at least 8 characters."
    }
    private var isValid: Bool { nameError == nil && emailError == nil && passwordError == nil }

    // MARK: Screen

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header

                if !isSigningIn {
                    Text("I want to…").font(.headline)
                    ForEach([UserRole.explorer, .provider, .host]) { option in
                        RoleCard(role: option, isSelected: role == option) { role = option }
                    }
                    field("Name", text: $name, error: nameError)
                        .textContentType(.name)
                }

                field("Email", text: $email, error: emailError)
                    .textContentType(.emailAddress)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)

                VStack(alignment: .leading, spacing: 4) {
                    SecureField("Password", text: $password)
                        .textContentType(isSigningIn ? .password : .newPassword)
                        .modifier(InputBox())
                    errorText(passwordError)
                }

                Button(isSigningIn ? "Sign in" : "Create account", action: submit)
                    .buttonStyle(.hawayaPrimary)
                    .padding(.top, 4)

                Button(isSigningIn ? "I need a new account" : "I already have an account") {
                    isSigningIn.toggle()
                    showErrors = false
                }
                .font(.headline)
                .frame(maxWidth: .infinity, minHeight: 44)
            }
            .padding(20)
        }
        .background(Color.hawayaBackground)
        .navigationDestination(isPresented: $goToOnboarding) { OnboardingView() }
    }

    private var header: some View {
        VStack(spacing: 6) {
            Image(systemName: "sparkles")
                .font(.system(size: 30, weight: .semibold))
                .foregroundStyle(Color(hex: "F2C98A"))
                .frame(width: 64, height: 64)
                .background(Color.hawayaTeal, in: RoundedRectangle(cornerRadius: 16))
                .accessibilityHidden(true)
            Text("Hawaya").font(.largeTitle.bold())
            Text("Discover and book hobbies in Bahrain")
                .font(.subheadline)
                .foregroundStyle(Color.hawayaMuted)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 24)
    }

    private func field(_ title: String, text: Binding<String>, error: String?) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            TextField(title, text: text).modifier(InputBox())
            errorText(error)
        }
    }

    @ViewBuilder
    private func errorText(_ message: String?) -> some View {
        if showErrors, let message {
            Text(message)
                .font(.footnote)
                .foregroundStyle(Color.hawayaError)
        }
    }

    // MARK: Actions

    private func submit() {
        showErrors = true
        guard isValid else { return }
        if isSigningIn {
            session.signIn(email: email)
        } else {
            session.signUp(name: name, email: email, role: role)
            if role == .explorer { goToOnboarding = true }
        }
    }
}

/// White box with a light border used for every text field.
struct InputBox: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(.horizontal, 16)
            .frame(minHeight: 56)
            .background(Color.white, in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.hawayaBorder, lineWidth: 1.5))
    }
}

/// One of the three "I want to…" choices.
private struct RoleCard: View {
    let role: UserRole
    let isSelected: Bool
    let action: () -> Void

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
                    Text(role == .explorer ? "Find things to do" : role == .provider ? "List my activities" : "Host free meetups")
                        .font(.headline)
                    Text(subtitle).font(.footnote).foregroundStyle(Color.hawayaMuted)
                }
                Spacer()
                Image(systemName: isSelected ? "largecircle.fill.circle" : "circle")
                    .font(.title2)
                    .foregroundStyle(isSelected ? Color.hawayaTeal : Color.hawayaBorder)
            }
            .padding(.horizontal, 16)
            .frame(minHeight: 76)
            .background(isSelected ? Color(hex: "F0F7F6") : Color.white, in: RoundedRectangle(cornerRadius: 20))
            .overlay(RoundedRectangle(cornerRadius: 20).stroke(isSelected ? Color.hawayaTeal : Color.hawayaBorder, lineWidth: isSelected ? 2 : 1.5))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

#Preview {
    NavigationStack { SignUpView() }
}
