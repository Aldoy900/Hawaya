//
//  HawayaApp.swift
//  Hawaya · Owner: Yousif Aldoy (202404213) · Sprint 2
//
//  The app's starting point. If nobody is signed in, show sign-up first;
//  otherwise show the tab bar.
//

import SwiftUI

@main
struct HawayaApp: App {
    @State private var session = UserSession.shared

    var body: some Scene {
        WindowGroup {
            Group {
                if session.isSignedIn && session.hasFinishedOnboarding {
                    RootTabView()
                } else {
                    NavigationStack { SignUpView() }
                }
            }
            .tint(Color.hawayaTeal)
            .animation(.default, value: session.isSignedIn)
        }
    }
}
