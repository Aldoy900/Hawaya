//
//  MapActivityCard.swift
//  Hawaya – Sprint 2/3 (F3 Map)
//
//  The card shown at the bottom of the map when a pin is tapped.
//  Sprint 3: a Details button opens the Activity details screen (F4).
//  Final app: driving time, and why the activity is recommended.
//

import SwiftUI
import CoreLocation

struct MapActivityCard: View {
    let activity: Activity
    let distance: CLLocationDistance
    /// Driving time, or nil until Apple Maps answers.
    let minutes: Int?
    /// Why it suits this user, e.g. "You like Pottery".
    let reason: String
    let onDetails: () -> Void
    let onClose: () -> Void

    /// "Adliya · 2.0 km · 8 min drive"
    private var placeText: String {
        var text = "\(activity.mapArea) · \(LocationManager.format(distance))"
        if let minutes { text += " · \(minutes) min drive" }
        return text
    }

    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                Image(systemName: activity.mapIcon)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(Color.hawayaTeal)
                    .frame(width: 52, height: 52)
                    .background(Color.hawayaTeal.opacity(0.12), in: RoundedRectangle(cornerRadius: 14))

                VStack(alignment: .leading, spacing: 3) {
                    Text(activity.mapTitle)
                        .font(.headline)
                    Text(placeText)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    HStack(spacing: 6) {
                        Text(activity.mapPrice)
                        Text("·")
                        Image(systemName: "star.fill").foregroundStyle(.orange)
                        Text(String(format: "%.1f", activity.mapRating))
                    }
                    .font(.subheadline.weight(.semibold))
                    Text(reason)
                        .font(.caption)
                        .foregroundStyle(Color.hawayaTeal)
                }

                Spacer()

                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(.footnote.weight(.bold))
                        .foregroundStyle(.secondary)
                        .padding(8)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Close")
            }

            Button(action: onDetails) {
                Text("View details")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(Color.hawayaTeal, in: Capsule())
                    .foregroundStyle(.white)
            }
            .buttonStyle(.plain)
        }
        .padding(14)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 24))
    }
}
