//
//  BookingModels.swift
//  Hawaya · Owner: Hussain Abbass (202402527) · F5 Booking
//
//  Sprint 2: the data behind booking. A Booking is one confirmed place
//  (or places) in a time slot, and BookingStore keeps the bookings and
//  works out how many places are really left in each slot.
//

import Foundation
import Observation

/// One confirmed booking.
struct Booking: Identifiable, Hashable {
    let id: UUID
    let activityTitle: String
    let symbol: String
    let colorHex: String
    let slotID: UUID
    let start: Date
    let people: Int
    let total: Double        // BD, price × people
    let bookedAt: Date
}

/// Why a booking could not be made.
enum BookingError: Error, Equatable {
    /// Someone else took the last place(s) while the user was choosing.
    case slotTaken
    /// The slot still has places, but fewer than the number of people.
    case notEnoughPlaces(left: Int)
}

/// Keeps the user's bookings while the app is open and checks every
/// booking against the places really left, like a server would.
@Observable
final class BookingStore {
    private(set) var bookings: [Booking] = []

    /// Places taken in each slot since the sample data was loaded
    /// (by this user, or by other explorers), keyed by slot id.
    private var placesTaken: [UUID: Int] = [:]

    /// Slots where another explorer books the last place just before the
    /// user confirms. This lets us show the "slot taken" error in the
    /// prototype: the first slot in the sample data with only 1 place
    /// left (Intro to Pottery, 10:00).
    private var lastPlaceGoesToSomeoneElse: Set<UUID>

    init() {
        let firstNearlyFull = SampleData.activities
            .flatMap(\.slots)
            .first { $0.spotsLeft == 1 }
        lastPlaceGoesToSomeoneElse = Set([firstNearlyFull?.id].compactMap { $0 })
    }

    /// How many places are left in a slot right now.
    func placesLeft(in slot: TimeSlot) -> Int {
        max(slot.spotsLeft - placesTaken[slot.id, default: 0], 0)
    }

    /// Checks the slot again and saves the booking, or throws why it can't.
    @discardableResult
    func book(_ activity: Activity, slot: TimeSlot, people: Int) throws -> Booking {
        // Another explorer got there first: their booking lands now.
        if lastPlaceGoesToSomeoneElse.contains(slot.id) {
            lastPlaceGoesToSomeoneElse.remove(slot.id)
            placesTaken[slot.id, default: 0] += placesLeft(in: slot)
        }

        let left = placesLeft(in: slot)
        guard left > 0 else { throw BookingError.slotTaken }
        guard people <= left else { throw BookingError.notEnoughPlaces(left: left) }

        let booking = Booking(
            id: UUID(),
            activityTitle: activity.title,
            symbol: activity.symbol,
            colorHex: activity.colorHex,
            slotID: slot.id,
            start: slot.start,
            people: people,
            total: activity.price * Double(people),
            bookedAt: .now
        )
        bookings.insert(booking, at: 0)
        placesTaken[slot.id, default: 0] += people
        return booking
    }
}
