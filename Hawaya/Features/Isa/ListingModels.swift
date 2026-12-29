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
    var bookingsThisWeek: Int
    var rating: Double?
    var reviewCount: Int
    var colorHex: String       // the card's colour, saved as text like "DDCAAD"
    var rejectionReason: String?   // set when an admin sends a listing back to Drafts
    // Shown to explorers once the listing is live
    var provider: String
    var hobby: String
    var governorate: String
    var about: String
    var durationHours: Double
    var maxGroupSize: Int
    var isIndoor: Bool
    var isBeginnerFriendly: Bool

    init(id: UUID = UUID(),
         title: String,
         price: Double,
         slots: [Date],
         status: ListingStatus,
         bookingsThisWeek: Int = 0,
         rating: Double? = nil,
         reviewCount: Int = 0,
         colorHex: String = "DDCAAD",
         rejectionReason: String? = nil,
         provider: String = Listing.sampleProvider,
         hobby: String = "Pottery",
         governorate: String = "Capital",
         about: String = "",
         durationHours: Double = 2,
         maxGroupSize: Int = 8,
         isIndoor: Bool = true,
         isBeginnerFriendly: Bool = true) {
        self.id = id
        self.title = title
        self.price = price
        self.slots = slots
        self.status = status
        self.bookingsThisWeek = bookingsThisWeek
        self.rating = rating
        self.reviewCount = reviewCount
        self.colorHex = colorHex
        self.rejectionReason = rejectionReason
        self.provider = provider
        self.hobby = hobby
        self.governorate = governorate
        self.about = about
        self.durationHours = durationHours
        self.maxGroupSize = maxGroupSize
        self.isIndoor = isIndoor
        self.isBeginnerFriendly = isBeginnerFriendly
    }

    var tint: Color { Color(hex: colorHex) }

    /// "BD 12" or "BD 7.5"
    var priceText: String {
        "BD " + price.formatted(.number.precision(.fractionLength(0...2)))
    }

    /// The summary line shown on the listing card.
    var detail: String {
        let slotText = slots.count == 1 ? "1 slot" : "\(slots.count) slots"
        switch status {
        case .live:
            var text = "\(bookingsThisWeek) bookings this week"
            if let rating {
                text += " · ★ \(rating.formatted(.number.precision(.fractionLength(1)))) (\(reviewCount))"
            }
            return text
        case .pending:
            return "\(priceText) · \(slotText) · Awaiting review"
        case .drafts:
            if let rejectionReason { return "Rejected: \(rejectionReason)" }
            return "\(priceText) · \(slotText) · Not published yet"
        }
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
            let booked = activity.slots.reduce(0) { $0 + activity.maxGroupSize - $1.spotsLeft }
            list.append(Listing(title: activity.title, price: activity.price,
                                slots: activity.slots.map(\.start).sorted(),
                                status: .live, bookingsThisWeek: booked,
                                rating: activity.rating, reviewCount: activity.reviewCount,
                                colorHex: activity.colorHex))
        }

        // Sample Activities
        list += [
            Listing(title: "Family Pottery Morning", price: 20,
                    slots: [slot(4, 9), slot(6, 9)],
                    status: .live, bookingsThisWeek: 7, rating: 4.9, reviewCount: 41,
                    about: "Make a small bowl or animal together. Best for parents with children aged 5 and up."),
            Listing(title: "Wheel Throwing, Level 2", price: 18,
                    slots: [slot(2, 18), slot(4, 18), slot(6, 18)],
                    status: .pending,
                    about: "For people who can already centre clay. Learn taller shapes and handles.",
                    isBeginnerFriendly: false),
            Listing(title: "Kids Clay Party", price: 25,
                    slots: [slot(7, 15)],
                    status: .drafts,
                    about: "A clay birthday party with painting. Every child takes one piece home.")
        ]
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
            guard let index = list.firstIndex(where: { $0.title == sample.title && $0.provider == sample.provider }),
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
    }

    func update(_ listing: Listing) {
        guard let index = listings.firstIndex(where: { $0.id == listing.id }) else { return }
        listings[index] = listing
    }

    func delete(_ listing: Listing) {
        listings.removeAll { $0.id == listing.id }
    }

    /// Used by the admin queue: approving makes a listing Live, rejecting sends it back to Drafts.
    func setStatus(of id: UUID, to status: ListingStatus, reason: String? = nil) {
        guard let index = listings.firstIndex(where: { $0.id == id }) else { return }
        listings[index].status = status
        listings[index].rejectionReason = reason
    }

    /// Puts the sample listings back, so the demo can be run again.
    func reset() {
        listings = Listing.samples
    }
}
