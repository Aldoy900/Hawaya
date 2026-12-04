//
//  Models.swift
//  Hawaya · Owner: Yousif Aldoy (202404213) · Sprint 1 (agreed by the whole team on day 1)
//
//  The data types every feature shares. Only Yousif changes this file.
//  Feature-only types (bookings, reviews, listings…) live in each member's own folder.
//

import Foundation
import CoreLocation

/// The four kinds of Hawaya users. The role is picked on the sign-up screen.
enum UserRole: String, CaseIterable, Identifiable, Codable {
    case explorer, provider, host, admin

    var id: String { rawValue }

    var title: String {
        switch self {
        case .explorer: "Explorer"
        case .provider: "Activity Provider"
        case .host: "Community Host"
        case .admin: "Admin"
        }
    }
}

/// One bookable session of an activity, for example "Saturday 16:00".
struct TimeSlot: Identifiable, Hashable, Codable {
    let id: UUID
    let start: Date
    /// How many places were still free when the data was loaded.
    let spotsLeft: Int

    var isFull: Bool { spotsLeft == 0 }
}

/// A hobby or experience someone can discover, view on the map and book.
struct Activity: Identifiable, Hashable, Codable {
    let id: UUID
    let title: String
    let provider: String
    let hobby: String          // matches an interest picked in onboarding, e.g. "Pottery"
    let area: String           // e.g. "Adliya"
    let governorate: String    // Capital, Muharraq, Northern or Southern
    let latitude: Double
    let longitude: Double
    let price: Double          // BD per person
    let durationHours: Double
    let maxGroupSize: Int
    let level: String
    let isIndoor: Bool
    let isBeginnerFriendly: Bool
    let about: String
    let rating: Double
    let reviewCount: Int
    let symbol: String         // SF Symbol used on cards and map pins
    let colorHex: String       // card colour
    let slots: [TimeSlot]

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    /// "BD 12" or "BD 7.5"
    var priceText: String {
        "BD " + price.formatted(.number.precision(.fractionLength(0...2)))
    }

    /// The earliest slot in the future that still has places.
    var nextOpenSlot: TimeSlot? {
        slots.filter { !$0.isFull && $0.start > .now }.min { $0.start < $1.start }
    }
}
