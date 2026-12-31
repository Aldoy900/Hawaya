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
//  Final app: "Slot taken" is real. Each booking also saves how many places it
//  takes (PlaceRecord), and the places are checked again before and after paying.
//  If two people pay at the same moment, the one Firebase saved first gets the place.
//  Bookings are saved in Firebase too, so they follow the account to any phone.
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
    /// Check-in stays open this long after the start, for people who arrive late.
    static let lateCheckInHours = 2

    var status: BookingStatus {
        if cancelledAt != nil { return .cancelled }
        if checkedInAt != nil { return .completed }
        let checkInCloses = start.addingTimeInterval(Double(Self.lateCheckInHours) * 60 * 60)
        return checkInCloses < .now ? .missed : .upcoming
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

extension Date {
    /// Firebase can round a date by a tiny bit, so sessions aren't compared with ==.
    func isSameSession(as other: Date) -> Bool {
        abs(timeIntervalSince(other)) < 1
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
    /// Firebase can't be reached, so nobody can say if the place is free.
    case noConnection

    var title: String {
        switch self {
        case .slotTaken: return "Slot taken"
        case .notEnoughPlaces: return "Not enough places"
        case .tooLate: return "Too late to change"
        case .noConnection: return "Not booked"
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
        case .noConnection:
            return "Hawaya can't be reached right now. Check your internet and try again."
        }
    }
}

/// Keeps the user's bookings, saves them on the phone and in Firebase, and
/// checks every booking against the places other people booked.
@Observable
final class BookingStore {
    /// All bookings, newest first.
    private(set) var bookings: [Booking] = []

    /// The account these bookings belong to.
    private let uid = UserSession.shared.uid
    /// True once the bookings in Firebase have been read. Nothing is uploaded
    /// before that, so an empty phone can't replace the saved list.
    private var isSynced = false

    /// Each signed-in user gets their own saved list.
    private var saveKey: String { "hawaya.hussain.bookings." + (uid.isEmpty ? "guest" : uid) }

    /// Remembers that the phone has changes Firebase doesn't have yet.
    private var needsUpload: Bool {
        get { UserDefaults.standard.bool(forKey: saveKey + ".needsUpload") }
        set { UserDefaults.standard.set(newValue, forKey: saveKey + ".needsUpload") }
    }

    init() {
        load()
    }

    // MARK: - Upcoming and past

    /// Bookings the user can still check in to, soonest first.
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

    /// Loads the places other people booked for one activity. With no internet,
    /// the numbers from before stay.
    func refreshPlaces(for activity: Activity) async {
        try? await SessionPlaces.shared.reload(for: activity)
    }

    /// How many places are left in a slot right now: the places it started with,
    /// minus the user's own bookings and everyone else's. When a booking is being
    /// changed, its own places are ignored because they would be given back.
    func placesLeft(in slot: TimeSlot, ignoring changing: Booking? = nil) -> Int {
        guard let activity = ActivityCatalog.shared.all.first(where: { activity in
            activity.slots.contains { $0.id == slot.id }
        }) else { return slot.spotsLeft }

        let mine = bookings
            .filter { $0.status != .cancelled && $0.id != changing?.id }
            .filter { $0.activityTitle == activity.title && $0.start.isSameSession(as: slot.start) }
            .reduce(0) { $0 + $1.people }
        let others = SessionPlaces.shared.booked(in: slot, of: activity)
            .filter { place in !bookings.contains { $0.id == place.id } }
            .reduce(0) { $0 + $1.people }
        return max(slot.spotsLeft - mine - others, 0)
    }

    /// How many people are going to the session of this booking, the user's
    /// group included. Nil if the activity isn't listed any more.
    func peopleGoing(to booking: Booking) -> Int? {
        guard let activity = booking.activity,
              let slot = activity.slots.first(where: { $0.start.isSameSession(as: booking.start) }) else { return nil }
        return activity.maxGroupSize - placesLeft(in: slot)
    }

    /// Checks the slot again before the user pays, and throws why it can't be
    /// booked. Call `refreshPlaces` first to have the newest numbers.
    func checkAvailability(of slot: TimeSlot, people: Int, changing: Booking? = nil) throws {
        let left = placesLeft(in: slot, ignoring: changing)
        guard left > 0 else { throw BookingError.slotTaken }
        guard people <= left else { throw BookingError.notEnoughPlaces(left: left) }
    }

    // MARK: - Booking

    /// Saves a booking after the payment went through. Throws if someone else
    /// got the last place first.
    @discardableResult
    func book(_ activity: Activity, slot: TimeSlot, people: Int, payment: PaymentReceipt) async throws -> Booking {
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
        do {
            try await reserve(booking, of: activity, in: slot)
        } catch {
            SessionPlaces.shared.remove(booking.id)
            // Take the online copies away again. The places go first, see firestore.rules.
            // In a Task, because with no internet this would keep the user waiting.
            Task {
                try? await AuthService.deleteShared(in: PlaceRecord.collection, id: booking.id)
                try? await AuthService.deleteShared(in: "bookings", id: booking.id)
            }
            throw error
        }
        bookings.insert(booking, at: 0)
        save()
        return booking
    }

    /// Saves the booking and its places online, then reads everyone's places in
    /// the session again. If two people book the last place at the same moment,
    /// both are saved, but only the one Firebase saved first fits.
    private func reserve(_ booking: Booking, of activity: Activity, in slot: TimeSlot) async throws {
        do {
            try await SessionPlaces.shared.reload(for: activity)   // stops here with no internet
            try await AuthService.shareBooking(record(of: booking, for: activity))
            try await AuthService.savePlaces(places(of: booking, for: activity))
            try await SessionPlaces.shared.reload(for: activity)
        } catch {
            throw BookingError.noConnection
        }
        let queue = SessionPlaces.shared.booked(in: slot, of: activity)
        guard let position = queue.firstIndex(where: { $0.id == booking.id }) else { return }   // no Firebase
        let before = queue[..<position].reduce(0) { $0 + $1.people }
        let left = slot.spotsLeft - before
        if left <= 0 { throw BookingError.slotTaken }
        if left < booking.people { throw BookingError.notEnoughPlaces(left: left) }
    }

    // MARK: - Changing, cancelling and checking in (Sprint 4)

    /// Moves a booking to another time or number of people.
    func change(_ booking: Booking, of activity: Activity, to slot: TimeSlot, people: Int) async throws {
        guard let old = self.booking(booking.id) else { return }
        guard old.canChange else { throw BookingError.tooLate }
        try checkAvailability(of: slot, people: people, changing: old)

        var changed = old
        changed.slotID = slot.id
        changed.start = slot.start
        changed.people = people
        changed.total = activity.price * Double(people)
        do {
            try await reserve(changed, of: activity, in: slot)
        } catch {
            share(old)      // puts the old time back online
            throw error
        }
        guard let index = bookings.firstIndex(where: { $0.id == old.id }) else { return }
        bookings[index] = changed
        save()
    }

    /// Cancels a booking. Its places open up again straight away.
    func cancel(_ booking: Booking) throws {
        guard let index = bookings.firstIndex(where: { $0.id == booking.id }) else { return }
        guard bookings[index].canChange else { throw BookingError.tooLate }
        bookings[index].cancelledAt = .now
        save()
        SessionPlaces.shared.remove(booking.id)
        share(bookings[index])
    }

    // MARK: - What the provider did (F9)

    /// Asks Firebase if a provider marked the user as arrived or cancelled their
    /// session, and does the same here. Returns a message for each one. Only the
    /// provider can confirm that someone came, so XP and reviews can be trusted.
    func loadProviderChanges() async -> [String] {
        guard let online = try? await AuthService.bookings(ofUser: uid) else { return [] }
        var messages: [String] = []
        for record in online {
            guard let index = bookings.firstIndex(where: { $0.id.uuidString == record.id }),
                  bookings[index].cancelledAt == nil, bookings[index].checkedInAt == nil else { continue }
            if record.status == .checkedIn {
                bookings[index].checkedInAt = .now
                messages.append("\(record.provider) checked you in to \(record.activityTitle). You can review it now.")
            }
            guard let reason = record.cancelReason else { continue }
            bookings[index].cancelledAt = .now
            bookings[index].providerReason = reason
            messages.append("\(record.provider) cancelled \(record.activityTitle) on \(record.start.formatted(date: .abbreviated, time: .shortened)): \(reason). \(bookings[index].totalText) was refunded.")
        }
        if !messages.isEmpty { save() }
        return messages
    }

    // MARK: - Sharing the booking (F9)

    /// The booking with the user's name, for the provider.
    private func record(of booking: Booking, for activity: Activity) -> BookingRecord {
        BookingRecord(id: booking.id.uuidString, uid: uid, userName: UserSession.shared.name,
                      activityTitle: booking.activityTitle, provider: activity.provider,
                      start: booking.start, people: booking.people,
                      status: booking.status == .cancelled ? .cancelled : .booked)
    }

    /// The places the booking takes, for everyone.
    private func places(of booking: Booking, for activity: Activity) -> PlaceRecord {
        PlaceRecord(id: booking.id, activity: PlaceRecord.key(for: activity),
                    start: booking.start, people: booking.people)
    }

    /// Saves a cancelled booking online and gives back its places. Also sends a
    /// booking again that didn't reach Firebase. If this fails (no internet), it
    /// is tried again the next time the app opens.
    private func share(_ booking: Booking) {
        // Only the provider can change a completed booking online.
        guard let activity = booking.activity, booking.status != .completed else { return }
        let record = self.record(of: booking, for: activity)
        let place = self.places(of: booking, for: activity)
        Task {
            do {
                // The booking goes first: Firebase only accepts places that belong to one.
                try await AuthService.shareBooking(record)
                if record.status == .cancelled {
                    try await AuthService.deleteShared(in: PlaceRecord.collection, id: place.id)
                } else {
                    try await AuthService.savePlaces(place)
                }
            } catch {
                print("Booking not shared yet: \(error.localizedDescription)")
            }
        }
    }

    // MARK: - Saving

    /// Gets the user's bookings from Firebase, so they are there on any phone.
    /// Runs each time the app opens. Bookings are never removed from the list,
    /// so the phone's list and the online one are joined.
    func loadFromFirebase() async {
        guard let online = try? await AuthService.loadList(Booking.self, field: "bookings", uid: uid) else { return }
        isSynced = true
        // If both have a booking, the phone's copy is only used if it was never uploaded.
        let first = needsUpload ? bookings : online
        let second = needsUpload ? online : bookings
        let missing = second.filter { booking in !first.contains { $0.id == booking.id } }
        bookings = (first + missing).sorted { $0.bookedAt > $1.bookedAt }
        saveOnPhone()
        if needsUpload {
            for booking in bookings where booking.start > .now { share(booking) }
        }
        if needsUpload || bookings.count > online.count { upload() }
    }

    /// Saves a change on the phone and in Firebase.
    private func save() {
        saveOnPhone()
        needsUpload = true
        if isSynced { upload() }
    }

    private func upload() {
        let latest = bookings
        Task {
            do {
                try await AuthService.saveList(latest, field: "bookings", uid: uid)
                needsUpload = false
            } catch {
                print("Bookings not uploaded yet: \(error.localizedDescription)")
            }
        }
    }

    /// Writes all bookings to the phone as JSON.
    private func saveOnPhone() {
        if let data = try? JSONEncoder().encode(bookings) {
            UserDefaults.standard.set(data, forKey: saveKey)
        }
    }

    /// Loads the copy on the phone. A new account starts with no bookings.
    private func load() {
        if let data = UserDefaults.standard.data(forKey: saveKey),
           let saved = try? JSONDecoder().decode([Booking].self, from: data) {
            // Older versions added two example bookings, checked in exactly at their start.
            bookings = saved.filter { $0.checkedInAt != $0.start }
        }
    }
}
