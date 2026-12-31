//
//  MyLogView.swift
//  Hawaya · Owner: Abdulla Albuti (202401334) · F7 Hobby log and badges
//
//  My Log: the user's progress and the reasons to keep going.
//  Sprint 3 layout, top to bottom:
//  1. Level card: Explorer level, XP bar and week streak
//  2. This week's challenge, which changes every week
//  3. Next up: an activity suggestion that moves the user forward
//  4. Stats
//  5. Badges, each with 5 levels (tap one for details)
//  6. Completed activities
//  The share button makes a progress image that can go to any app
//  (Instagram, WhatsApp, Snapchat, X, Messages…).
//  Sprint 4: checked-in bookings are added by themselves and marked Verified,
//  Next up leads to booking, and + adds a past activity by hand.
//

import SwiftUI

struct MyLogView: View {
    @Environment(HobbyLog.self) private var log
    @Environment(BookingStore.self) private var bookingStore

    /// The badge whose details sheet is open.
    @State private var selectedBadge: Badge?
    /// What the last logged activity unlocked, shown in an alert.
    @State private var milestones: [LogMilestone] = []
    @State private var showShare = false
    @State private var showAddPast = false

    private let badgeColumns = Array(repeating: GridItem(.flexible(), spacing: 12), count: 3)

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                LevelCard()
                ChallengeCard()
                if let suggestion = log.nextSuggestion {
                    NextUpCard(activity: suggestion.activity, reason: suggestion.reason)
                }
                statsSection
                badgeSection
                historySection
            }
            .padding(20)
            .readableWidth()
        }
        .background(Color.hawayaBackground)
        .navigationTitle("My Log")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showShare = true
                } label: {
                    Image(systemName: "square.and.arrow.up")
                }
                .accessibilityLabel("Share progress")
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button { showAddPast = true } label: {
                    Label("Add a past activity", systemImage: "plus")
                }
            }
        }
        .sheet(isPresented: $showAddPast) {
            AddPastActivityView()
                .environment(log)
        }
        // Bookings the user checked in to join the log by themselves.
        .onAppear { milestones = log.addCompleted(bookingStore.completed) }
        .task { await log.loadFromFirebase() }
        .sheet(item: $selectedBadge) { badge in
            BadgeDetailView(badge: badge)
                .environment(log)
                .presentationDetents([.medium, .large])
        }
        .sheet(isPresented: $showShare) {
            ShareProgressView()
                .environment(log)
        }
        .alert(
            "Nice work!",
            isPresented: Binding(
                get: { !milestones.isEmpty },
                set: { if !$0 { milestones = [] } }
            )
        ) {
            Button("Share it") {
                milestones = []
                showShare = true
            }
            Button("OK", role: .cancel) { milestones = [] }
        } message: {
            Text(milestones.map(\.text).joined(separator: "\n"))
        }
    }

    // MARK: - Sections

    private var statsSection: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
            StatTile(value: "\(log.activityCount)", label: "Activities", symbol: "checkmark.circle.fill")
            StatTile(value: log.totalHours.formatted(.number.precision(.fractionLength(0...1))),
                     label: "Hours", symbol: "clock.fill")
            StatTile(value: "\(log.hobbyCount)", label: "Hobbies tried", symbol: "sparkles")
            StatTile(value: "\(log.badgeLevelsEarned)/\(log.maxBadgeLevels)", label: "Badge levels", symbol: "medal.fill")
        }
    }

    private var badgeSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Badges")
                .font(.title3.bold())
                .foregroundStyle(Color.hawayaInk)
            Text("Every badge has 5 levels, from Bronze to Diamond. Tap one to see the next level.")
                .font(.subheadline)
                .foregroundStyle(Color.hawayaMuted)
            LazyVGrid(columns: badgeColumns, spacing: 12) {
                ForEach(Badge.all) { badge in
                    Button {
                        selectedBadge = badge
                    } label: {
                        BadgeTile(badge: badge, level: log.level(of: badge), progress: progress(of: badge))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    /// 0…1 towards the badge's next level (1 at Diamond).
    private func progress(of badge: Badge) -> Double {
        guard let next = log.nextTarget(for: badge) else { return 1 }
        let level = log.level(of: badge)
        let previous = level == 0 ? 0 : badge.targets[level - 1]
        let value = log.value(for: badge.metric)
        return Double(value - previous) / Double(max(next - previous, 1))
    }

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
                        .foregroundStyle(Color.hawayaDarkInk)
                        .frame(width: 44, height: 44)
                        .background(Color(hex: entry.colorHex), in: RoundedRectangle(cornerRadius: 12))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(entry.activityTitle)
                            .font(.headline)
                            .foregroundStyle(Color.hawayaInk)
                        Text("\(entry.hobby) · \(entry.area)")
                            .font(.subheadline)
                            .foregroundStyle(Color.hawayaMuted)
                        if entry.isManual == true {
                            Label("Added by you · no XP", systemImage: "pencil")
                                .font(.caption)
                                .foregroundStyle(Color.hawayaMuted)
                        } else if entry.bookingReference != nil {
                            Label("Verified by check-in", systemImage: "checkmark.seal.fill")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(Color.hawayaSuccess)
                        }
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

// MARK: - Level card

/// Level, XP towards the next level, and the week streak.
struct LevelCard: View {
    @Environment(HobbyLog.self) private var log

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Level \(log.level)")
                        .font(.largeTitle.bold())
                    Text(log.levelTitle)
                        .font(.subheadline.weight(.semibold))
                        .opacity(0.85)
                }
                Spacer()
                // Week streak chip
                Label("\(log.weekStreak)-week streak", systemImage: "flame.fill")
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Color.white.opacity(0.18), in: Capsule())
            }
            ProgressView(value: Double(log.xpIntoLevel), total: Double(HobbyLog.xpPerLevel))
                .tint(Color.hawayaSand)
            Text("\(log.xpIntoLevel) / \(HobbyLog.xpPerLevel) XP · \(HobbyLog.xpPerLevel - log.xpIntoLevel) XP to Level \(log.level + 1)")
                .font(.caption)
                .opacity(0.85)
        }
        .foregroundStyle(Color.white)
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.hawayaTealFill, in: RoundedRectangle(cornerRadius: 20))
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Weekly challenge card

