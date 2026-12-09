//
//  ReviewModels.swift
//  Hawaya · Owner: Abdulla Albuti (202401334) · F8 Reviews
//
//  The data types used by the review screens. They live in Abdulla's own
//  folder because only F8 uses them.
//  Sprint 2 (week 2 additions): reviews are saved on the phone so they
//  survive closing the app, reviews can be edited, and the store works out
//  the average rating for the summary on My reviews.
//

import Foundation
import Observation

/// One review that a user writes about an activity they did.
struct Review: Identifiable, Hashable, Codable {
    let id: UUID
    let activityTitle: String
    let stars: Int            // 1 to 5
    let tags: [String]        // e.g. "Friendly host"
    let text: String          // can be empty, the stars are enough
    let showName: Bool        // false = posted as "Anonymous explorer"
    let date: Date
    /// When the review was last edited, or nil if it never was.
    var editedDate: Date? = nil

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

/// Keeps the user's reviews and saves them on the phone (in UserDefaults,
/// as JSON), so they are still there after the app is closed.
@Observable
final class ReviewStore {
    private(set) var reviews: [Review]

    /// Where the reviews are saved on the phone.
    private static let saveKey = "hawaya.abdulla.myReviews"

    /// Loads saved reviews. The first time the app runs there are none saved,
    /// so it starts with two sample reviews instead.
    init() {
        if let data = UserDefaults.standard.data(forKey: Self.saveKey),
           let saved = try? JSONDecoder().decode([Review].self, from: data) {
            reviews = saved
        } else {
            reviews = Self.samples
        }
    }

    // MARK: - Changing the reviews (each change is saved straight away)

    /// Adds a new review to the top of the list.
    func add(_ review: Review) {
        reviews.insert(review, at: 0)
        save()
    }

    /// Replaces a review with its edited version, keeping its place in the list.
    func update(_ review: Review) {
        guard let index = reviews.firstIndex(where: { $0.id == review.id }) else { return }
        reviews[index] = review
        save()
    }

    /// Removes reviews when the user swipes to delete.
    func delete(at offsets: IndexSet) {
        // Remove from the highest position down, so earlier positions don't shift.
        for index in offsets.sorted(by: >) {
            reviews.remove(at: index)
        }
        save()
    }

    /// Writes the whole list to the phone as JSON.
    private func save() {
        if let data = try? JSONEncoder().encode(reviews) {
            UserDefaults.standard.set(data, forKey: Self.saveKey)
        }
    }

    // MARK: - Rating summary

    /// The average number of stars, e.g. 4.5. Zero when there are no reviews.
    var averageStars: Double {
        guard !reviews.isEmpty else { return 0 }
        return Double(reviews.reduce(0) { $0 + $1.stars }) / Double(reviews.count)
    }

    /// How many reviews gave each number of stars, from 5 down to 1.
    func count(ofStars stars: Int) -> Int {
        reviews.filter { $0.stars == stars }.count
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
