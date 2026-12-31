//
//  BadgeDetailView.swift
//  Hawaya · Owner: Abdulla Albuti (202401334) · F7 Hobby log and badges
//
//  The sheet that opens when a badge is tapped.
//  Sprint 3: shows all 5 levels of the badge (Bronze → Diamond), which
//  ones are reached, and how far the user is from the next one.
//

import SwiftUI

struct BadgeDetailView: View {
    let badge: Badge

    @Environment(HobbyLog.self) private var log
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let level = log.level(of: badge)
        let value = log.value(for: badge.metric)

        ScrollView {
            VStack(spacing: 16) {
                BadgeTile(badge: badge, level: level, progress: 1)
                    .frame(width: 130)
                    .padding(.top, 8)

                Text(badge.counts)
                    .font(.subheadline)
                    .foregroundStyle(Color.hawayaMuted)

                if let next = log.nextTarget(for: badge) {
                    Text("\(value) so far · \(next - value) more for \(Badge.levelNames[level])")
                        .font(.headline)
                        .foregroundStyle(Color.hawayaInk)
                } else {
                    Text("Diamond reached. You've maxed out this badge!")
                        .font(.headline)
                        .foregroundStyle(Color.hawayaTeal)
                }

                // The 5 levels as a ladder.
                VStack(spacing: 8) {
                    ForEach(Array(badge.targets.enumerated()), id: \.offset) { index, target in
                        let reached = index < level
                        HStack(spacing: 12) {
                            Image(systemName: reached ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(reached ? Color(hex: Badge.levelColors[index]) : Color.hawayaBorder)
                                .font(.title3)
                            Text(Badge.levelNames[index])
                                .font(.headline)
                                .foregroundStyle(reached ? Color.hawayaInk : Color.hawayaMuted)
                            Spacer()
                            Text("\(target)")
                                .font(.subheadline.monospacedDigit())
                                .foregroundStyle(Color.hawayaMuted)
                        }
                        .padding(12)
                        .background(Color.hawayaSurface, in: RoundedRectangle(cornerRadius: 12))
                        .accessibilityElement(children: .combine)
                        .accessibilityValue(reached ? "Reached" : "Not reached")
                    }
                }

                Button("Close") { dismiss() }
                    .buttonStyle(.hawayaSecondary)
                    .padding(.top, 8)
            }
            .padding(24)
            .readableWidth()
        }
        .background(Color.hawayaBackground)
    }
}

#Preview {
    BadgeDetailView(badge: Badge.all[1])
        .environment(HobbyLog())
}
