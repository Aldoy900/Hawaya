//
//  LogModels.swift
//  Hawaya · Owner: Abdulla Albuti (202401334) · F7 Hobby log and badges
//
//  The data behind My Log: the activities the user has completed, and
//  everything worked out from them.
//
//  Sprint 3 (after tutor feedback that badges ran out and gave no reason to
//  come back):
//  - Badges now have 5 levels (Bronze → Diamond) instead of being finished
//    once, so there is always a next level.
//  - XP and an Explorer level that never runs out.
//  - A weekly challenge that changes every week, with bonus XP.
//  - A week streak (weeks in a row with at least one activity).
//  - "Next up": an activity suggestion that moves the user forward.
//  - The log is saved on the phone, so progress is kept between visits.
//
//  Sprint 4: activities come from bookings the user checked in to (Hussain's
//  F5), so they are verified. A past activity can still be added by hand, but
//  it is only a memory: it gives no XP and doesn't count for badges.
//  Final app: each account has its own log, which starts empty. It is saved on
//  the phone and in Firebase (through Yousif's AuthService).
//

import Foundation
import Observation

// MARK: - Log entries

/// One activity the user has completed.
struct LogEntry: Identifiable, Hashable, Codable {
    let id: UUID
    let activityTitle: String
    let hobby: String
    let area: String
    let governorate: String
    let isIndoor: Bool
    let date: Date
    let hours: Double
    let symbol: String
    let colorHex: String
    /// The booking that proves the user was there. Empty for older entries.
    var bookingReference: String?
    /// True if the user typed it in, so it can't be verified.
    var isManual: Bool?

    init(activity: Activity, date: Date, bookingReference: String? = nil, isManual: Bool = false) {
        id = UUID()
        self.date = date
        self.bookingReference = bookingReference
        self.isManual = isManual
        activityTitle = activity.title
        hobby = activity.hobby
        area = activity.area
        governorate = activity.governorate
        isIndoor = activity.isIndoor
        hours = activity.durationHours
        symbol = activity.symbol
        colorHex = activity.colorHex
    }
}

// MARK: - Badges with levels

/// What a badge counts.
enum BadgeMetric: Hashable {
    case activities, hobbies, areas, hours, streak, challenges
}

/// A badge with 5 levels. Each level needs a bigger number than the last.
struct Badge: Identifiable, Hashable {
    let id: String
    let name: String
    let symbol: String
    /// What counts towards it, e.g. "Activities completed".
    let counts: String
    let metric: BadgeMetric
    /// The number needed for each level, Bronze first.
    let targets: [Int]

    static let levelNames = ["Bronze", "Silver", "Gold", "Platinum", "Diamond"]
    /// Medal colour for each level (hex), Bronze first.
    static let levelColors = ["B87333", "8E9AA6", "D4A017", "5B8FA8", "6FC3DF"]

    static let all: [Badge] = [
        Badge(id: "explorer", name: "Explorer", symbol: "figure.walk",
              counts: "Activities completed", metric: .activities, targets: [1, 5, 10, 25, 50]),
        Badge(id: "hobbies", name: "Hobby Hopper", symbol: "sparkles",
              counts: "Different hobbies tried", metric: .hobbies, targets: [2, 3, 5, 8, 12]),
        Badge(id: "areas", name: "Island Adventurer", symbol: "map.fill",
              counts: "Different areas of Bahrain visited", metric: .areas, targets: [2, 4, 6, 8, 10]),
        Badge(id: "hours", name: "Time Well Spent", symbol: "clock.fill",
              counts: "Hours spent on activities", metric: .hours, targets: [5, 10, 25, 50, 100]),
        Badge(id: "streak", name: "Weekly Warrior", symbol: "flame.fill",
              counts: "Weeks in a row with an activity", metric: .streak, targets: [2, 4, 8, 12, 26]),
        Badge(id: "challenges", name: "Challenger", symbol: "flag.checkered",
              counts: "Weekly challenges completed", metric: .challenges, targets: [1, 3, 5, 10, 20])
    ]
}

// MARK: - Weekly challenges

/// A goal for one week. A different one is picked every week.
struct WeeklyChallenge: Hashable {
    enum Kind: Hashable {
        case activities(Int)        // do this many activities this week
        case newHobby               // try a hobby you have never done
        case outdoor                // do an outdoor activity
        case indoor                 // do an indoor activity
        case governorate(String)    // do an activity in this governorate
    }

    let title: String
    let detail: String
    let symbol: String
    let kind: Kind

    var target: Int {
        if case .activities(let n) = kind { return n }
        return 1
    }

