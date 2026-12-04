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

/// An achievement badge shown in the badge grid.
struct Badge: Identifiable, Hashable {
    let id: String
    let name: String
    let symbol: String
    let howToEarn: String
    /// Sprint 3 shows earned and locked badges from sample data.
    let isEarned: Bool

    static let samples: [Badge] = [
        Badge(id: "first", name: "First Step", symbol: "shoeprints.fill",
              howToEarn: "Complete your first activity.", isEarned: true),
        Badge(id: "three", name: "Explorer", symbol: "safari.fill",
              howToEarn: "Complete 3 activities.", isEarned: true),
        Badge(id: "hobbies", name: "Hobby Hopper", symbol: "sparkles",
              howToEarn: "Try 3 different hobbies.", isEarned: true),
        Badge(id: "five", name: "Regular", symbol: "flame.fill",
              howToEarn: "Complete 5 activities.", isEarned: false),
        Badge(id: "outdoors", name: "Island Adventurer", symbol: "sun.max.fill",
              howToEarn: "Do activities in 3 different areas of Bahrain.", isEarned: false),
        Badge(id: "ten", name: "Hawaya Hero", symbol: "trophy.fill",
              howToEarn: "Complete 10 activities.", isEarned: false)
    ]
}

/// Keeps the user's hobby log while the app is open.
@Observable
final class HobbyLog {
    var entries: [LogEntry] = HobbyLog.samples
    var badges: [Badge] = Badge.samples

    // MARK: - Stats shown at the top of My Log

    var activityCount: Int { entries.count }

    var totalHours: Double { entries.reduce(0) { $0 + $1.hours } }

    /// How many different hobbies the user has tried.
    var hobbyCount: Int { Set(entries.map(\.hobby)).count }

    var earnedBadgeCount: Int { badges.filter(\.isEarned).count }

    /// Four sample past activities, newest first.
    static let samples: [LogEntry] = [
        LogEntry(activity: SampleData.activities[1], daysAgo: 6),    // Sunset Kayaking
        LogEntry(activity: SampleData.activities[2], daysAgo: 15),   // Indoor Bouldering
        LogEntry(activity: SampleData.activities[0], daysAgo: 23),   // Intro to Pottery
        LogEntry(activity: SampleData.activities[2], daysAgo: 30)    // Indoor Bouldering again
    ]
}
