//
//  HawayaApp.swift
//  Hawaya · Owner: Yousif Aldoy (202404213) · Sprint 2
//
//  The app's starting point. AppRootView shows sign-up first if nobody is
//  signed in, otherwise the tab bar.
//

import SwiftUI

@main
struct HawayaApp: App {
    var body: some Scene {
        WindowGroup {
            AppRootView()
                .tint(Color.hawayaTeal)
        }
    }
}