    /// Bonus XP for finishing a weekly challenge.
    static let bonusXP = 50

    static let all: [WeeklyChallenge] = [
        WeeklyChallenge(title: "Double up", detail: "Do 2 activities this week.",
                        symbol: "2.circle.fill", kind: .activities(2)),
        WeeklyChallenge(title: "Something new", detail: "Try a hobby you've never done before.",
                        symbol: "sparkles", kind: .newHobby),
        WeeklyChallenge(title: "Get outside", detail: "Do an outdoor activity this week.",
                        symbol: "sun.max.fill", kind: .outdoor),
        WeeklyChallenge(title: "Head north", detail: "Do an activity in the Northern Governorate.",
                        symbol: "location.north.fill", kind: .governorate("Northern")),
        WeeklyChallenge(title: "Stay in", detail: "Do an indoor activity this week.",
                        symbol: "house.fill", kind: .indoor),
        WeeklyChallenge(title: "Muharraq week", detail: "Do an activity in Muharraq.",
                        symbol: "building.columns.fill", kind: .governorate("Muharraq")),
        WeeklyChallenge(title: "Busy week", detail: "Do 3 activities this week.",
                        symbol: "3.circle.fill", kind: .activities(3)),
        WeeklyChallenge(title: "Southern skies", detail: "Do an activity in the Southern Governorate.",
                        symbol: "moon.stars.fill", kind: .governorate("Southern"))
    ]

    /// The challenge for the week that contains `date`. It changes every week.
    static func forWeek(of date: Date) -> WeeklyChallenge {
        let week = Calendar.current.component(.weekOfYear, from: date)
        return all[week % all.count]
    }
}

/// Something that happened when an activity was logged, to celebrate it.
enum LogMilestone: Hashable {
    case levelUp(Int)
    case badgeLevel(Badge, Int)     // the badge and its new level (1 = Bronze)
    case challengeDone(WeeklyChallenge)

    var text: String {
        switch self {
        case .levelUp(let level):
            return "You reached Level \(level)!"
        case .badgeLevel(let badge, let level):
            return "\(badge.name) is now \(Badge.levelNames[level - 1])."
        case .challengeDone(let challenge):
            return "Weekly challenge \"\(challenge.title)\" done: +\(WeeklyChallenge.bonusXP) XP."
        }
    }
}

// MARK: - The hobby log

/// Keeps the user's hobby log, saves it on the phone, and works out stats,
/// XP, levels, badges, the streak and the weekly challenge from it.
@Observable
final class HobbyLog {
    /// Newest first.
    private(set) var entries: [LogEntry] = []

    /// The account this log belongs to.
    private let uid = UserSession.shared.uid
    /// True once the log in Firebase has been read. Nothing is uploaded before
    /// that, so an empty phone can't replace the saved log.
    private var isSynced = false

    /// Where the log is saved on the phone: one log per account.
    private var saveKey: String { "hawaya.abdulla.hobbyLog." + (uid.isEmpty ? "guest" : uid) }

    /// Loads the copy on the phone. My Log then asks for the one in Firebase.
    init() {
        if let data = UserDefaults.standard.data(forKey: saveKey),
           let saved = try? JSONDecoder().decode([LogEntry].self, from: data) {
            entries = saved
        }
    }

    /// Adds the activities in Firebase that aren't on this phone yet, then
    /// saves the full log in both places. With no internet, the phone copy is
    /// used and this runs again the next time My Log opens.
    func loadFromFirebase() async {
        guard !isSynced, let online = try? await AuthService.loadList(LogEntry.self, field: "hobbyLog", uid: uid) else { return }
        for entry in online where !isLogged(entry) {
            entries.append(entry)
        }
        isSynced = true
        sortAndSave()
    }

    /// Whether this entry, or the same booking, is already in the log.
    private func isLogged(_ entry: LogEntry) -> Bool {
        entries.contains {
            $0.id == entry.id || ($0.bookingReference != nil && $0.bookingReference == entry.bookingReference)
        }
    }

    /// The entries that count for stats, XP and badges: everything except
    /// what the user typed in by hand.
    private var counted: [LogEntry] { entries.filter { $0.isManual != true } }

    // MARK: Stats

    var activityCount: Int { counted.count }
    var totalHours: Double { counted.reduce(0) { $0 + $1.hours } }
    var hobbyCount: Int { Set(counted.map(\.hobby)).count }
    var areaCount: Int { Set(counted.map(\.area)).count }

    // MARK: Weeks and streak

