//
//  AppRootView.swift
//  Hawaya · Owner: Yousif Aldoy (202404213) · Sprint 2
//
//  Decides what the app shows: sign-up and interests until the user has
//  finished both, then the tab bar. This lives in a View (not in the App
//  struct) so SwiftUI redraws it as soon as UserSession changes, e.g. when
//  Continue is tapped on the interests screen.
//

import SwiftUI

struct AppRootView: View {
    @State private var session = UserSession.shared

    /// Signed in and interests picked: the app is ready to use.
    private var isReady: Bool { session.isSignedIn && session.hasFinishedOnboarding }

    var body: some View {
        Group {
            if isReady {
                RootTabView()
            } else {
                NavigationStack { SignUpView() }
            }
        }
        .animation(.default, value: isReady)
    }
}

#Preview {
    AppRootView()
}
