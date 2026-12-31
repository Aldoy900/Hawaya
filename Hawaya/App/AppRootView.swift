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
    @Environment(\.scenePhase) private var scenePhase
    @State private var showSplash = true
    /// Light, dark or automatic, picked in Profile.
    @AppStorage(Appearance.key) private var appearance = Appearance.automatic

    var body: some View {
        Group {
            switch session.stage {
            case .logIn:
                NavigationStack { LoginView() }
            case .suspended:
                SuspendedView()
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
        .preferredColorScheme(appearance.colorScheme)
        .overlay {
            if showSplash { SplashView().transition(.opacity) }
        }
        .task {
            try? await Task.sleep(for: .seconds(1.2))
            withAnimation { showSplash = false }
        }
        // Each time the app opens, check if an admin suspended this account.
        .onChange(of: scenePhase, initial: true) {
            if scenePhase == .active {
                Task { await session.refreshSuspension() }
            }
        }
    }
}

#Preview {
    AppRootView()
}
