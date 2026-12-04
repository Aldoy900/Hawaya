//
//  HawayaApp.swift
//  Hawaya · Owner: Yousif Aldoy (202404213) · Sprint 1
//
//  The app's starting point. Sprint 1 opens the tab bar straight away.
//

import SwiftUI

@main
struct HawayaApp: App {
    var body: some Scene {
        WindowGroup {
            RootTabView()
                .tint(Color.hawayaTeal)
        }
    }
}
