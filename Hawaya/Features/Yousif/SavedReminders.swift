//
//  SavedReminders.swift
//  Hawaya · Owner: Yousif Aldoy (202404213) · Final app · Feature F2 (Saved)
//
//  Reminds the user about the activities they saved: a notification the day
//  before the next session of each one. The iPhone sends them itself, so they
//  also work with no internet. Turned on and off in the Saved list.
//

import Foundation
import UserNotifications

enum SavedReminders {
    private static let key = "savedRemindersOn"
    /// Every reminder's id starts with this, so only these are ever removed.
    private static let prefix = "hawaya.saved."
    private static let oneDay: TimeInterval = 24 * 60 * 60

    static var isOn: Bool { UserDefaults.standard.bool(forKey: key) }

    /// Asks for permission the first time. Returns false if the user said no.
    static func turnOn() async -> Bool {
        let center = UNUserNotificationCenter.current()
        guard (try? await center.requestAuthorization(options: [.alert, .sound])) == true else { return false }
        UserDefaults.standard.set(true, forKey: key)
        await update()
        return true
    }

    static func turnOff() async {
        UserDefaults.standard.set(false, forKey: key)
        await update()
    }

    /// Removes the old reminders and makes new ones from the Saved list. Runs
    /// when the list changes and when the app opens, because sessions change too.
    static func update() async {
        let center = UNUserNotificationCenter.current()
        let old = await center.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix(prefix) }
        center.removePendingNotificationRequests(withIdentifiers: old)
        guard isOn else { return }

        for title in UserSession.shared.savedTitles {
            guard let activity = ActivityCatalog.shared.all.first(where: { $0.title == title }),
                  let session = nextSession(of: activity) else { continue }
            let content = UNMutableNotificationContent()
            content.title = "\(activity.title) is tomorrow"
            content.body = "You saved this. The session starts at \(session.formatted(date: .omitted, time: .shortened)). Book it while there are places."
            content.sound = .default
            let remindAt = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute],
                                                           from: session.addingTimeInterval(-oneDay))
            let trigger = UNCalendarNotificationTrigger(dateMatching: remindAt, repeats: false)
            try? await center.add(UNNotificationRequest(identifier: prefix + title, content: content, trigger: trigger))
        }
    }

    /// The soonest session that is more than a day away and isn't full.
    private static func nextSession(of activity: Activity) -> Date? {
        activity.slots
            .filter { !$0.isFull && $0.start.addingTimeInterval(-oneDay) > .now }
            .map(\.start)
            .min()
    }
}
