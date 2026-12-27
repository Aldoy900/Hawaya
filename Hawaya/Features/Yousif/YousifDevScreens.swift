//
//  YousifDevScreens.swift
//  Hawaya · Owner: Yousif Aldoy (202404213) · Sprint 2, updated Sprint 3 and final app
//
//  Yousif's buttons in the Developer menu.
//

import SwiftUI

struct YousifDevScreens: View {
    @State private var session = UserSession.shared

    var body: some View {
        NavigationLink("F1 · Log in screen") { LoginView() }
        NavigationLink("F1 · Sign-up screen") { SignUpView() }
        NavigationLink("F1 · Interests onboarding") { OnboardingView(isEditing: true) }   // Save closes it
        NavigationLink("F1 · Vendor details form") { VendorDetailsView() }
        NavigationLink("F1 · Verify email screen") { VerifyEmailView() }
        NavigationLink("F1 · Waiting for approval") { ApprovalPendingView() }
        NavigationLink("F1 · Supervisor: vendor requests") { VendorApprovalsView() }
        NavigationLink("F2 · Discover") { DiscoverView() }
        NavigationLink("F11 · Event calendar") { EventCalendarView() }
        LabeledContent("Firebase", value: AuthService.isFirebaseOn ? "Connected" : "Local mode")
        Button("Sign out (back to log in)", role: .destructive) { session.signOut() }
    }
}
