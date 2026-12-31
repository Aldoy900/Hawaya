//
//  SharedReviews.swift
//  Hawaya · Owner: Abdulla Albuti (202401334) · Final app · F8 Reviews
//
//  Reviews everyone can see. Each review a user writes is also saved in the
//  "reviews" collection in Firebase, under the name they chose to show.
//  Anyone can report one, and the admin (F10) can hide it for everybody. The
//  writer is told why, and the provider can reply to a review of their activity.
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
    /// The business that runs the activity. Only they can reply.
    var provider: String?
    var reply: String?
    /// Only an admin can change these two.
    var status: Status = .shown
    var hiddenReason: String?

    /// A sample review, uploaded once with the starter data.
    init(id: UUID, author: String, activity: Activity, stars: Int, text: String, date: Date) {
        self.id = id
        uid = StarterData.uid
        self.author = author
        activityTitle = activity.title
        provider = activity.provider
        self.stars = stars
        tags = []
        self.text = text
        self.date = date
    }

    /// The shared copy of a review. `old` is the copy already in Firebase, if
    /// there is one: editing a review keeps the reply and the admin's decision.
    init(_ review: Review, uid: String, replacing old: PublicReview?) {
        id = review.id
        self.uid = uid
        author = review.authorName
        activityTitle = review.activityTitle
        stars = review.stars
        tags = review.tags
        text = review.text
        date = review.date
        let activity = ActivityCatalog.shared.all.first { $0.title == review.activityTitle }
        provider = activity?.provider ?? old?.provider
        reply = old?.reply
        status = old?.status ?? .shown
        hiddenReason = old?.hiddenReason
    }

    /// True if other people already see the newest version.
    func showsSame(as other: PublicReview) -> Bool {
        author == other.author && stars == other.stars && tags == other.tags && text == other.text
            && provider == other.provider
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
    /// The shared copies of the user's own reviews, hidden ones too.
    private var mine: [PublicReview] = []

    /// Reviews by other people, newest first, then the built-in samples.
    var others: [CommunityReview] {
        let online = reviews
            .filter { $0.uid != UserSession.shared.uid }
            .sorted { $0.date > $1.date }
            .map { CommunityReview(id: $0.id.uuidString, author: $0.author, activityTitle: $0.activityTitle,
                                   stars: $0.stars, text: $0.text, date: $0.date, sharedID: $0.id, reply: $0.reply) }
        // The samples are in Firebase too. The copies in the app are only for no internet.
        if ActivityStore.shared.isOnline { return online }
        let samples = CommunityReview.samples.filter { !AdminQueueStore.shared.isHidden(reviewText: $0.text) }
        return online + samples
    }

    func isHidden(_ review: Review) -> Bool {
        mine.contains { $0.id == review.id && $0.status == .hidden }
    }

    /// Other people's side of one of the user's reviews: the reply and why it was hidden.
    func sharedCopy(of review: Review) -> PublicReview? {
        mine.first { $0.id == review.id }
    }

    /// A message for each of the user's reviews that was hidden since the last
    /// time this ran. The ids are remembered, so nobody is told twice.
    func newlyHiddenMessages() -> [String] {
        let key = "hawaya.abdulla.toldHidden." + UserSession.shared.uid
        var told = UserDefaults.standard.stringArray(forKey: key) ?? []
        var messages: [String] = []
        for review in mine where review.status == .hidden && !told.contains(review.id.uuidString) {
            messages.append("Your review of \(review.activityTitle) was hidden by an admin. Reason: \(review.hiddenReason ?? "it broke our rules").")
            told.append(review.id.uuidString)
        }
        UserDefaults.standard.set(told, forKey: key)
        return messages
    }

    // MARK: Provider replies (F9)

    /// The reviews of one activity of a provider, newest first.
    func reviews(of title: String, by provider: String) -> [PublicReview] {
        reviews.filter { $0.activityTitle == title && $0.provider == provider }.sorted { $0.date > $1.date }
    }

    /// Saves the provider's reply. An empty text removes it.
    func reply(to review: PublicReview, text: String) async throws {
        let text = String(text.trimmingCharacters(in: .whitespacesAndNewlines).prefix(500))
        try await AuthService.changeShared(PublicReview.self, in: PublicReview.collection, id: review.id,
                                           fields: ["reply"]) { review in
            review.reply = text.isEmpty ? nil : text
            return true
        }
        await refresh()
    }

    func refresh() async {
        let uid = UserSession.shared.uid
        guard let shown = try? await AuthService.loadShared(PublicReview.self, in: PublicReview.collection,
                                                            where: "status", is: PublicReview.Status.shown.rawValue),
              let own = try? await AuthService.loadShared(PublicReview.self, in: PublicReview.collection,
                                                           where: "uid", is: uid),
              uid == UserSession.shared.uid else { return }
        reviews = shown
        mine = own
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
            let new = PublicReview(review, uid: uid, replacing: old)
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
