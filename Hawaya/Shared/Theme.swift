//
//  Theme.swift
//  Hawaya · Owner: Yousif Aldoy (202404213) · Sprint 1, colours added Sprint 3
//
//  Colours and button styles copied from the Figma style guide, so every
//  member's screens look the same without depending on each other.
//  Final app: every colour also has a version for dark mode.
//

import SwiftUI

extension Color {
    /// Makes a colour from a hex string such as "0E6B66".
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet(charactersIn: "#"))
        var value: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&value)
        self.init(
            red: Double((value >> 16) & 0xFF) / 255,
            green: Double((value >> 8) & 0xFF) / 255,
            blue: Double(value & 0xFF) / 255
        )
    }

    /// A colour with one version for light mode and one for dark mode.
    init(light: String, dark: String) {
        let lightColor = UIColor(Color(hex: light))
        let darkColor = UIColor(Color(hex: dark))
        self.init(uiColor: UIColor { @Sendable traits in
            traits.userInterfaceStyle == .dark ? darkColor : lightColor
        })
    }

    static let hawayaTeal = Color(light: "0E6B66", dark: "6FC7BF")        // links, icons, selected outlines
    static let hawayaTealFill = Color(light: "0E6B66", dark: "14807A")    // behind white text: buttons, selected items
    static let hawayaTealLight = Color(light: "E2EFED", dark: "1D3B39")   // secondary buttons, highlights
    static let hawayaBackground = Color(light: "F4F1EC", dark: "151412")  // screen background
    static let hawayaSurface = Color(light: "FFFFFF", dark: "24221F")     // cards and text fields
    static let hawayaInk = Color(light: "1D1B18", dark: "F4F1EC")         // main text
    static let hawayaMuted = Color(light: "5F5A52", dark: "B5AEA3")       // secondary text
    static let hawayaBorder = Color(light: "E1DCD3", dark: "403C36")      // outlines
    static let hawayaDisabled = Color(light: "E6E2DB", dark: "3A3732")    // buttons that can't be tapped, locked badges
    static let hawayaCoral = Color(light: "E0603F", dark: "F07F62")       // hearts, stars
    static let hawayaError = Color(light: "B42318", dark: "F2786B")       // errors, destructive actions
    static let hawayaErrorFill = Color(hex: "B42318")                     // behind white text
    static let hawayaErrorLight = Color(light: "FCEBE7", dark: "42201B")
    static let hawayaTealTint = Color(light: "F0F7F6", dark: "1B2C2A")    // selected card background
    static let hawayaSand = Color(hex: "F2C98A")                          // logo star
    static let hawayaSuccess = Color(light: "1E7B4A", dark: "6CCB95")     // approved badge
    static let hawayaSuccessLight = Color(light: "E3F2E9", dark: "1C3A2A")
    /// Icons on an activity's own colour, which is light in both modes.
    static let hawayaDarkInk = Color(hex: "1D1B18")
}

/// The big teal button (56 pt tall), e.g. "Create account".
struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        StyledLabel(configuration: configuration)
    }

    private struct StyledLabel: View {
        let configuration: ButtonStyleConfiguration
        @Environment(\.isEnabled) private var isEnabled

        var body: some View {
            configuration.label
                .font(.headline)
                .frame(maxWidth: 660, minHeight: 56)
                .foregroundStyle(isEnabled ? Color.white : Color.hawayaMuted)
                .background(isEnabled ? Color.hawayaTealFill : Color.hawayaDisabled, in: Capsule())
                .opacity(configuration.isPressed ? 0.8 : 1)
        }
    }
}

/// The light teal button, e.g. "Get directions".
struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .frame(maxWidth: 660, minHeight: 52)
            .foregroundStyle(Color.hawayaTeal)
            .background(Color.hawayaTealLight, in: Capsule())
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

extension ButtonStyle where Self == PrimaryButtonStyle {
    static var hawayaPrimary: PrimaryButtonStyle { PrimaryButtonStyle() }
}

extension ButtonStyle where Self == SecondaryButtonStyle {
    static var hawayaSecondary: SecondaryButtonStyle { SecondaryButtonStyle() }
}

extension View {
    /// Keeps a screen's content easy to read on an iPad: no wider than `width`,
    /// in the middle. It changes nothing on an iPhone.
    func readableWidth(_ width: CGFloat = 700) -> some View {
        frame(maxWidth: width).frame(maxWidth: .infinity)
    }

    /// Rounded card used across the app, white in light mode.
    func hawayaCard(padding: CGFloat = 16) -> some View {
        self
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.hawayaSurface, in: RoundedRectangle(cornerRadius: 20))
    }
}
