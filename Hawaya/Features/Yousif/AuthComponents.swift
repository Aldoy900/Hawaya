//
//  AuthComponents.swift
//  Hawaya · Owner: Yousif Aldoy (202404213) · Sprint 3 · Feature F1
//
//  Pieces shared by Log in, Sign up and the provider screens, so they all have
//  the same logo, fields, colours and error messages.
//

import SwiftUI

/// Logo, title and one line under it, at the top of each account screen.
struct AuthHeader: View {
    let title: String
    let subtitle: String
    /// An SF Symbol for this screen. Without one, the app's logo is shown.
    var icon: String? = nil

    var body: some View {
        VStack(spacing: 8) {
            Group {
                if let icon {
                    Image(systemName: icon)
                        .font(.system(size: 30, weight: .semibold))
                        .foregroundStyle(Color.hawayaSand)
                } else {
                    Image("Logo").resizable().scaledToFit().padding(10)
                }
            }
            .frame(width: 64, height: 64)
            .background(Color.hawayaTealFill, in: RoundedRectangle(cornerRadius: 16))
            .accessibilityHidden(true)
            Text(title)
                .font(.largeTitle.bold())
                .foregroundStyle(Color.hawayaInk)
                .multilineTextAlignment(.center)
            Text(subtitle)
                .font(.subheadline)
                .foregroundStyle(Color.hawayaMuted)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 24)
        .padding(.bottom, 8)
    }
}

/// A labelled text field with an icon, and a red message under it when wrong.
struct AuthField: View {
    enum Kind { case text, email, phone, number, password, newPassword }

    let label: String
    let icon: String
    @Binding var text: String
    var kind: Kind = .text
    var error: String? = nil

    @State private var showPassword = false
    private var isPassword: Bool { kind == .password || kind == .newPassword }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.hawayaInk)

            HStack(spacing: 12) {
                Image(systemName: icon)
                    .foregroundStyle(error == nil ? Color.hawayaMuted : Color.hawayaError)
                    .frame(width: 22)
                    .accessibilityHidden(true)
                input
                if isPassword {
                    Button {
                        showPassword.toggle()
                    } label: {
                        Image(systemName: showPassword ? "eye.slash" : "eye")
                            .foregroundStyle(Color.hawayaMuted)
                            .frame(width: 44, height: 44)
                    }
                    .accessibilityLabel(showPassword ? "Hide password" : "Show password")
                }
            }
            .padding(.horizontal, 16)
            .frame(minHeight: 56)
            .background(Color.hawayaSurface, in: RoundedRectangle(cornerRadius: 16))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(error == nil ? Color.hawayaBorder : Color.hawayaError, lineWidth: 1.5)
            )

            if let error {
                Label(error, systemImage: "exclamationmark.circle")
                    .font(.footnote)
                    .foregroundStyle(Color.hawayaError)
            }
        }
    }

    @ViewBuilder
    private var input: some View {
        switch kind {
        case .password, .newPassword:
            Group {
                if showPassword {
                    TextField(label, text: $text)
                } else {
                    SecureField(label, text: $text)
                }
            }
            .textContentType(kind == .password ? .password : .newPassword)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
        case .email:
            // Verbatim, or SwiftUI turns the example address into a blue link.
            TextField(text: $text, prompt: Text(verbatim: "name@example.com")) { Text(label) }
                .textContentType(.emailAddress)
                .keyboardType(.emailAddress)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
        case .phone:
            TextField("3xxx xxxx", text: $text)
                .textContentType(.telephoneNumber)
                .keyboardType(.phonePad)
        case .number:
            TextField(label, text: $text)
                .keyboardType(.numbersAndPunctuation)
                .autocorrectionDisabled()
        case .text:
            TextField(label, text: $text)
        }
    }
}

/// A red box in a form for errors from Firebase, e.g. wrong password.
struct FormErrorBanner: View {
    let message: String

    var body: some View {
        Label(message, systemImage: "exclamationmark.triangle.fill")
            .font(.subheadline)
            .foregroundStyle(Color.hawayaError)
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.hawayaErrorLight, in: RoundedRectangle(cornerRadius: 14))
    }
}

/// A small coloured pill for a provider's status.
struct VendorStatusBadge: View {
    let status: VendorStatus

    private var text: String {
        switch status {
        case .pending: "Waiting for approval"
        case .approved: "Approved provider"
        case .rejected: "Not approved"
        }
    }
    private var icon: String {
        switch status {
        case .pending: "clock"
        case .approved: "checkmark.seal.fill"
        case .rejected: "xmark.octagon"
        }
    }
    private var colors: (Color, Color) {
        switch status {
        case .pending: (Color.hawayaTeal, Color.hawayaTealLight)
        case .approved: (Color.hawayaSuccess, Color.hawayaSuccessLight)
        case .rejected: (Color.hawayaError, Color.hawayaErrorLight)
        }
    }

    var body: some View {
        Label(text, systemImage: icon)
            .font(.footnote.weight(.semibold))
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .foregroundStyle(colors.0)
            .background(colors.1, in: Capsule())
    }
}

/// The main button with a spinner while Firebase is working.
struct LoadingButton: View {
    let title: String
    let isLoading: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            if isLoading {
                ProgressView().tint(Color.hawayaTeal)
            } else {
                Text(title)
            }
        }
        .buttonStyle(.hawayaPrimary)
        .disabled(isLoading)
    }
}

/// Simple checks shared by the account screens.
enum Validate {
    static func email(_ email: String) -> String? {
        let parts = email.trimmingCharacters(in: .whitespaces).split(separator: "@")
        guard parts.count == 2, parts[1].contains("."), !parts[0].isEmpty else {
            return "Enter a valid email, like name@example.com."
        }
        return nil
    }

    static func password(_ password: String) -> String? {
        password.count >= 8 ? nil : "Password needs at least 8 characters."
    }

    static func required(_ value: String, _ message: String) -> String? {
        value.trimmingCharacters(in: .whitespaces).isEmpty ? message : nil
    }
}
