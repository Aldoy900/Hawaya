//
//  ActivityReviewsView.swift
//  Hawaya · Owner: Ali Jeraish (202300643) · Final app · Feature F4 (Activity details)
//
//  The full list of reviews for one activity, opened with "See all" on the
//  details screen. The list can be sorted, and filtered by number of stars.
//

import SwiftUI

/// One review of an activity, whoever wrote it.
struct ActivityReview: Identifiable {
    let id: String
    let name: String
    let stars: Int
    let text: String
    /// When it was written. Some sample reviews have no date.
    var date: Date? = nil
    /// The provider's answer, if there is one.
    var reply: String? = nil

    /// Every review of an activity, newest first: the signed-in user's own
    /// (F8), the other explorers' (F8), then this screen's sample reviews.
    static func all(for activity: Activity, in store: ReviewStore) -> [ActivityReview] {
        let shared = SharedReviewStore.shared
        // A review the admin hid (F10) isn't shown any more.
        let mine = store.reviews.filter { $0.activityTitle == activity.title && !shared.isHidden($0) }.map {
            ActivityReview(id: $0.id.uuidString, name: $0.authorName, stars: $0.stars, text: $0.text, date: $0.date,
                           reply: shared.sharedCopy(of: $0)?.reply)
        }
        let others = shared.others.filter { $0.activityTitle == activity.title }.map {
            ActivityReview(id: $0.id, name: $0.author, stars: $0.stars, text: $0.text, date: $0.date, reply: $0.reply)
        }
        let builtIn = ActivityStore.shared.isOnline ? [] : samples[activity.title, default: []]
        return (mine + others + builtIn)
            .sorted { isNewer($0, $1) }
    }

    /// Newest first. Reviews with no date go last.
    static func isNewer(_ first: ActivityReview, _ second: ActivityReview) -> Bool {
        (first.date ?? .distantPast) > (second.date ?? .distantPast)
    }

    // MARK: Sample reviews

    private static func sample(_ id: String, _ name: String, _ stars: Int, daysAgo: Int, _ text: String) -> ActivityReview {
        ActivityReview(id: id, name: name, stars: stars, text: text,
                       date: Calendar.current.date(byAdding: .day, value: -daysAgo, to: .now))
    }

    /// Extra sample reviews, so there is something to sort and filter. An admin's
    /// app uploads them (StarterData), so these copies are only for no internet.
    static let samples: [String: [ActivityReview]] = [
        "Intro to Pottery": [
            sample("pottery1", "Noor A.", 5, daysAgo: 4, "My bowl came out better than I expected. Aprons and clay were ready when we arrived."),
            sample("pottery2", "Khalid M.", 4, daysAgo: 12, "Good class for beginners. I would have liked a bit more time on the wheel."),
            sample("pottery3", "Reem S.", 3, daysAgo: 25, "Nice studio, but parking in Adliya took me 20 minutes.")
        ],
        "Sunset Kayaking": [
            sample("kayak1", "Fatima K.", 5, daysAgo: 3, "We saw flamingos near the mangroves. The safety lesson was clear."),
            sample("kayak2", "Yusuf R.", 4, daysAgo: 16, "Beautiful sunset. Bring a dry bag for your phone.")
        ],
        "Indoor Bouldering": [
            sample("boulder1", "Maryam J.", 5, daysAgo: 6, "First time climbing and the coach was very patient."),
            sample("boulder2", "Ahmed T.", 3, daysAgo: 19, "Fun walls, but the rental shoes were a little worn.")
        ],
        "Bahraini Cooking Class": [
            sample("cooking1", "Laila H.", 5, daysAgo: 8, "The machboos was amazing, and we got the recipe to take home."),
            sample("cooking2", "Hasan B.", 4, daysAgo: 21, "Great food and a friendly chef. It ran a little late.")
        ],
        "Desert Stargazing": [
            sample("stars1", "Dana F.", 5, daysAgo: 10, "We could see Saturn's rings. Take a warm jacket.")
        ]
    ]
}

