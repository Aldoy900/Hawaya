//
//  Theme.swift
//  Hawaya · Owner: Yousif Aldoy (202404213) · Sprint 1, colours added Sprint 3
//
//  Colours and button styles copied from the Figma style guide, so every
//  member's screens look the same without depending on each other.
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

    static let hawayaTeal = Color(hex: "0E6B66")        // main buttons, selected items
    static let hawayaTealLight = Color(hex: "E2EFED")   // secondary buttons, highlights
    static let hawayaBackground = Color(hex: "F4F1EC")  // screen background
    static let hawayaInk = Color(hex: "1D1B18")         // main text
    static let hawayaMuted = Color(hex: "5F5A52")       // secondary text
    static let hawayaBorder = Color(hex: "E1DCD3")      // outlines
    static let hawayaCoral = Color(hex: "E0603F")       // hearts, stars
    static let hawayaError = Color(hex: "B42318")       // errors, destructive actions
    static let hawayaErrorLight = Color(hex: "FCEBE7")
    // Sprint 3: named so login, sign-up and provider screens use the same colours
    static let hawayaSurface = Color.white              // cards and text fields
    static let hawayaTealTint = Color(hex: "F0F7F6")    // selected card background
    static let hawayaSand = Color(hex: "F2C98A")        // logo sparkle
    static let hawayaSuccess = Color(hex: "1E7B4A")     // approved badge
    static let hawayaSuccessLight = Color(hex: "E3F2E9")
}

/// The big full-width teal button (56 pt tall), e.g. "Create account".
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
                .frame(maxWidth: .infinity, minHeight: 56)
                .foregroundStyle(isEnabled ? Color.white : Color.hawayaMuted)
                .background(isEnabled ? Color.hawayaTeal : Color(hex: "E6E2DB"), in: Capsule())
                .opacity(configuration.isPressed ? 0.8 : 1)
        }
    }
}

/// The light teal button, e.g. "Get directions".
struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .frame(maxWidth: .infinity, minHeight: 52)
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
    /// White rounded card used across the app.
    func hawayaCard(padding: CGFloat = 16) -> some View {
        self
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.white, in: RoundedRectangle(cornerRadius: 20))
    }
}
