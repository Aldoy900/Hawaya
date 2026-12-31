//
//  VerifyEmailView.swift
//  Hawaya · Owner: Yousif Aldoy (202404213) · Sprint 3 · Feature F1 (vendor verification)
//
//  Step 2 for a Provider: tap the link Firebase emailed them.
//  "I've verified" asks Firebase again; then the request goes to a supervisor.
//

import SwiftUI

struct VerifyEmailView: View {
    @State private var session = UserSession.shared
    @State private var isChecking = false
    @State private var message: String?
    @State private var isError = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                AuthHeader(title: "Check your email",
                           subtitle: "Step 2 of 3: verify your email, then a supervisor reviews your business",
                           icon: "envelope.badge")

                Label {
                    Text("We sent a verification link to **\(session.email)**. Open it on this phone, then come back.")
                } icon: {
                    Image(systemName: "envelope").foregroundStyle(Color.hawayaTeal)
                }
                .hawayaCard()

                if let message {
                    if isError {
                        FormErrorBanner(message: message)
                    } else {
                        Text(message).font(.footnote).foregroundStyle(Color.hawayaMuted)
                    }
                }

                LoadingButton(title: "I've verified my email", isLoading: isChecking, action: check)

                Button("Resend email", action: resend)
                    .buttonStyle(.hawayaSecondary)

                if !AuthService.isFirebaseOn {
                    Button("Skip for now (Firebase not set up)") { session.skipVerificationForDemo() }
                        .font(.footnote)
                        .foregroundStyle(Color.hawayaMuted)
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
            }
            .padding(20)
            .readableWidth()
        }
        .background(Color.hawayaBackground)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button("Sign out") { session.signOut() }
            }
        }
    }

    private func check() {
        isChecking = true
        message = nil
        Task {
            do {
                let verified = try await session.refreshVerification()   // AppRootView moves on when true
                if !verified {
                    isError = true
                    message = "Not verified yet. Tap the link in the email, then try again."
                }
            } catch {
                isError = true
                message = error.localizedDescription
            }
            isChecking = false
        }
    }

    private func resend() {
        Task {
            do {
                try await AuthService.sendVerificationEmail()
                isError = false
                message = "Sent again. It can take a minute, and may be in Junk."
            } catch {
                isError = true
                message = error.localizedDescription
            }
        }
    }
}

#Preview {
    NavigationStack { VerifyEmailView() }
}
