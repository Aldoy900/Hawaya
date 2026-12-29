//
//  HawayaApp.swift
//  Hawaya · Owner: Yousif Aldoy (202404213) · Sprint 2, updated Sprint 3
//
//  The app's starting point. Sprint 3: connects to Firebase first, then
//  AppRootView shows Log in or the tab bar.
//

import SwiftUI

@main
struct HawayaApp: App {
    init() {
        AuthService.configure()
    }

    var body: some Scene {
        WindowGroup {
            AppRootView()
                .tint(Color.hawayaTeal)
                // The colours are made for light mode, so dark mode would hide some text.
                .preferredColorScheme(.light)
        }
    }
}
