//
//  SharedReviews.swift
//  Hawaya · Owner: Abdulla Albuti (202401334) · Final app · F8 Reviews
//
//  Reviews everyone can see. Each review a user writes is also saved in the
//  "reviews" collection in Firebase, under the name they chose to show.
//  Anyone can report one, and the admin (F10) can hide it for everybody.
//

import Foundation
import Observation

/// The copy of a review that other people see.
struct PublicReview: Identifiable, Codable {
    static let collection = "reviews"

    enum Status: String, Codable { case shown, hidden }

    let id: UUID
    let uid: String
    let author: String
    let activityTitle: String
    let stars: Int
    let tags: [String]
    let text: String
    let date: Date
    /// Only an admin can change this.
    var status: Status = .shown

    init(_ review: Review, uid: String, status: Status) {
        id = review.id
        self.uid = uid
        author = review.authorName
        activityTitle = review.activityTitle
        stars = review.stars
        tags = review.tags
        text = review.text
        date = review.date
        self.status = status
    }

    /// True if other people already see the newest version.
    func showsSame(as other: PublicReview) -> Bool {
        author == other.author && stars == other.stars && tags == other.tags && text == other.text
    }
}

/// Someone's report about a review, for the admin's Reports queue.
struct ReviewReport: Identifiable, Codable {
    static let collection = "reports"

    enum Status: String, Codable { case pending, hidden, kept }

    let id: UUID
    let reviewID: UUID
    let reporterUID: String
    let reporterName: String
    let reason: String
    let activityTitle: String
    let author: String
    let text: String
    let date: Date
    var status: Status = .pending
}

/// Every review in the app, loaded from Firebase when the app opens and on
/// pull to refresh. With no internet, the list from before stays.
@Observable
final class SharedReviewStore {
    static let shared = SharedReviewStore()
    private init() {}

    private var reviews: [PublicReview] = []
    /// The user's own reviews that an admin hid.
    private var myHiddenIDs: Set<UUID> = []

    /// Reviews by other people, newest first, then the built-in samples.
    var others: [CommunityReview] {
        let online = reviews
            .filter { $0.uid != UserSession.shared.uid }
            .sorted { $0.date > $1.date }
            .map { CommunityReview(id: $0.id.uuidString, author: $0.author, activityTitle: $0.activityTitle,
                                   stars: $0.stars, text: $0.text, date: $0.date, sharedID: $0.id) }
        // A sample can only be hidden on this phone, so it is found by its text.
        let samples = CommunityReview.samples.filter { !AdminQueueStore.shared.isHidden(reviewText: $0.text) }
        return online + samples
    }

    func isHidden(_ review: Review) -> Bool {
        myHiddenIDs.contains(review.id)
    }

    func refresh() async {
        let uid = UserSession.shared.uid
        guard let shown = try? await AuthService.loadShared(PublicReview.self, in: PublicReview.collection,
                                                            where: "status", is: PublicReview.Status.shown.rawValue),
              let mine = try? await AuthService.loadShared(PublicReview.self, in: PublicReview.collection,
                                                           where: "uid", is: uid),
              uid == UserSession.shared.uid else { return }
        reviews = shown
        myHiddenIDs = Set(mine.filter { $0.status == .hidden }.map(\.id))
    }

    /// Makes the shared copies match the user's own list: new and edited
    /// reviews are saved, deleted ones are removed.
    func publish(_ latest: [Review], uid: String) async throws {
        let online = try await AuthService.loadShared(PublicReview.self, in: PublicReview.collection, where: "uid", is: uid)
        for old in online where !latest.contains(where: { $0.id == old.id }) {
            try await AuthService.deleteShared(in: PublicReview.collection, id: old.id)
        }
        for review in latest {
            let old = online.first { $0.id == review.id }
            // A hidden review stays hidden after it is edited.
            let new = PublicReview(review, uid: uid, status: old?.status ?? .shown)
            if let old, old.showsSame(as: new) { continue }
            try await AuthService.saveShared(new, in: PublicReview.collection, id: new.id)
        }
    }

    /// Sends a report about someone's review to the admin.
    func report(_ review: CommunityReview, sharedID: UUID, reason: String) async throws {
        let session = UserSession.shared
        let report = ReviewReport(id: UUID(), reviewID: sharedID, reporterUID: session.uid,
                                  reporterName: session.name.isEmpty ? "an explorer" : session.name,
                                  reason: reason, activityTitle: review.activityTitle,
                                  author: review.author, text: review.text, date: .now)
        try await AuthService.saveShared(report, in: ReviewReport.collection, id: report.id)
    }
}
