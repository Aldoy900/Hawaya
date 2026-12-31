//
//  ActivityStore.swift
//  Hawaya · Owner: Yousif Aldoy (202404213) · Final app · Feature F2, linking
//
//  Loads the activities from the "activities" collection in Firebase. Sessions
//  are saved as "in 2 days at 10:00" instead of a date, so there is always
//  something to book. With no internet, the starter list in the app is shown.
//

import Foundation
import Observation

/// One activity the way it is saved in Firebase.
struct ActivityRecord: Codable, Equatable {
    static let collection = "activities"

    /// One session, counted from today.
    struct Session: Codable, Equatable {
        let daysAhead: Int
        let hour: Int
        let places: Int
    }

    let id: UUID
    let order: Int          // the place in the list
    let title: String
    let provider: String
    let hobby: String
    let area: String
    let governorate: String
    let latitude: Double
    let longitude: Double
    let price: Double
    let durationHours: Double
    let maxGroupSize: Int
    let level: String
    let isIndoor: Bool
    let isBeginnerFriendly: Bool
    let about: String
    let rating: Double
    let reviewCount: Int
    let symbol: String
    let colorHex: String
    let sessions: [Session]

    /// The record of a starter activity, for the first upload.
    init(_ activity: Activity, id: UUID, order: Int) {
        self.id = id
        self.order = order
        title = activity.title
        provider = activity.provider
        hobby = activity.hobby
        area = activity.area
        governorate = activity.governorate
        latitude = activity.latitude
        longitude = activity.longitude
        price = activity.price
        durationHours = activity.durationHours
        maxGroupSize = activity.maxGroupSize
        level = activity.level
        isIndoor = activity.isIndoor
        isBeginnerFriendly = activity.isBeginnerFriendly
        about = activity.about
        rating = activity.rating
        reviewCount = activity.reviewCount
        symbol = activity.symbol
        colorHex = activity.colorHex
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        sessions = activity.slots.map { slot in
            Session(daysAhead: calendar.dateComponents([.day], from: today, to: slot.start).day ?? 1,
                    hour: calendar.component(.hour, from: slot.start), places: slot.spotsLeft)
        }
    }

    /// The activity the screens use. `old` is the copy on screen now, if there
    /// is one: its ids are kept, so an open screen keeps working.
    func activity(replacing old: Activity?) -> Activity {
        Activity(id: old?.id ?? id, title: title, provider: provider, hobby: hobby, area: area, governorate: governorate,
                 latitude: latitude, longitude: longitude, price: price, durationHours: durationHours,
                 maxGroupSize: maxGroupSize, level: level, isIndoor: isIndoor, isBeginnerFriendly: isBeginnerFriendly,
                 about: about, rating: rating, reviewCount: reviewCount, symbol: symbol, colorHex: colorHex,
                 slots: sessions.map { session in
                     let start = SampleData.date(inDays: session.daysAhead, hour: session.hour)
                     let same = old?.slots.first { $0.start == start }
                     return TimeSlot(id: same?.id ?? UUID(), start: start, spotsLeft: session.places)
                 })
    }
}

@Observable
final class ActivityStore {
    static let shared = ActivityStore()
    private init() {}

    private(set) var activities = SampleData.starterActivities
    /// True once the activities came from Firebase. The sample reviews, meetups
    /// and listings are there too then, so the copies in the app aren't needed.
    private(set) var isOnline = false

    func refresh() async {
        guard let online = try? await AuthService.loadShared(ActivityRecord.self, in: ActivityRecord.collection),
              !online.isEmpty else { return }
        activities = online.sorted { $0.order < $1.order }.map { record in
            record.activity(replacing: activities.first { $0.title == record.title })
        }
        isOnline = true
    }
}