/// One review, used on the details screen and in the full list.
struct ActivityReviewRow: View {
    let review: ActivityReview

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(review.name).font(.subheadline.weight(.semibold))
                Spacer()
                HStack(spacing: 2) {
                    ForEach(1...5, id: \.self) { number in
                        Image(systemName: number <= review.stars ? "star.fill" : "star")
                            .font(.caption)
                            .foregroundStyle(.orange)
                    }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(review.stars) out of 5 stars")
            }
            if !review.text.isEmpty {
                Text(review.text)
                    .font(.subheadline)
                    .foregroundStyle(Color.hawayaMuted)
            }
            if let date = review.date {
                Text(date.formatted(date: .abbreviated, time: .omitted))
                    .font(.caption)
                    .foregroundStyle(Color.hawayaMuted)
            }
            if let reply = review.reply { ProviderReplyView(text: reply) }
        }
        .foregroundStyle(Color.hawayaInk)
        .hawayaCard(padding: 14)
    }
}

struct ActivityReviewsView: View {
    let activity: Activity

    private enum SortOrder: String, CaseIterable, Identifiable {
        case newest = "Newest"
        case highest = "Highest rated"
        case lowest = "Lowest rated"
        var id: Self { self }
    }

    @Environment(ReviewStore.self) private var reviewStore
    @State private var sortOrder: SortOrder = .newest
    /// Show only reviews with this many stars. 0 shows all of them.
    @State private var starFilter = 0

    private var allReviews: [ActivityReview] {
        ActivityReview.all(for: activity, in: reviewStore)
    }

    /// The reviews after filtering and sorting. Equal stars: newest first.
    private var shownReviews: [ActivityReview] {
        let filtered = allReviews.filter { starFilter == 0 || $0.stars == starFilter }
        switch sortOrder {
        case .newest:
            return filtered
        case .highest:
            return filtered.sorted { $0.stars == $1.stars ? ActivityReview.isNewer($0, $1) : $0.stars > $1.stars }
        case .lowest:
            return filtered.sorted { $0.stars == $1.stars ? ActivityReview.isNewer($0, $1) : $0.stars < $1.stars }
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                summary
                Picker("Stars", selection: $starFilter) {
                    Text("All").tag(0)
                    ForEach([5, 4, 3, 2, 1], id: \.self) { Text("\($0) ★").tag($0) }
                }
                .pickerStyle(.segmented)

                if shownReviews.isEmpty {
                    ContentUnavailableView("No reviews here", systemImage: "star.slash",
                                           description: Text(starFilter == 0
                                                             ? "Nobody has written a review yet."
                                                             : "Try a different number of stars."))
                }
                ForEach(shownReviews) { ActivityReviewRow(review: $0) }
            }
            .padding(16)
            .readableWidth()
        }
        .background(Color.hawayaBackground)
        .foregroundStyle(Color.hawayaInk)
        .navigationTitle("Reviews")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Picker("Sort by", selection: $sortOrder) {
                        ForEach(SortOrder.allCases) { Text($0.rawValue).tag($0) }
                    }
                } label: {
                    Label("Sort", systemImage: "arrow.up.arrow.down")
                }
            }
        }
    }

    /// The rating counts everyone who gave stars. Only some of them wrote a review.
    private var summary: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(activity.title).font(.headline)
            if activity.reviewCount > 0 {
                Text("★ \(activity.rating.formatted(.number.precision(.fractionLength(1)))) from \(activity.reviewCount) ratings")
                    .font(.subheadline)
            }
            Text("\(allReviews.count) written · \(sortOrder.rawValue)")
                .font(.subheadline)
                .foregroundStyle(Color.hawayaMuted)
        }
    }
}

#Preview {
    NavigationStack { ActivityReviewsView(activity: SampleData.activities[0]) }
        .environment(ReviewStore())
}
