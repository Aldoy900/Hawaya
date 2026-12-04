//
//  ReviewModels.swift
//  Hawaya · Owner: Abdulla Albuti (202401334) · F8 Reviews
//
//  The data types used by the review screens. They live in Abdulla's own
//  folder because only F8 uses them.
//

import Foundation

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
