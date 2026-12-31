//
//  ActivityCatalog.swift
//  Hawaya · Owner: Yousif Aldoy (202404213) · Final app · Feature F2 (linking)
//
//  Every activity an explorer can book: the sample activities plus the
//  providers' listings an admin approved (Isa's F9 and F10). Discover, the
//  map, the Saved list and the calendar all read from here.
//

import Foundation

final class ActivityCatalog {
    static let shared = ActivityCatalog()
    private init() {}

    /// A listing only stores the dates of its sessions, so each session's id is
    /// made once and remembered. Booking needs the same id every time.
    private var slotIDs: [String: UUID] = [:]

    var all: [Activity] {
        SampleData.activities + liveListings
    }

    /// False only for an old listing with no pin. It isn't on the map, and its
    /// details show no distance or directions.
    func hasPlace(_ activity: Activity) -> Bool {
        guard let listing = ListingStore.shared.listing(withID: activity.id) else { return true }
        return listing.latitude != nil && listing.longitude != nil
    }

    /// Approved listings as activities. "Intro to Pottery" is in both lists, so
    /// a listing that is already a sample activity is left out.
    private var liveListings: [Activity] {
        ListingStore.shared.listings(with: .live)
            .filter { listing in
                !SampleData.activities.contains { $0.title == listing.title && $0.provider == listing.provider }
            }
            .map { makeActivity(from: $0) }
    }

    private func makeActivity(from listing: Listing) -> Activity {
        // Same icon and colour as other activities of this hobby.
        let similar = SampleData.activities.first { $0.hobby == listing.hobby }
        return Activity(
            id: listing.id, title: listing.title, provider: listing.provider, hobby: listing.hobby,
            area: listing.area ?? "\(listing.governorate) Governorate", governorate: listing.governorate,
            latitude: listing.latitude ?? 26.2285,      // Manama, but `hasPlace` is false then
            longitude: listing.longitude ?? 50.5860,
            price: listing.price, durationHours: listing.durationHours,
            maxGroupSize: listing.maxGroupSize,
            level: listing.isBeginnerFriendly ? "Beginner" : "All levels",
            isIndoor: listing.isIndoor, isBeginnerFriendly: listing.isBeginnerFriendly,
            about: listing.about, rating: listing.rating ?? 0, reviewCount: listing.reviewCount,
            symbol: similar?.symbol ?? "sparkles", colorHex: similar?.colorHex ?? "DDCAAD",
            slots: listing.slots.map { start in
                TimeSlot(id: slotID(listing: listing.id, start: start), start: start,
                         spotsLeft: listing.maxGroupSize)
            }
        )
    }

    private func slotID(listing: UUID, start: Date) -> UUID {
        let key = "\(listing.uuidString)-\(start.timeIntervalSince1970)"
        if let saved = slotIDs[key] { return saved }
        let new = UUID()
        slotIDs[key] = new
        return new
    }
}
