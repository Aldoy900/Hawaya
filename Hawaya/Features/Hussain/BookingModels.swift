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
//  Sprint 4: a booking can be changed or cancelled until 24 hours before it
//  starts, and checking in marks it completed. My Log and Reviews can read
//  `completed` to know what the user really attended.
//

import Foundation
import Observation

/// Where a booking is in its life.
enum BookingStatus: String {
    case upcoming = "Upcoming"
    case completed = "Completed"        // the user checked in
    case missed = "Not attended"        // the time passed without a check-in
    case cancelled = "Cancelled"
}

/// One confirmed, paid booking.
struct Booking: Identifiable, Hashable, Codable {
    let id: UUID
    let activityTitle: String
    let symbol: String
    let colorHex: String
    // These four can change when the user changes the booking (Sprint 4).
    var slotID: UUID
    var start: Date
    var people: Int
    var total: Double        // BD, price × people
    let bookedAt: Date
    // Sprint 3: how it was paid. Only the brand and last 4 digits are kept.
    let cardBrand: String    // e.g. "Visa"
    let cardLast4: String    // e.g. "4242"
    let paymentReference: String   // e.g. "HWY-7F3A9C"

    // Sprint 4: empty until it happens. Bookings saved in Sprint 3 still load.
    var checkedInAt: Date?
    var cancelledAt: Date?
    // Final app: the provider's reason, if they cancelled the session (F9).
    var providerReason: String?

    /// Changing and cancelling close this long before the start.
    static let changeHours = 24

    var status: BookingStatus {
        if cancelledAt != nil { return .cancelled }
        if checkedInAt != nil { return .completed }
        return start < .now ? .missed : .upcoming
    }

    /// The last moment the booking can be changed or cancelled.
    var changeDeadline: Date {
        start.addingTimeInterval(-Double(Self.changeHours) * 60 * 60)
    }

    var canChange: Bool { status == .upcoming && Date.now < changeDeadline }

    /// "BD 24" or "BD 7.5"
    var totalText: String {
        "BD " + total.formatted(.number.precision(.fractionLength(0...2)))
    }

    /// e.g. "Visa •••• 4242"
    var cardText: String { "\(cardBrand) •••• \(cardLast4)" }

    /// The activity this booking is for. Titles are used because the sample
    /// activities get new ids every time the app starts.
    var activity: Activity? {
        ActivityCatalog.shared.all.first { $0.title == activityTitle }
    }
}

/// Why a booking could not be made.
enum BookingError: Error, Equatable {
    /// Someone else took the last place(s) while the user was choosing.
    case slotTaken
    /// The slot still has places, but fewer than the number of people.
    case notEnoughPlaces(left: Int)
    /// It is less than 24 hours before the start (Sprint 4).
    case tooLate

    var title: String {
        switch self {
        case .slotTaken: return "Slot taken"
        case .notEnoughPlaces: return "Not enough places"
        case .tooLate: return "Too late to change"
        }
    }

    var message: String {
        switch self {
        case .slotTaken:
            return "Sorry, someone just booked the last place at this time. Please pick another time."
        case .notEnoughPlaces(let left):
            return "Only \(left) place\(left == 1 ? " is" : "s are") left at this time. Lower the number of people or pick another time."
        case .tooLate:
            return "Bookings can be changed or cancelled until \(Booking.changeHours) hours before they start."
        }
    }
}

/// Keeps the user's bookings, saves them on the phone, and checks every
/// booking against the places really left, like a server would.
@Observable
final class BookingStore {
    /// All bookings, newest first.
    private(set) var bookings: [Booking] = []

