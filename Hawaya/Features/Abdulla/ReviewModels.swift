//
//  ReviewModels.swift
//  Hawaya · Owner: Abdulla Albuti (202401334) · F8 Reviews
//
//  The data types used by the review screens. They live in Abdulla's own
//  folder because only F8 uses them.
//  Sprint 2 (week 2 additions): reviews are saved on the phone so they
//  survive closing the app, reviews can be edited, and the store works out
//  the average rating for the summary on My reviews.
//  Final app: each account has its own reviews, shown under the user's real
//  name. A new account starts with none. They are saved on the phone and in
//  Firebase (through Yousif's AuthService). Other people see a shared copy
//  of each review (SharedReviews.swift).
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

    /// The name other users see under the review. The store only holds the
    /// signed-in user's own reviews, so the name comes from their account.
    var authorName: String { showName ? ReviewOptions.myName : "Anonymous explorer" }
}

enum ReviewOptions {
    /// The signed-in user's first name and the first letter of their last
    /// name, e.g. "Sara H.".
    static var myName: String {
        let words = UserSession.shared.name.split(separator: " ")
        guard let first = words.first else { return "Explorer" }
        guard words.count > 1, let initial = words.last?.first else { return String(first) }
        return "\(first) \(initial)."
    }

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
/// as JSON) and in Firebase, so they follow the account to any phone.
@Observable
final class ReviewStore {
    private(set) var reviews: [Review] = []

    /// The account these reviews belong to.
    private let uid = UserSession.shared.uid
    /// True once the reviews in Firebase have been read.
    private var isSynced = false

    /// Where the reviews are saved on the phone: one list per account.
    private var saveKey: String { "hawaya.abdulla.myReviews." + (uid.isEmpty ? "guest" : uid) }

    /// Remembers that the phone has changes Firebase doesn't have yet, for
    /// example a review written with no internet.
    private var needsUpload: Bool {
        get { UserDefaults.standard.bool(forKey: saveKey + ".needsUpload") }
        set { UserDefaults.standard.set(newValue, forKey: saveKey + ".needsUpload") }
    }

    /// Loads the copy on the phone. My reviews then asks for the one in Firebase.
    init() {
        if let data = UserDefaults.standard.data(forKey: saveKey),
           let saved = try? JSONDecoder().decode([Review].self, from: data) {
            reviews = saved
        }
    }

    /// Firebase has the latest reviews, unless it has none or this phone has
    /// changes that were never uploaded. Then the phone's are uploaded instead.
    func loadFromFirebase() async {
        guard !isSynced, let online = try? await AuthService.loadList(Review.self, field: "reviews", uid: uid) else { return }
        isSynced = true
        if needsUpload || online.isEmpty {
            upload()
        } else {
            reviews = online
            saveOnPhone()
            // Reviews from before the shared list existed are shared now.
            try? await SharedReviewStore.shared.publish(online, uid: uid)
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

    /// Saves a change on the phone and in Firebase.
    private func save() {
        saveOnPhone()
        needsUpload = true
        if isSynced { upload() }
    }

    private func upload() {
        let latest = reviews
        Task {
            do {
                try await AuthService.saveList(latest, field: "reviews", uid: uid)
                try await SharedReviewStore.shared.publish(latest, uid: uid)
                needsUpload = false
            } catch {
                // needsUpload stays true, so it is tried again next time.
                print("Reviews not uploaded yet: \(error.localizedDescription)")
            }
        }
    }

    /// Writes the whole list to the phone as JSON.
    private func saveOnPhone() {
        if let data = try? JSONEncoder().encode(reviews) {
            UserDefaults.standard.set(data, forKey: saveKey)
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
}
