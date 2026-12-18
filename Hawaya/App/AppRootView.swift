//
//  AppRootView.swift
//  Hawaya · Owner: Yousif Aldoy (202404213) · Sprint 2, updated Sprint 3
//
//  Decides what the app shows, using UserSession.stage:
//  Log in (and Sign up) → interests for Explorers, or for Providers:
//  business details → verify email → wait for a supervisor → the tab bar.
//  This lives in a View (not in the App struct) so SwiftUI redraws it as soon
//  as UserSession changes.
//

import SwiftUI

struct AppRootView: View {
    @State private var session = UserSession.shared

    var body: some View {
        Group {
            switch session.stage {
            case .logIn:
                NavigationStack { LoginView() }
            case .onboarding:
                NavigationStack { OnboardingView() }
            case .vendorDetails:
                NavigationStack { VendorDetailsView() }
            case .verifyEmail:
                NavigationStack { VerifyEmailView() }
            case .awaitingApproval:
                NavigationStack { ApprovalPendingView() }
            case .ready:
                RootTabView()
            }
        }
        .animation(.default, value: session.stage)
    }
}

#Preview {
    AppRootView()
}