/// This week's challenge, its progress and how long is left.
struct ChallengeCard: View {
    @Environment(HobbyLog.self) private var log

    var body: some View {
        let challenge = log.currentChallenge
        let progress = log.currentChallengeProgress
        let done = log.isCurrentChallengeDone

        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("THIS WEEK'S CHALLENGE")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Color.hawayaMuted)
                Spacer()
                Text(done ? "Done" : "Ends in \(log.daysLeftInWeek) day\(log.daysLeftInWeek == 1 ? "" : "s")")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(done ? Color.hawayaTeal : Color.hawayaCoral)
            }
            HStack(spacing: 12) {
                Image(systemName: done ? "checkmark.seal.fill" : challenge.symbol)
                    .font(.title2)
                    .foregroundStyle(done ? Color.white : Color.hawayaTeal)
                    .frame(width: 48, height: 48)
                    .background(done ? Color.hawayaTealFill : Color.hawayaTealLight, in: Circle())
                VStack(alignment: .leading, spacing: 2) {
                    Text(challenge.title)
                        .font(.headline)
                        .foregroundStyle(Color.hawayaInk)
                    Text(challenge.detail)
                        .font(.subheadline)
                        .foregroundStyle(Color.hawayaMuted)
                }
            }
            HStack {
                ProgressView(value: Double(progress.done), total: Double(progress.target))
                    .tint(Color.hawayaTeal)
                Text("\(progress.done)/\(progress.target)")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(Color.hawayaMuted)
                Text("+\(WeeklyChallenge.bonusXP) XP")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Color.hawayaTeal)
            }
        }
        .hawayaCard()
    }
}

// MARK: - Next up card

/// One activity to do next, why it helps, and a button to book it.
struct NextUpCard: View {
    let activity: Activity
    let reason: String

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("NEXT UP")
                .font(.caption.weight(.bold))
                .foregroundStyle(Color.hawayaMuted)
            HStack(spacing: 12) {
                Image(systemName: activity.symbol)
                    .foregroundStyle(Color.hawayaDarkInk)
                    .frame(width: 48, height: 48)
                    .background(Color(hex: activity.colorHex), in: RoundedRectangle(cornerRadius: 12))
                VStack(alignment: .leading, spacing: 2) {
                    Text(activity.title)
                        .font(.headline)
                        .foregroundStyle(Color.hawayaInk)
                    Text("\(activity.area) · \(activity.priceText)")
                        .font(.subheadline)
                        .foregroundStyle(Color.hawayaMuted)
                }
            }
            Text(reason)
                .font(.subheadline)
                .foregroundStyle(Color.hawayaInk)
            NavigationLink("See and book") {
                ActivityDetailsWithBooking(activity: activity)
            }
            .buttonStyle(.hawayaSecondary)
        }
        .hawayaCard()
    }
}

// MARK: - Small pieces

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

/// One badge: its medal in the colour of its level, the level name and a
/// small bar towards the next level.
struct BadgeTile: View {
    let badge: Badge
    /// 0 = locked, 1 = Bronze … 5 = Diamond.
    let level: Int
    /// 0…1 towards the next level.
    let progress: Double

    private var isLocked: Bool { level == 0 }
    private var medalColor: Color {
        isLocked ? Color.hawayaDisabled : Color(hex: Badge.levelColors[level - 1])
    }

    var body: some View {
        VStack(spacing: 8) {
            ZStack(alignment: .bottomTrailing) {
                Image(systemName: badge.symbol)
                    .font(.title2)
                    .foregroundStyle(isLocked ? Color.hawayaMuted : Color.white)
                    .frame(width: 60, height: 60)
                    .background(medalColor, in: Circle())
                if isLocked {
                    Image(systemName: "lock.fill")
                        .font(.caption)
                        .foregroundStyle(Color.hawayaMuted)
                        .padding(5)
                        .background(Color.hawayaSurface, in: Circle())
                }
            }
            Text(badge.name)
                .font(.caption.weight(.semibold))
                .multilineTextAlignment(.center)
                .foregroundStyle(isLocked ? Color.hawayaMuted : Color.hawayaInk)
                .lineLimit(2, reservesSpace: true)
            Text(isLocked ? "Locked" : Badge.levelNames[level - 1])
                .font(.caption2.weight(.bold))
                .foregroundStyle(isLocked ? Color.hawayaMuted : medalColor)
            ProgressView(value: min(max(progress, 0), 1))
                .tint(Color.hawayaTeal)
                .padding(.horizontal, 12)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(Color.hawayaSurface, in: RoundedRectangle(cornerRadius: 16))
        .accessibilityElement(children: .combine)
        .accessibilityValue(isLocked ? "Locked" : Badge.levelNames[level - 1])
    }
}

#Preview {
    NavigationStack {
        MyLogView()
    }
    .environment(HobbyLog())
    .environment(BookingStore())
}
