//
//  LogModels.swift
//  Hawaya · Owner: Abdulla Albuti (202401334) · F7 Hobby log and badges
//
//  The data behind My Log: the activities the user has completed and the
//  badges they can earn.
//

import Foundation
import Observation

/// One activity the user has completed.
struct LogEntry: Identifiable, Hashable {
    let id: UUID
    let activityTitle: String
    let hobby: String
    let area: String
    let date: Date
    let hours: Double
    let symbol: String
    let colorHex: String

    /// Makes a log entry from one of the shared sample activities.
    init(activity: Activity, daysAgo: Int) {
        id = UUID()
        activityTitle = activity.title
        hobby = activity.hobby
        area = activity.area
        date = Calendar.current.date(byAdding: .day, value: -daysAgo, to: .now)!
        hours = activity.durationHours
        symbol = activity.symbol
        colorHex = activity.colorHex
    }
}

/// What the user has to do to unlock a badge.
enum BadgeRule: Hashable {
    case activities(Int)   // complete this many activities
    case hobbies(Int)      // try this many different hobbies
    case areas(Int)        // visit this many different areas

    var target: Int {
        switch self {
        case .activities(let n), .hobbies(let n), .areas(let n): n
        }
    }
}

/// An achievement badge shown in the badge grid.
/// Sprint 4: a badge is no longer marked earned by hand. It unlocks by
/// itself when the user's log meets its rule.
struct Badge: Identifiable, Hashable {
    let id: String
    let name: String
    let symbol: String
    let howToEarn: String
    let rule: BadgeRule

    static let all: [Badge] = [
        Badge(id: "first", name: "First Step", symbol: "shoeprints.fill",
              howToEarn: "Complete your first activity.", rule: .activities(1)),
        Badge(id: "three", name: "Explorer", symbol: "safari.fill",
              howToEarn: "Complete 3 activities.", rule: .activities(3)),
        Badge(id: "hobbies", name: "Hobby Hopper", symbol: "sparkles",
              howToEarn: "Try 3 different hobbies.", rule: .hobbies(3)),
        Badge(id: "five", name: "Regular", symbol: "flame.fill",
              howToEarn: "Complete 5 activities.", rule: .activities(5)),
        Badge(id: "areas", name: "Island Adventurer", symbol: "sun.max.fill",
              howToEarn: "Do activities in 4 different areas of Bahrain.", rule: .areas(4)),
        Badge(id: "ten", name: "Hawaya Hero", symbol: "trophy.fill",
              howToEarn: "Complete 10 activities.", rule: .activities(10))
    ]
}

/// Keeps the user's hobby log while the app is open.
@Observable
final class HobbyLog {
    var entries: [LogEntry] = HobbyLog.samples
    let badges: [Badge] = Badge.all

    // MARK: - Stats shown at the top of My Log

    var activityCount: Int { entries.count }

    var totalHours: Double { entries.reduce(0) { $0 + $1.hours } }

    /// How many different hobbies the user has tried.
    var hobbyCount: Int { Set(entries.map(\.hobby)).count }

    /// How many different areas the user has visited.
    var areaCount: Int { Set(entries.map(\.area)).count }

    var earnedBadgeCount: Int { badges.filter { isEarned($0) }.count }

    // MARK: - Badges

    /// How far the user is towards a badge, e.g. 4 of 5 activities.
    func progress(for badge: Badge) -> Int {
        let current = switch badge.rule {
        case .activities: activityCount
        case .hobbies: hobbyCount
        case .areas: areaCount
        }
        return min(current, badge.rule.target)
    }

    func isEarned(_ badge: Badge) -> Bool {
        progress(for: badge) >= badge.rule.target
    }

    /// Adds a completed activity and returns any badges it unlocked,
    /// so the screen can celebrate them.
    @discardableResult
    func logActivity(_ activity: Activity) -> [Badge] {
        let lockedBefore = badges.filter { !isEarned($0) }
        entries.insert(LogEntry(activity: activity, daysAgo: 0), at: 0)
        return lockedBefore.filter { isEarned($0) }
    }

    /// The text shared by the "Share progress" button.
    var shareText: String {
        let earned = badges.filter { isEarned($0) }.map(\.name).joined(separator: ", ")
        return "I've done \(activityCount) activities and tried \(hobbyCount) hobbies in Bahrain on Hawaya! "
            + "Badges: \(earned.isEmpty ? "none yet" : earned)."
    }

    /// Four sample past activities, newest first.
    static let samples: [LogEntry] = [
        LogEntry(activity: SampleData.activities[1], daysAgo: 6),    // Sunset Kayaking
        LogEntry(activity: SampleData.activities[2], daysAgo: 15),   // Indoor Bouldering
        LogEntry(activity: SampleData.activities[0], daysAgo: 23),   // Intro to Pottery
        LogEntry(activity: SampleData.activities[2], daysAgo: 30)    // Indoor Bouldering again
    ]
}
