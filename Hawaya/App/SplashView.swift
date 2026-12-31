//
//  SplashView.swift
//  Hawaya · Owner: Yousif Aldoy (202404213) · Final app
//
//  The logo shown for a moment while the app opens. It looks the same as the
//  launch screen that iOS shows first (UILaunchScreen in Info.plist), so the
//  two feel like one.
//

import SwiftUI

struct SplashView: View {
    var body: some View {
        ZStack {
            Color("LaunchBackground")
            Image("LaunchLogo")
        }
        .ignoresSafeArea()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Hawaya")
    }
}

#Preview {
    SplashView()
}