    /// The first moment of the week that contains `date`.
    func weekStart(of date: Date) -> Date {
        let calendar = Calendar.current
        return calendar.dateInterval(of: .weekOfYear, for: date)?.start ?? calendar.startOfDay(for: date)
    }

    /// Weeks in a row with at least one activity, counting back from this
    /// week (or from last week, so the streak isn't lost before the user
    /// has had a chance to do something this week).
    var weekStreak: Int {
        let calendar = Calendar.current
        let activeWeeks = Set(counted.map { weekStart(of: $0.date) })
        var week = weekStart(of: .now)
        if !activeWeeks.contains(week) {
            week = calendar.date(byAdding: .weekOfYear, value: -1, to: week)!
        }
        var streak = 0
        while activeWeeks.contains(week) {
            streak += 1
            week = calendar.date(byAdding: .weekOfYear, value: -1, to: week)!
        }
        return streak
    }

    // MARK: Weekly challenge

    var currentChallenge: WeeklyChallenge { WeeklyChallenge.forWeek(of: .now) }

    /// Days left until the challenge changes (1 = last day).
    var daysLeftInWeek: Int {
        let calendar = Calendar.current
        let end = calendar.dateInterval(of: .weekOfYear, for: .now)?.end ?? .now
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: .now), to: end).day ?? 1
        return max(1, days)
    }

    /// Whether an activity counts towards a challenge. `tried` is the set of
    /// hobbies done before, for the "Something new" challenge.
    func fits(_ activity: Activity, _ challenge: WeeklyChallenge, tried: Set<String>) -> Bool {
        switch challenge.kind {
        case .activities: return true
        case .newHobby: return !tried.contains(activity.hobby)
        case .outdoor: return !activity.isIndoor
        case .indoor: return activity.isIndoor
        case .governorate(let name): return activity.governorate == name
        }
    }

    /// How far the user is with a week's challenge, e.g. 1 of 2.
    func challengeProgress(forWeekStarting week: Date) -> (done: Int, target: Int) {
        let challenge = WeeklyChallenge.forWeek(of: week)
        let thisWeek = counted.filter { weekStart(of: $0.date) == week }
        var done = 0
        switch challenge.kind {
        case .activities:
            done = thisWeek.count
        case .newHobby:
            // A hobby counts as new if no activity before this week used it.
            let earlierHobbies = Set(counted.filter { $0.date < week }.map(\.hobby))
            done = thisWeek.contains { !earlierHobbies.contains($0.hobby) } ? 1 : 0
        case .outdoor:
            done = thisWeek.contains { !$0.isIndoor } ? 1 : 0
        case .indoor:
            done = thisWeek.contains { $0.isIndoor } ? 1 : 0
        case .governorate(let name):
            done = thisWeek.contains { $0.governorate == name } ? 1 : 0
        }
        return (min(done, challenge.target), challenge.target)
    }

    var currentChallengeProgress: (done: Int, target: Int) {
        challengeProgress(forWeekStarting: weekStart(of: .now))
    }

    var isCurrentChallengeDone: Bool {
        let progress = currentChallengeProgress
        return progress.done >= progress.target
    }

    /// How many weeks' challenges the user has finished.
    var challengesCompleted: Int {
        Set(counted.map { weekStart(of: $0.date) })
            .filter { week in
                let progress = challengeProgress(forWeekStarting: week)
                return progress.done >= progress.target
            }
            .count
    }

    // MARK: XP and level

    /// XP from the whole log: 10 per activity, +20 for a new hobby,
    /// +15 for a new area, +50 for each weekly challenge finished.
    var totalXP: Int {
        var xp = 0
        var hobbiesSeen: Set<String> = []
        var areasSeen: Set<String> = []
        for entry in counted.sorted(by: { $0.date < $1.date }) {
            xp += 10
            if hobbiesSeen.insert(entry.hobby).inserted { xp += 20 }
            if areasSeen.insert(entry.area).inserted { xp += 15 }
        }
        return xp + challengesCompleted * WeeklyChallenge.bonusXP
    }

    /// Every 100 XP is a new level, with no top level.
    static let xpPerLevel = 100
    var level: Int { totalXP / Self.xpPerLevel + 1 }
    var xpIntoLevel: Int { totalXP % Self.xpPerLevel }

    /// A title for the level, shown under the number.
    var levelTitle: String {
        switch level {
        case 1...2: return "Curious Beginner"
        case 3...5: return "Weekend Explorer"
        case 6...9: return "Hobby Enthusiast"
        default: return "Hawaya Legend"
        }
    }

    // MARK: Badge levels

    /// The number a badge counts, e.g. 4 activities.
    func value(for metric: BadgeMetric) -> Int {
        switch metric {
        case .activities: return activityCount
        case .hobbies: return hobbyCount
        case .areas: return areaCount
        case .hours: return Int(totalHours)
        case .streak: return weekStreak
        case .challenges: return challengesCompleted
        }
    }

    /// The level reached on a badge: 0 = locked, 1 = Bronze … 5 = Diamond.
    func level(of badge: Badge) -> Int {
        let value = value(for: badge.metric)
        return badge.targets.filter { value >= $0 }.count
    }

    /// The number needed for the next level, or nil at Diamond.
    func nextTarget(for badge: Badge) -> Int? {
        let current = level(of: badge)
        return current < badge.targets.count ? badge.targets[current] : nil
    }

    var badgeLevelsEarned: Int { Badge.all.reduce(0) { $0 + level(of: $1) } }
    var maxBadgeLevels: Int { Badge.all.reduce(0) { $0 + $1.targets.count } }

    // MARK: Next up

    /// An activity that moves the user forward, and why. The weekly
    /// challenge comes first, then a new hobby, then a new area.
    var nextSuggestion: (activity: Activity, reason: String)? {
        let tried = Set(counted.map(\.hobby))
        let visited = Set(counted.map(\.area))
        let challenge = currentChallenge
        let activities = ActivityCatalog.shared.all

        if !isCurrentChallengeDone,
           let pick = activities.first(where: { fits($0, challenge, tried: tried) }) {
            return (pick, "Counts towards this week's challenge, \"\(challenge.title)\".")
        }
        if let pick = activities.first(where: { !tried.contains($0.hobby) }) {
            return (pick, "A new hobby: +20 XP and closer to the next Hobby Hopper level.")
        }
        if let pick = activities.first(where: { !visited.contains($0.area) }) {
            return (pick, "A new area: +15 XP and closer to the next Island Adventurer level.")
        }
        if let pick = activities.first {
            return (pick, "Keep your \(weekStreak)-week streak going.")
        }
        return nil
    }

    // MARK: Changing the log

    /// Adds a past activity the user typed in. It is kept as a memory only.
    func addPastActivity(_ activity: Activity, date: Date) {
        entries.append(LogEntry(activity: activity, date: date, isManual: true))
        sortAndSave()
    }

    /// Adds every checked-in booking that isn't in the log yet, and returns
    /// what that unlocked. Called when My Log opens.
    func addCompleted(_ bookings: [Booking]) -> [LogMilestone] {
        let levelBefore = level
        let badgeLevelsBefore = Badge.all.map { level(of: $0) }
        let challengeWasDone = isCurrentChallengeDone

        for booking in bookings {
            guard let activity = booking.activity,
                  !entries.contains(where: { $0.bookingReference == booking.paymentReference }) else { continue }
            let date = min(booking.start, booking.checkedInAt ?? booking.start)
            // The same activity on the same day is already there: just mark it verified.
            if let index = entries.firstIndex(where: {
                $0.activityTitle == activity.title && $0.bookingReference == nil
                    && Calendar.current.isDate($0.date, inSameDayAs: date)
            }) {
                entries[index].bookingReference = booking.paymentReference
                entries[index].isManual = false
            } else {
                entries.append(LogEntry(activity: activity, date: date, bookingReference: booking.paymentReference))
            }
        }
        sortAndSave()

        var milestones: [LogMilestone] = []
        if !challengeWasDone && isCurrentChallengeDone {
            milestones.append(.challengeDone(currentChallenge))
        }
        for (index, badge) in Badge.all.enumerated() where level(of: badge) > badgeLevelsBefore[index] {
            milestones.append(.badgeLevel(badge, level(of: badge)))
        }
        if level > levelBefore {
            milestones.append(.levelUp(level))
        }
        return milestones
    }

    private func sortAndSave() {
        entries.sort { $0.date > $1.date }     // newest first
        save()
    }

    private func save() {
        if let data = try? JSONEncoder().encode(entries) {
            UserDefaults.standard.set(data, forKey: saveKey)
        }
        guard isSynced else { return }
        let latest = entries
        Task { try? await AuthService.saveList(latest, field: "hobbyLog", uid: uid) }
    }

    // MARK: Sharing

    /// The text that goes with the shared progress image.
    var shareText: String {
        "I'm Level \(level) on Hawaya with \(activityCount) activities and \(hobbyCount) hobbies tried in Bahrain, "
            + "and a \(weekStreak)-week streak! #Hawaya"
    }
}
