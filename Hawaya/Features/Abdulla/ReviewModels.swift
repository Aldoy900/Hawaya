//
//  ReviewModels.swift
//  Hawaya · Owner: Abdulla Albuti (202401334) · F8 Reviews
//
//  The data types used by the review screens. They live in Abdulla's own
//  folder because only F8 uses them.
//

import Foundation
import Observation

/// One review that a user writes about an activity they did.
struct Review: Identifiable, Hashable {
    let id: UUID
    let activityTitle: String
    let stars: Int            // 1 to 5
    let tags: [String]        // e.g. "Friendly host"
    let text: String          // can be empty, the stars are enough
    let showName: Bool        // false = posted as "Anonymous explorer"
    let date: Date

    /// The name other users see under the review.
    var authorName: String { showName ? "Abdulla A." : "Anonymous explorer" }
}

enum ReviewOptions {
    /// Quick tags the user can tap instead of typing.
    static let tags = [
        "Friendly host", "Good value", "Well organised", "Beginner-friendly",
        "Great location", "Would do again", "Too crowded", "Started late"
    ]

    /// The longest review a user can write.
    static let maxCharacters = 500

    /// The word shown under the stars, so the rating is clear.
    static func label(for stars: Int) -> String {
        switch stars {
        case 1: "Poor"
        case 2: "Fair"
        case 3: "Good"
        case 4: "Very good"
        case 5: "Excellent"
        default: "Tap a star to rate"
        }
    }
}

/// Keeps the user's reviews while the app is open. Sprint 2 keeps them in
/// memory, starting with two sample reviews so the list is never empty.
@Observable
final class ReviewStore {
    var reviews: [Review] = ReviewStore.samples

    /// Adds a new review to the top of the list.
    func add(_ review: Review) {
        reviews.insert(review, at: 0)
    }

    /// Removes reviews when the user swipes to delete.
    func delete(at offsets: IndexSet) {
        // Remove from the highest position down, so earlier positions don't shift.
        for index in offsets.sorted(by: >) {
            reviews.remove(at: index)
        }
    }

    static let samples: [Review] = [
        Review(
            id: UUID(), activityTitle: "Sunset Kayaking", stars: 5,
            tags: ["Friendly host", "Would do again"],
            text: "The mangroves at sunset were beautiful and the guide was very patient with beginners.",
            showName: true,
            date: Calendar.current.date(byAdding: .day, value: -6, to: .now)!
        ),
        Review(
            id: UUID(), activityTitle: "Indoor Bouldering", stars: 4,
            tags: ["Good value", "Too crowded"],
            text: "",
            showName: false,
            date: Calendar.current.date(byAdding: .day, value: -15, to: .now)!
        )
    ]
}
