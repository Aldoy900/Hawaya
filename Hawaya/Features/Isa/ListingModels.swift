//
//  ListingModels.swift
//  Hawaya · Owner: Isa Althawadi (202300386)
//
//  Sprint 2 · F9: the provider's listings and the store that keeps them.
//  Only Isa edits this file.
// Sprint 4: a rejected listing keeps the admin's reason, the admin queue can change a listing's status.
// Final app (Yousif): a listing also stores its business, hobby, area, length and places, so it can be shown in Discover.
// Final app: listings are saved on the phone, so they are still there after the app is closed.
//

import SwiftUI
import Observation

// MARK: - Status

enum ListingStatus: String, CaseIterable, Identifiable, Codable {
    case live = "Live"
    case pending = "Pending"
    case drafts = "Drafts"

    var id: Self { self }
    var badge: String { self == .drafts ? "Draft" : rawValue }
}

// MARK: - Listing

struct Listing: Identifiable, Codable {
    let id: UUID
    var title: String
    var price: Double          // BD per person
    var slots: [Date]
    var status: ListingStatus
    var rating: Double?
    var reviewCount: Int
    var colorHex: String       // the card's colour, saved as text like "DDCAAD"
    var rejectionReason: String?   // set when an admin sends a listing back to Drafts
    // Shown to explorers once the listing is live
    var provider: String
    var hobby: String
    var governorate: String
    /// Where it happens. Nil for listings made before the form asked for it.
    var area: String?
    var latitude: Double?
    var longitude: Double?
    var about: String
    var durationHours: Double
    var maxGroupSize: Int
    var isIndoor: Bool
    var isBeginnerFriendly: Bool
    /// The account that made it. Nil for the sample listings, which stay on the phone.
    var ownerUID: String?

    init(id: UUID = UUID(),
         title: String,
         price: Double,
         slots: [Date],
         status: ListingStatus,
         rating: Double? = nil,
         reviewCount: Int = 0,
         colorHex: String = "DDCAAD",
         rejectionReason: String? = nil,
         provider: String = Listing.sampleProvider,
         hobby: String = "Pottery",
         governorate: String = "Capital",
         area: String? = nil,
         latitude: Double? = nil,
         longitude: Double? = nil,
         about: String = "",
         durationHours: Double = 2,
         maxGroupSize: Int = 8,
         isIndoor: Bool = true,
         isBeginnerFriendly: Bool = true,
         ownerUID: String? = nil) {
        self.id = id
        self.title = title
        self.price = price
        self.slots = slots
        self.status = status
        self.rating = rating
        self.reviewCount = reviewCount
        self.colorHex = colorHex
        self.rejectionReason = rejectionReason
        self.provider = provider
        self.hobby = hobby
        self.governorate = governorate
        self.area = area
        self.latitude = latitude
        self.longitude = longitude
        self.about = about
        self.durationHours = durationHours
        self.maxGroupSize = maxGroupSize
        self.isIndoor = isIndoor
        self.isBeginnerFriendly = isBeginnerFriendly
        self.ownerUID = ownerUID
    }

    /// "BD 12" or "BD 7.5"
    var priceText: String {
        "BD " + price.formatted(.number.precision(.fractionLength(0...2)))
    }

    /// The summary line shown on the listing card. `peopleComing` is nil until
    /// the bookings have loaded.
    func detail(peopleComing: Int?) -> String {
        let slotText = slots.count == 1 ? "1 slot" : "\(slots.count) slots"
        switch status {
        case .live:
            var parts: [String] = []
            if let peopleComing {
                parts.append(peopleComing == 1 ? "1 person coming" : "\(peopleComing) people coming")
            }
            if let rating {
                parts.append("★ \(rating.formatted(.number.precision(.fractionLength(1)))) (\(reviewCount))")
            }
            return parts.isEmpty ? priceText : parts.joined(separator: " · ")
        case .pending:
            return "\(priceText) · \(slotText) · Awaiting review"
        case .drafts:
            if let rejectionReason { return "Rejected: \(rejectionReason)" }
            return "\(priceText) · \(slotText) · Not published yet"
        }
    }
}

// MARK: - Who is coming

