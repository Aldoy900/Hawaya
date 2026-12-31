//
//  Appearance.swift
//  Hawaya · Owner: Yousif Aldoy (202404213) · Final app
//
//  The look the user picked in Profile: the same as the phone, always light or
//  always dark. AppRootView uses it for the whole app.
//

import SwiftUI

enum Appearance: String, CaseIterable {
    case automatic = "Automatic"
    case light = "Light"
    case dark = "Dark"

    /// Where the choice is saved on this phone.
    static let key = "appearance"

    /// Nil means: follow the phone's own setting.
    var colorScheme: ColorScheme? {
        switch self {
        case .automatic: nil
        case .light: .light
        case .dark: .dark
        }
    }

    var symbol: String {
        switch self {
        case .automatic: "circle.lefthalf.filled"
        case .light: "sun.max.fill"
        case .dark: "moon.fill"
        }
    }
}
