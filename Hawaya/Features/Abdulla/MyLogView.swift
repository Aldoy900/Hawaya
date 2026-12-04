//
//  MyLogView.swift
//  Hawaya · Owner: Abdulla Albuti (202401334) · F7 Hobby log and badges
//
//  Sprint 3: My Log shows the user's stats, a grid of earned and locked
//  badges, and the activities they have completed.
//  Sprint 4: badges unlock from the log, tapping a badge shows how to earn
//  it, "Log activity" adds a completed activity, and progress can be shared.
//

import SwiftUI

struct MyLogView: View {
    @Environment(HobbyLog.self) private var log

    /// The badge whose details sheet is open.
    @State private var selectedBadge: Badge?
    /// Badges unlocked by the last logged activity, shown in an alert.
    @State private var newlyUnlocked: [Badge] = []

    private var unlockTitle: String {
        newlyUnlocked.count == 1 ? "Badge unlocked!" : "Badges unlocked!"
    }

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
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                ShareLink(item: log.shareText) {
                    Image(systemName: "square.and.arrow.up")
                }
                .accessibilityLabel("Share progress")
            }
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    ForEach(SampleData.activities) { activity in
                        Button(activity.title) {
                            newlyUnlocked = log.logActivity(activity)
                        }
                    }
                } label: {
                    Label("Log activity", systemImage: "plus")
                }
            }
        }
        .sheet(item: $selectedBadge) { badge in
            BadgeDetailView(badge: badge)
                .environment(log)
                .presentationDetents([.medium])
        }
        .alert(
            unlockTitle,
            isPresented: Binding(
                get: { !newlyUnlocked.isEmpty },
                set: { if !$0 { newlyUnlocked = [] } }
            )
        ) {
            Button("Nice!") { newlyUnlocked = [] }
        } message: {
            Text("You earned " + newlyUnlocked.map(\.name).joined(separator: " and ") + ".")
        }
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
            Text("Tap a badge to see how to earn it.")
                .font(.subheadline)
                .foregroundStyle(Color.hawayaMuted)
            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(log.badges) { badge in
                    Button {
                        selectedBadge = badge
                    } label: {
                        BadgeTile(badge: badge, isEarned: log.isEarned(badge))
                    }
                    .buttonStyle(.plain)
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
    let isEarned: Bool

    var body: some View {
        VStack(spacing: 8) {
            ZStack(alignment: .bottomTrailing) {
                Image(systemName: badge.symbol)
                    .font(.title2)
                    .foregroundStyle(isEarned ? Color.white : Color.hawayaMuted)
                    .frame(width: 60, height: 60)
                    .background(isEarned ? Color.hawayaTeal : Color(hex: "E6E2DB"), in: Circle())
                if !isEarned {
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
                .foregroundStyle(isEarned ? Color.hawayaInk : Color.hawayaMuted)
                .lineLimit(2, reservesSpace: true)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(Color.white, in: RoundedRectangle(cornerRadius: 16))
        .accessibilityElement(children: .combine)
        .accessibilityValue(isEarned ? "Earned" : "Locked")
    }
}

#Preview {
    NavigationStack {
        MyLogView()
    }
    .environment(HobbyLog())
}