extension [BookingRecord] {
    /// How many people booked each session of a listing. Cancelled bookings don't count.
    func people(for listing: Listing) -> [Date: Int] {
        var people: [Date: Int] = [:]
        for booking in self where booking.activityTitle == listing.title && booking.status != .cancelled {
            people[booking.start, default: 0] += booking.people
        }
        return people
    }
}

// MARK: - Sample listings

extension Listing {
    /// A time `days` from today at `hour`:00.
    private static func slot(_ days: Int, _ hour: Int) -> Date {
        let calendar = Calendar.current
        let day = calendar.date(byAdding: .day, value: days, to: calendar.startOfDay(for: .now))!
        return calendar.date(bySettingHour: hour, minute: 0, second: 0, of: day)!
    }

    /// The studio that owns the sample listings.
    static let sampleProvider = "Clay House Studio"

    static let samples: [Listing] = {
        var list: [Listing] = []

        // Intro to Pottery comes from the team's shared sample data (Shared/SampleData.swift).
        if let activity = SampleData.activities.first(where: { $0.provider == sampleProvider }) {
            list.append(Listing(id: StarterData.id(.listing, 0), title: activity.title, price: activity.price,
                                slots: activity.slots.map(\.start).sorted(),
                                status: .live,
                                rating: activity.rating, reviewCount: activity.reviewCount,
                                colorHex: activity.colorHex,
                                area: activity.area, latitude: activity.latitude, longitude: activity.longitude))
        }

        // Sample Activities
        list += [
            Listing(id: StarterData.id(.listing, 1), title: "Family Pottery Morning", price: 20,
                    slots: [slot(4, 9), slot(6, 9)],
                    status: .live, rating: 4.9, reviewCount: 41,
                    about: "Make a small bowl or animal together. Best for parents with children aged 5 and up."),
            Listing(id: StarterData.id(.listing, 2), title: "Wheel Throwing, Level 2", price: 18,
                    slots: [slot(2, 18), slot(4, 18), slot(6, 18)],
                    status: .pending,
                    about: "For people who can already centre clay. Learn taller shapes and handles.",
                    isBeginnerFriendly: false),
            Listing(id: StarterData.id(.listing, 3), title: "Kids Clay Party", price: 25,
                    slots: [slot(7, 15)],
                    status: .drafts,
                    about: "A clay birthday party with painting. Every child takes one piece home.")
        ]
        // They are all at the same studio.
        for index in list.indices {
            list[index].area = list[0].area
            list[index].latitude = list[0].latitude
            list[index].longitude = list[0].longitude
        }
        return list
    }()
}

// MARK: - Store

/// One copy of the provider's listings, shared by every screen in this feature.
/// The admin queue reads and changes the same list.
@MainActor
@Observable
final class ListingStore {
    static let shared = ListingStore()

    /// Every change is saved straight away.
    var listings: [Listing] = [] {
        didSet { save() }
    }

    private static let saveKey = "hawaya.isa.listings"

    /// Loads the saved listings, or the samples the first time.
    private init() {
        if let data = UserDefaults.standard.data(forKey: Self.saveKey),
           let saved = try? JSONDecoder().decode([Listing].self, from: data) {
            listings = Self.withNewDates(saved)
        } else {
            listings = Listing.samples
        }
        save()
    }

    private func save() {
        if let data = try? JSONEncoder().encode(listings) {
            UserDefaults.standard.set(data, forKey: Self.saveKey)
        }
    }

    /// Sample listings whose dates have all passed get new ones, so the demo
    /// always has sessions to book. A provider's own listings aren't changed.
    private static func withNewDates(_ saved: [Listing]) -> [Listing] {
        var list = saved
        for sample in Listing.samples {
            guard let index = list.firstIndex(where: { $0.id == sample.id || ($0.title == sample.title && $0.ownerUID == nil) }),
                  list[index].slots.allSatisfy({ $0 < .now }) else { continue }
            list[index].slots = sample.slots
        }
        return list
    }

    func listings(with status: ListingStatus) -> [Listing] {
        listings.filter { $0.status == status }
    }

    /// The signed-in provider's business name, from their approved details (F12).
    var businessName: String {
        let name = UserSession.shared.vendor?.businessName ?? ""
        return name.isEmpty ? Listing.sampleProvider : name
    }

    /// Only the signed-in provider's own listings.
    func myListings(with status: ListingStatus) -> [Listing] {
        listings(with: status).filter { $0.provider == businessName }
    }

