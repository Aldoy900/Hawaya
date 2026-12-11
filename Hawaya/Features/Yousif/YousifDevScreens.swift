//
//  YousifDevScreens.swift
//  Hawaya · Owner: Yousif Aldoy (202404213) · Sprint 2
//
//  Yousif's buttons in the Developer menu.
//

import SwiftUI

struct YousifDevScreens: View {
    @State private var session = UserSession.shared

    var body: some View {
        NavigationLink("F1 · Sign-up screen") { SignUpView() }
        NavigationLink("F1 · Interests onboarding") { OnboardingView(isEditing: true) }   // Save closes it
        Button("Sign out (back to sign-up)", role: .destructive) { session.signOut() }
    }
}
