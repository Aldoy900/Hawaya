//
//  ActivityCard.swift
//  Hawaya · Owner: Yousif Aldoy (202404213) · Sprint 3 · Feature F2
//
//  One activity in the Discover list, with a heart to save it.
//

import SwiftUI

struct ActivityCard: View {
    let activity: Activity
    let isSaved: Bool
    let onToggleSave: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack(alignment: .topTrailing) {
                Color(hex: activity.colorHex)
                    .frame(height: 150)
                    .overlay {
                        Image(systemName: activity.symbol)
                            .font(.system(size: 52))
                            .foregroundStyle(.white.opacity(0.9))
                    }
                Button(action: onToggleSave) {
                    Image(systemName: isSaved ? "heart.fill" : "heart")
                        .font(.title3)
                        .foregroundStyle(isSaved ? Color.hawayaCoral : Color.hawayaInk)
                        .frame(width: 48, height: 48)
                        .background(Color.hawayaSurface, in: Circle())
                }
                .padding(12)
                .accessibilityLabel(isSaved ? "Remove from saved" : "Save")
            }

            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    if activity.isBeginnerFriendly { TagPill(text: "Beginner-friendly") }
                    TagPill(text: activity.isIndoor ? "Indoor" : "Outdoor")
                }
                Text(activity.title).font(.title3.bold())
                Text("\(activity.provider) · \(activity.area)")
                    .font(.subheadline)
                    .foregroundStyle(Color.hawayaMuted)
                HStack {
                    if let slot = activity.nextOpenSlot {
                        Text(slot.start.formatted(.dateTime.weekday(.abbreviated).day().month().hour().minute()))
                            .font(.subheadline)
                    }
                    Spacer()
                    Text(activity.priceText).font(.headline)
                }
            }
            .padding(16)
        }
        .background(Color.hawayaSurface)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .contentShape(RoundedRectangle(cornerRadius: 20))
        .accessibilityElement(children: .contain)
    }
}
