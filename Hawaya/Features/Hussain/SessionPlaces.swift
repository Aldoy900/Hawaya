//
//  SessionPlaces.swift
//  Hawaya · Owner: Hussain Abbass (202402527) · Final app · Feature F5 (Booking)
//
//  The places everyone booked, from Firebase. Booking, Discover, the map and the
//  calendar all count with this one list, so a full session is full everywhere.
//

import Foundation
import Observation

/// The places one booking takes in a session. Everyone can read these, so there
/// is no name in them. It has the same id as the booking.
struct PlaceRecord: Identifiable, Codable {
    static let collection = "places"

    let id: UUID
    let activity: String     // from `key(for:)`
    let start: Date
    let people: Int
    /// When Firebase saved it, by the server's clock. Nil for sample places.
    var savedAt: Date?

    /// The title and the provider, because two providers can use the same title.
    static func key(for activity: Activity) -> String {
        "\(activity.title) | \(activity.provider)"
    }

    /// The order in which Firebase saved the places. The id decides a tie, so
    /// every phone gets the same order.
    static func wasFirst(_ a: PlaceRecord, _ b: PlaceRecord) -> Bool {
        let first = a.savedAt ?? .distantPast
        let second = b.savedAt ?? .distantPast
        return first == second ? a.id.uuidString < b.id.uuidString : first < second
    }
}

@Observable
final class SessionPlaces {
    static let shared = SessionPlaces()
    private init() {}

    private var records: [PlaceRecord] = []

    /// Loads the places of every activity. With no internet, the numbers from
    /// before stay.
    func refresh() async {
        guard let latest = try? await AuthService.loadShared(PlaceRecord.self, in: PlaceRecord.collection) else { return }
        records = latest
    }

    /// Loads the places of one activity. Throws if the server can't be reached.
    func reload(for activity: Activity) async throws {
        let key = PlaceRecord.key(for: activity)
        let latest = try await AuthService.loadPlaces(of: key)
        records = records.filter { $0.activity != key } + latest
    }

    /// Everyone's places in one session, the first saved first.
    func booked(in slot: TimeSlot, of activity: Activity) -> [PlaceRecord] {
        let key = PlaceRecord.key(for: activity)
        return records
            .filter { $0.activity == key && $0.start.isSameSession(as: slot.start) }
            .sorted { PlaceRecord.wasFirst($0, $1) }
    }

    /// A booking was cancelled, so its places are free again.
    func remove(_ bookingID: UUID) {
        records.removeAll { $0.id == bookingID }
    }
}

extension Activity {
    /// The coming sessions that still have places, soonest first.
    var openSlots: [TimeSlot] {
        slots
            .filter { slot in
                let taken = SessionPlaces.shared.booked(in: slot, of: self).reduce(0) { $0 + $1.people }
                return slot.start > .now && slot.spotsLeft > taken
            }
            .sorted { $0.start < $1.start }
    }
}
