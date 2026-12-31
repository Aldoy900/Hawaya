//
//  Components.swift
//  Hawaya · Owner: Yousif Aldoy (202404213) · Sprint 1
//
//  Small reusable pieces: a selectable chip and a layout that wraps chips
//  onto new lines. Final app: the photo of an activity.
//

import SwiftUI

/// A rounded, tappable chip such as "Pottery" or "Indoor" (44 pt tall).
struct Chip: View {
    let title: String
    let isOn: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                if isOn { Image(systemName: "checkmark") }
                Text(title)
            }
            .font(.subheadline.weight(isOn ? .semibold : .medium))
            .padding(.horizontal, 16)
            .frame(minHeight: 44)
            .foregroundStyle(isOn ? Color.white : Color.hawayaInk)
            .background(isOn ? Color.hawayaTealFill : Color.hawayaSurface, in: Capsule())
            .overlay(Capsule().stroke(isOn ? Color.clear : Color.hawayaBorder, lineWidth: 1.5))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

/// Places its children left to right and wraps to a new line when full.
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        var widest: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > 0 && x + size.width > maxWidth {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
            widest = max(widest, x - spacing)
        }
        return CGSize(width: proposal.width ?? widest, height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        var y = bounds.minY
        var rowHeight: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > bounds.minX && x + size.width > bounds.maxX {
                x = bounds.minX
                y += rowHeight + spacing
                rowHeight = 0
            }
            view.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}

/// The photo of an activity. The photos in Assets are named after the hobby, so a
/// provider's listing gets one too. A hobby with no photo shows its icon instead.
/// Give it a size with `.frame(...)`, then round the corners with `.clipShape(...)`.
struct ActivityPhoto: View {
    let hobby: String
    let symbol: String
    let colorHex: String
    let iconSize: CGFloat

    init(activity: Activity, iconSize: CGFloat = 22) {
        hobby = activity.hobby
        symbol = activity.symbol
        colorHex = activity.colorHex
        self.iconSize = iconSize
    }

    /// For a provider's listing, which has no icon of its own.
    init(listing: Listing) {
        hobby = listing.hobby
        symbol = "sparkles"
        colorHex = listing.colorHex
        iconSize = 22
    }

    var body: some View {
        Color(hex: colorHex)
            .overlay {
                if let photo = UIImage(named: hobby) {
                    Image(uiImage: photo)
                        .resizable()
                        .scaledToFill()
                } else {
                    Image(systemName: symbol)
                        .font(.system(size: iconSize))
                        .foregroundStyle(Color.hawayaDarkInk)
                }
            }
            .clipped()
            .allowsHitTesting(false)     // the hidden edges of the photo can't be tapped
            .accessibilityHidden(true)   // the title next to it says the same
    }
}

/// Small grey pill such as "Indoor" or "Beginner-friendly".
struct TagPill: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(Color.hawayaDisabled, in: Capsule())
            .foregroundStyle(Color.hawayaInk)
    }
}
