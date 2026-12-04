//
//  MyLogView.swift
//  Hawaya · Owner: Abdulla Albuti (202401334) · F7 Hobby log and badges
//
//  Sprint 3: My Log shows the user's stats, a grid of earned and locked
//  badges, and the activities they have completed.
//

import SwiftUI

struct MyLogView: View {
    @Environment(HobbyLog.self) private var log

    /// Three badges per row.
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 12), count: 3)

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                statsSection
                badgeSection
                historySection
            }
            .padding(20)
        }
        .background(Color.hawayaBackground)
        .navigationTitle("My Log")
    }

    // MARK: - Sections

    /// Four numbers that sum up the user's progress.
    private var statsSection: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
            StatTile(value: "\(log.activityCount)", label: "Activities", symbol: "checkmark.circle.fill")
            StatTile(value: log.totalHours.formatted(.number.precision(.fractionLength(0...1))),
                     label: "Hours", symbol: "clock.fill")
            StatTile(value: "\(log.hobbyCount)", label: "Hobbies tried", symbol: "sparkles")
            StatTile(value: "\(log.earnedBadgeCount)/\(log.badges.count)", label: "Badges", symbol: "medal.fill")
        }
    }

    /// Earned badges in colour, locked badges greyed out with a lock.
    private var badgeSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Badges")
                .font(.title3.bold())
                .foregroundStyle(Color.hawayaInk)
            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(log.badges) { badge in
                    BadgeTile(badge: badge)
                }
            }
        }
    }

    /// The activities the user has done, newest first.
    private var historySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Completed")
                .font(.title3.bold())
                .foregroundStyle(Color.hawayaInk)
            if log.entries.isEmpty {
                Text("Nothing logged yet. Book an activity to start your log.")
                    .foregroundStyle(Color.hawayaMuted)
            }
            ForEach(log.entries) { entry in
                HStack(spacing: 12) {
                    Image(systemName: entry.symbol)
                        .foregroundStyle(Color.hawayaInk)
                        .frame(width: 44, height: 44)
                        .background(Color(hex: entry.colorHex), in: RoundedRectangle(cornerRadius: 12))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(entry.activityTitle)
                            .font(.headline)
                            .foregroundStyle(Color.hawayaInk)
                        Text("\(entry.hobby) · \(entry.area)")
                            .font(.subheadline)
                            .foregroundStyle(Color.hawayaMuted)
                    }
                    Spacer()
                    Text(entry.date, format: .dateTime.day().month(.abbreviated))
                        .font(.caption)
                        .foregroundStyle(Color.hawayaMuted)
                }
                .hawayaCard(padding: 12)
            }
        }
    }
}

/// One number in the stats grid, e.g. "4 Activities".
struct StatTile: View {
    let value: String
    let label: String
    let symbol: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Image(systemName: symbol)
                .foregroundStyle(Color.hawayaTeal)
            Text(value)
                .font(.title.bold())
                .foregroundStyle(Color.hawayaInk)
            Text(label)
                .font(.subheadline)
                .foregroundStyle(Color.hawayaMuted)
        }
        .hawayaCard()
        .accessibilityElement(children: .combine)
    }
}

/// One badge in the grid.
struct BadgeTile: View {
    let badge: Badge

    var body: some View {
        VStack(spacing: 8) {
            ZStack(alignment: .bottomTrailing) {
                Image(systemName: badge.symbol)
                    .font(.title2)
                    .foregroundStyle(badge.isEarned ? Color.white : Color.hawayaMuted)
                    .frame(width: 60, height: 60)
                    .background(badge.isEarned ? Color.hawayaTeal : Color(hex: "E6E2DB"), in: Circle())
                if !badge.isEarned {
                    Image(systemName: "lock.fill")
                        .font(.caption)
                        .foregroundStyle(Color.hawayaMuted)
                        .padding(5)
                        .background(Color.white, in: Circle())
                }
            }
            Text(badge.name)
                .font(.caption.weight(.semibold))
                .multilineTextAlignment(.center)
                .foregroundStyle(badge.isEarned ? Color.hawayaInk : Color.hawayaMuted)
                .lineLimit(2, reservesSpace: true)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(Color.white, in: RoundedRectangle(cornerRadius: 16))
        .accessibilityElement(children: .combine)
        .accessibilityValue(badge.isEarned ? "Earned" : "Locked")
    }
}

#Preview {
    NavigationStack {
        MyLogView()
    }
    .environment(HobbyLog())
}
