//
//  BadgeDetailView.swift
//  Hawaya · Owner: Abdulla Albuti (202401334) · F7 Hobby log and badges
//
//  Sprint 4: the sheet that opens when a badge is tapped. A locked badge
//  shows how to earn it and how close the user is; an earned badge
//  says well done.
//

import SwiftUI

struct BadgeDetailView: View {
    let badge: Badge

    @Environment(HobbyLog.self) private var log
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let earned = log.isEarned(badge)
        let current = log.progress(for: badge)
        let target = badge.rule.target

        VStack(spacing: 16) {
            BadgeTile(badge: badge, isEarned: earned)
                .frame(width: 120)

            Text(earned ? "You earned this badge!" : "Locked")
                .font(.title3.bold())
                .foregroundStyle(Color.hawayaInk)

            Text(badge.howToEarn)
                .font(.body)
                .multilineTextAlignment(.center)
                .foregroundStyle(Color.hawayaMuted)

            if !earned {
                VStack(spacing: 6) {
                    ProgressView(value: Double(current), total: Double(target))
                        .tint(Color.hawayaTeal)
                    Text("\(current) of \(target) done · \(target - current) to go")
                        .font(.subheadline)
                        .foregroundStyle(Color.hawayaMuted)
                }
                .padding(.horizontal, 24)
            }

            Spacer(minLength: 0)

            Button("Close") { dismiss() }
                .buttonStyle(.hawayaSecondary)
        }
        .padding(24)
        .background(Color.hawayaBackground)
    }
}

#Preview {
    BadgeDetailView(badge: Badge.all[3])
        .environment(HobbyLog())
}