    func listing(withID id: UUID) -> Listing? {
        listings.first { $0.id == id }
    }

    func add(_ listing: Listing) {
        listings.insert(listing, at: 0)
        Task { await send(listing) }
    }

    func update(_ listing: Listing) {
        guard let index = listings.firstIndex(where: { $0.id == listing.id }) else { return }
        listings[index] = listing
        Task { await send(listing) }
    }

    /// Cancels the bookings of its coming sessions, so those people are told,
    /// then deletes it. If that fails (no internet), nothing is deleted.
    func delete(_ listing: Listing) async throws {
        if listing.status == .live {
            try await cancelBookings(of: listing, reason: "The provider removed this activity")
        }
        if listing.ownerUID != nil && AuthService.isFirebaseOn {
            do {
                try await AuthService.deleteShared(in: Self.collection, id: listing.id)
            } catch {
                // A listing that never got online has nothing to delete there.
                if !unsent.ids.contains(listing.id) { throw error }
            }
        }
        unsent.ids.remove(listing.id)
        listings.removeAll { $0.id == listing.id }
    }

    /// Cancels every coming booking of a listing, or of one session if `start` is set.
    func cancelBookings(of listing: Listing, at start: Date? = nil, reason: String) async throws {
        let bookings = try await AuthService.bookings(forProvider: listing.provider)
        for booking in bookings where booking.activityTitle == listing.title && booking.status == .booked
            && booking.start > .now && (start == nil || booking.start == start) {
            try await AuthService.cancelAsProvider(booking, reason: reason)
        }
    }

    // MARK: Firebase

    private static let collection = "listings"
    private let unsent = UnsentChanges(key: "hawaya.isa.unsentListings")

    /// Saves a provider's own listing online. If it fails, `refresh` tries again.
    private func send(_ listing: Listing) async {
        guard listing.ownerUID != nil else { return }
        unsent.ids.insert(listing.id)
        do {
            try await AuthService.saveShared(listing, in: Self.collection, id: listing.id)
            unsent.ids.remove(listing.id)
        } catch {
            print("Listing not sent yet: \(error.localizedDescription)")
        }
    }

    /// Loads the listings this user may see: a provider's own, everything for
    /// the admin, and only the live ones for everyone else.
    func refresh() async {
        let session = UserSession.shared
        let uid = session.uid
        for listing in listings where listing.ownerUID == uid && unsent.ids.contains(listing.id) {
            await send(listing)
        }
        let online: [Listing]?
        switch session.role {
        case .provider: online = try? await AuthService.loadShared(Listing.self, in: Self.collection, where: "ownerUID", is: uid)
        case .admin: online = try? await AuthService.loadShared(Listing.self, in: Self.collection)
        case .explorer, .host:
            online = try? await AuthService.loadShared(Listing.self, in: Self.collection,
                                                       where: "status", is: ListingStatus.live.rawValue)
        }
        guard let online, uid == session.uid else { return }
        // Keep anything still waiting to be sent, and the samples if they aren't in Firebase.
        let waiting = unsent.ids
        let hasStarterData = ActivityStore.shared.isOnline
        let kept = listings.filter { waiting.contains($0.id) || ($0.ownerUID == nil && !hasStarterData) }
        listings = online.filter { !waiting.contains($0.id) } + kept

        // The provider's app gives the sample listings new dates once theirs have passed.
        guard session.role == .provider else { return }
        for listing in Self.withNewDates(online) where listing.slots != online.first(where: { $0.id == listing.id })?.slots {
            update(listing)
        }
    }

    /// Used by the admin queue: approving makes a listing Live, rejecting sends it back to Drafts.
    func setStatus(of id: UUID, to status: ListingStatus, reason: String? = nil) {
        guard let index = listings.firstIndex(where: { $0.id == id }) else { return }
        listings[index].status = status
        listings[index].rejectionReason = reason
        guard listings[index].ownerUID != nil else { return }
        Task {
            // If this fails, the listing is waiting again after the next refresh.
            try? await AuthService.changeShared(Listing.self, in: Self.collection, id: id,
                                                fields: ["status", "rejectionReason"]) { listing in
                listing.status = status
                listing.rejectionReason = reason
                return true
            }
        }
    }
}
