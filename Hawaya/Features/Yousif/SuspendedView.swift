//
//  SuspendedView.swift
//  Hawaya · Owner: Yousif Aldoy (202404213) · Final app · Feature F1 (accounts)
//
//  Shown instead of the app while an admin has suspended the account (F10):
//  the reason, when it ends, and a way to check again or sign out.
//

import SwiftUI

struct SuspendedView: View {
    @State private var session = UserSession.shared
    @State private var isChecking = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                AuthHeader(title: "Account suspended",
                           subtitle: "You can't use Hawaya for now",
                           icon: "person.crop.circle.badge.exclamationmark")
                VStack(alignment: .leading, spacing: 10) {
                    LabeledContent("Reason", value: session.suspendReason)
                    if let end = session.suspendedUntil {
                        LabeledContent("Ends", value: end.formatted(date: .abbreviated, time: .shortened))
                    }
                }
                .font(.subheadline)
                .hawayaCard()
                LoadingButton(title: "Check again", isLoading: isChecking, action: check)
                Button("Sign out") { session.signOut() }
                    .buttonStyle(.hawayaSecondary)
            }
            .padding(20)
            .readableWidth()
        }
        .background(Color.hawayaBackground)
    }

    private func check() {
        isChecking = true
        Task {
            await session.refreshSuspension()   // AppRootView opens the app if it was lifted
            isChecking = false
        }
    }
}

#Preview {
    SuspendedView()
}