    /// Places other explorers took since the sample data was loaded, keyed
    /// by slot id. The user's own places are counted from `bookings`.
    private var takenByOthers: [UUID: Int] = [:]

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
        bookings.filter { $0.status == .upcoming }.sorted { $0.start < $1.start }
    }

    /// Completed, missed and cancelled bookings, most recent first.
    var past: [Booking] {
        bookings.filter { $0.status != .upcoming }.sorted { $0.start > $1.start }
    }

    /// Bookings the user checked in to, for My Log and Reviews (Sprint 4).
    var completed: [Booking] {
        bookings.filter { $0.status == .completed }.sorted { $0.start > $1.start }
    }

    /// The newest version of a booking, so screens show changes straight away.
    func booking(_ id: UUID) -> Booking? {
        bookings.first { $0.id == id }
    }

    /// Total spent in BD. Cancelled bookings were refunded, so they don't count.
    var totalSpent: Double {
        bookings.filter { $0.status != .cancelled }.reduce(0) { $0 + $1.total }
    }

    // MARK: - Places

    /// How many places are left in a slot right now. When a booking is being
    /// changed, its own places are ignored because they would be given back.
    func placesLeft(in slot: TimeSlot, ignoring changing: Booking? = nil) -> Int {
        let title = ActivityCatalog.shared.all.first { activity in
            activity.slots.contains { $0.id == slot.id }
        }?.title
        let mine = bookings
            .filter { $0.status != .cancelled && $0.id != changing?.id }
            .filter { $0.slotID == slot.id || ($0.activityTitle == title && $0.start == slot.start) }
            .reduce(0) { $0 + $1.people }
        return max(slot.spotsLeft - takenByOthers[slot.id, default: 0] - mine, 0)
    }

    /// Checks the slot again before the user pays, and throws why it
    /// can't be booked. Nothing is charged if this fails.
    func checkAvailability(of slot: TimeSlot, people: Int, changing: Booking? = nil) throws {
        // Another explorer got there first: their booking lands now.
        if lastPlaceGoesToSomeoneElse.contains(slot.id) {
            lastPlaceGoesToSomeoneElse.remove(slot.id)
            takenByOthers[slot.id, default: 0] += placesLeft(in: slot)
        }
        let left = placesLeft(in: slot, ignoring: changing)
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
        save()
        shareWithProvider(booking)
        return booking
    }

    // MARK: - Changing, cancelling and checking in (Sprint 4)

    /// Moves a booking to another time or number of people.
    func change(_ booking: Booking, to slot: TimeSlot, people: Int, pricePerPerson: Double) throws {
        guard let index = bookings.firstIndex(where: { $0.id == booking.id }) else { return }
        guard bookings[index].canChange else { throw BookingError.tooLate }
        try checkAvailability(of: slot, people: people, changing: booking)
        bookings[index].slotID = slot.id
        bookings[index].start = slot.start
        bookings[index].people = people
        bookings[index].total = pricePerPerson * Double(people)
        save()
        shareWithProvider(bookings[index])
    }

    /// Cancels a booking. Its places open up again straight away.
    func cancel(_ booking: Booking) throws {
        guard let index = bookings.firstIndex(where: { $0.id == booking.id }) else { return }
        guard bookings[index].canChange else { throw BookingError.tooLate }
        bookings[index].cancelledAt = .now
        save()
        shareWithProvider(bookings[index])
    }

    /// Marks a booking completed once its QR code has been scanned.
    func checkIn(_ booking: Booking) {
        guard let index = bookings.firstIndex(where: { $0.id == booking.id }),
              bookings[index].status == .upcoming else { return }
        bookings[index].checkedInAt = .now
        save()
        shareWithProvider(bookings[index])
    }

    // MARK: - Sessions cancelled by the provider (F9)

    /// Asks Firebase if a provider cancelled a session the user booked, and
    /// cancels it here too. Returns a message for each one, to show the user.
    func loadProviderCancellations() async -> [String] {
        let uid = UserSession.shared.uid
        guard let online = try? await AuthService.bookings(ofUser: uid),
              uid == UserSession.shared.uid else { return [] }
        var messages: [String] = []
        for record in online {
            guard let reason = record.cancelReason,
                  let index = bookings.firstIndex(where: { $0.id.uuidString == record.id }),
                  bookings[index].cancelledAt == nil else { continue }
            bookings[index].cancelledAt = .now
            bookings[index].providerReason = reason
            messages.append("\(record.provider) cancelled \(record.activityTitle) on \(record.start.formatted(date: .abbreviated, time: .shortened)): \(reason). \(bookings[index].totalText) was refunded.")
        }
        if !messages.isEmpty { save() }
        return messages
    }

    // MARK: - Showing the provider who booked (F9)

    /// Saves the booking online with the user's name, so the provider sees it.
    /// If this fails (no internet), the user's own booking is still kept.
    private func shareWithProvider(_ booking: Booking) {
        guard let provider = booking.activity?.provider else { return }
        let status: BookingRecord.Status = switch booking.status {
        case .cancelled: .cancelled
        case .completed: .checkedIn
        case .upcoming, .missed: .booked
        }
        let session = UserSession.shared
        let record = BookingRecord(id: booking.id.uuidString, uid: session.uid, userName: session.name,
                                   activityTitle: booking.activityTitle, provider: provider,
                                   start: booking.start, people: booking.people, status: status)
        Task { try? await AuthService.shareBooking(record) }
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
                paymentReference: PaymentSimulator.makeReference(),
                checkedInAt: start
            )
        }
        return [
            pastBooking(1, daysAgo: 6, people: 2, last4: "4242", brand: .visa),    // Sunset Kayaking
            pastBooking(2, daysAgo: 20, people: 1, last4: "4444", brand: .mastercard) // Indoor Bouldering
        ]
    }
}
