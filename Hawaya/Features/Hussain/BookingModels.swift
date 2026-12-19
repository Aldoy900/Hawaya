//
//  BookingModels.swift
//  Hawaya · Owner: Hussain Abbass (202402527) · F5 Booking
//
//  Sprint 2: the data behind booking. A Booking is one confirmed place
//  (or places) in a time slot, and BookingStore keeps the bookings and
//  works out how many places are really left in each slot.
//  Sprint 3: every booking now records how it was paid, bookings are saved
//  on the phone (one list per signed-in user), and the store splits them
//  into upcoming and past bookings.
//

import Foundation
import Observation

/// One confirmed, paid booking.
struct Booking: Identifiable, Hashable, Codable {
    let id: UUID
    let activityTitle: String
    let symbol: String
    let colorHex: String
    let slotID: UUID
    let start: Date
    let people: Int
    let total: Double        // BD, price × people
    let bookedAt: Date
    // Sprint 3: how it was paid. Only the brand and last 4 digits are kept.
    let cardBrand: String    // e.g. "Visa"
    let cardLast4: String    // e.g. "4242"
    let paymentReference: String   // e.g. "HWY-7F3A9C"

    /// True once the activity's start time has passed.
    var isPast: Bool { start < .now }
}

/// Why a booking could not be made.
enum BookingError: Error, Equatable {
    /// Someone else took the last place(s) while the user was choosing.
    case slotTaken
    /// The slot still has places, but fewer than the number of people.
    case notEnoughPlaces(left: Int)
}

/// Keeps the user's bookings, saves them on the phone, and checks every
/// booking against the places really left, like a server would.
@Observable
final class BookingStore {
    /// All bookings, newest first.
    private(set) var bookings: [Booking] = []

    /// Places taken in each slot since the sample data was loaded
    /// (by this user, or by other explorers), keyed by slot id.
    private var placesTaken: [UUID: Int] = [:]

    /// Slots where another explorer books the last place just before the
    /// user confirms. This lets us show the "slot taken" error in the
    /// prototype: the first slot in the sample data with only 1 place
    /// left (Intro to Pottery, 10:00).
    private var lastPlaceGoesToSomeoneElse: Set<UUID>

    /// Each signed-in user gets their own saved list.
    private var saveKey: String {
        let uid = UserSession.shared.uid
        return "hawaya.hussain.bookings." + (uid.isEmpty ? "guest" : uid)
    }

    init() {
        let firstNearlyFull = SampleData.activities
            .flatMap(\.slots)
            .first { $0.spotsLeft == 1 }
        lastPlaceGoesToSomeoneElse = Set([firstNearlyFull?.id].compactMap { $0 })
        load()
    }

    // MARK: - Upcoming and past

    /// Bookings that haven't happened yet, soonest first.
    var upcoming: [Booking] {
        bookings.filter { !$0.isPast }.sorted { $0.start < $1.start }
    }

    /// Bookings that have already happened, most recent first.
    var past: [Booking] {
        bookings.filter(\.isPast).sorted { $0.start > $1.start }
    }

    /// Total spent on all bookings, in BD.
    var totalSpent: Double { bookings.reduce(0) { $0 + $1.total } }

    // MARK: - Places

    /// How many places are left in a slot right now.
    func placesLeft(in slot: TimeSlot) -> Int {
        max(slot.spotsLeft - placesTaken[slot.id, default: 0], 0)
    }

    /// Checks the slot again before the user pays, and throws why it
    /// can't be booked. Nothing is charged if this fails.
    func checkAvailability(of slot: TimeSlot, people: Int) throws {
        // Another explorer got there first: their booking lands now.
        if lastPlaceGoesToSomeoneElse.contains(slot.id) {
            lastPlaceGoesToSomeoneElse.remove(slot.id)
            placesTaken[slot.id, default: 0] += placesLeft(in: slot)
        }
        let left = placesLeft(in: slot)
        guard left > 0 else { throw BookingError.slotTaken }
        guard people <= left else { throw BookingError.notEnoughPlaces(left: left) }
    }

    // MARK: - Booking

    /// Saves a booking after the payment went through.
    @discardableResult
    func book(_ activity: Activity, slot: TimeSlot, people: Int, payment: PaymentReceipt) throws -> Booking {
        try checkAvailability(of: slot, people: people)

        let booking = Booking(
            id: UUID(),
            activityTitle: activity.title,
            symbol: activity.symbol,
            colorHex: activity.colorHex,
            slotID: slot.id,
            start: slot.start,
            people: people,
            total: activity.price * Double(people),
            bookedAt: .now,
            cardBrand: payment.brand.rawValue,
            cardLast4: payment.last4,
            paymentReference: payment.reference
        )
        bookings.insert(booking, at: 0)
        placesTaken[slot.id, default: 0] += people
        save()
        return booking
    }

    // MARK: - Saving

    /// Writes all bookings to the phone as JSON.
    private func save() {
        if let data = try? JSONEncoder().encode(bookings) {
            UserDefaults.standard.set(data, forKey: saveKey)
        }
    }

    /// Loads saved bookings. The first time, it adds two sample past
    /// bookings so the Past list has records to show.
    private func load() {
        if let data = UserDefaults.standard.data(forKey: saveKey),
           let saved = try? JSONDecoder().decode([Booking].self, from: data) {
            bookings = saved
        } else {
            bookings = Self.samplePastBookings()
            save()
        }
    }

    private static func samplePastBookings() -> [Booking] {
        func pastBooking(_ index: Int, daysAgo: Int, people: Int, last4: String, brand: CardBrand) -> Booking {
            let activity = SampleData.activities[index]
            let start = Calendar.current.date(byAdding: .day, value: -daysAgo, to: .now)!
            return Booking(
                id: UUID(), activityTitle: activity.title, symbol: activity.symbol,
                colorHex: activity.colorHex, slotID: UUID(), start: start, people: people,
                total: activity.price * Double(people),
                bookedAt: Calendar.current.date(byAdding: .day, value: -3, to: start)!,
                cardBrand: brand.rawValue, cardLast4: last4,
                paymentReference: PaymentSimulator.makeReference()
            )
        }
        return [
            pastBooking(1, daysAgo: 6, people: 2, last4: "4242", brand: .visa),    // Sunset Kayaking
            pastBooking(2, daysAgo: 20, people: 1, last4: "4444", brand: .mastercard) // Indoor Bouldering
        ]
    }
}
