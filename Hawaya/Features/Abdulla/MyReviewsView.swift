//
//  MyReviewsView.swift
//  Hawaya · Owner: Abdulla Albuti (202401334) · F8 Reviews
//
//  Sprint 2: the list of reviews the user has posted, newest first.
//  The + button lets the user pick an activity and write a new review.
//  Sprint 2 (week 2 additions): a rating summary at the top (average
//  stars and how many reviews gave each star), and tapping a review
//  opens it for editing.
//  Sprint 4: only activities the user checked in to can be reviewed, deleting
//  asks first, and the people button opens other explorers' reviews.
//

import SwiftUI

struct MyReviewsView: View {
    @Environment(ReviewStore.self) private var store
    @Environment(BookingStore.self) private var bookingStore

    /// The activity picked from the + menu. Setting it opens the write screen.
    @State private var activityToReview: Activity?
    /// The review tapped in the list. Setting it opens the edit screen.
    @State private var reviewToEdit: Review?
    /// The reviews swiped to delete, while asking to confirm.
    @State private var offsetsToDelete: IndexSet?

    /// Activities the user attended (checked in) and hasn't reviewed yet.
    private var canReview: [Activity] {
        ActivityCatalog.shared.all.filter { activity in
            bookingStore.completed.contains { $0.activityTitle == activity.title }
                && !store.reviews.contains { $0.activityTitle == activity.title }
        }
    }

    var body: some View {
        Group {
            if store.reviews.isEmpty {
                ContentUnavailableView(
                    "No reviews yet",
                    systemImage: "star.bubble",
                    description: Text("Reviews you post after an activity will show up here.")
                )
            } else {
                List {
                    Section {
                        RatingSummary()
                            .listRowBackground(Color.hawayaSurface)
                    }
                    Section("Tap a review to edit it") {
                        ForEach(store.reviews) { review in
                            Button {
                                reviewToEdit = review
                            } label: {
                                ReviewRow(review: review)
                            }
                            .buttonStyle(.plain)
                            .listRowBackground(Color.hawayaSurface)
                        }
                        .onDelete { offsets in
                            offsetsToDelete = offsets
                        }
                    }
                }
                .scrollContentBackground(.hidden)
            }
        }
        .background(Color.hawayaBackground)
        .navigationTitle("My reviews")
        .task {
            await store.loadFromFirebase()
            await SharedReviewStore.shared.refresh()   // replies, and reviews an admin hid
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                NavigationLink { CommunityReviewsView() } label: {
                    Label("Other explorers' reviews", systemImage: "person.2")
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    if canReview.isEmpty {
                        Text("Check in to a booking first, then you can review it.")
                    }
                    ForEach(canReview) { activity in
                        Button(activity.title) {
                            activityToReview = activity
                        }
                    }
                } label: {
                    Image(systemName: "plus")
                }
                .accessibilityLabel("Write a review")
            }
        }
        .confirmationDialog("Delete this review?", isPresented: Binding(
            get: { offsetsToDelete != nil },
            set: { if !$0 { offsetsToDelete = nil } }
        ), titleVisibility: .visible, presenting: offsetsToDelete) { offsets in
            Button("Delete review", role: .destructive) { store.delete(at: offsets) }
            Button("Keep it", role: .cancel) { }
        } message: { _ in
            Text("Other explorers won't see it any more. This can't be undone.")
        }
        .navigationDestination(item: $activityToReview) { activity in
            WriteReviewView(activity: activity)
                .environment(store)
        }
        .navigationDestination(item: $reviewToEdit) { review in
            // Find the activity the review is about, so the edit screen can show it.
            if let activity = ActivityCatalog.shared.all.first(where: { $0.title == review.activityTitle }) {
                WriteReviewView(activity: activity, editing: review)
                    .environment(store)
            } else {
                ContentUnavailableView("Activity not found", systemImage: "questionmark.circle")
            }
        }
    }
}

/// The card at the top: the average rating, and a bar for each star level.
struct RatingSummary: View {
    @Environment(ReviewStore.self) private var store

    var body: some View {
        HStack(alignment: .center, spacing: 20) {
            VStack(spacing: 4) {
                Text(store.averageStars, format: .number.precision(.fractionLength(1)))
                    .font(.system(size: 44, weight: .bold))
                    .foregroundStyle(Color.hawayaInk)
                HStack(spacing: 2) {
                    ForEach(1...5, id: \.self) { number in
                        Image(systemName: starSymbol(for: number))
                            .foregroundStyle(Color.hawayaCoral)
                    }
                }
                .font(.caption)
                Text("\(store.reviews.count) review\(store.reviews.count == 1 ? "" : "s")")
                    .font(.caption)
                    .foregroundStyle(Color.hawayaMuted)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Average \(store.averageStars.formatted(.number.precision(.fractionLength(1)))) stars from \(store.reviews.count) reviews")

            // One bar per star level, longest = most reviews.
            VStack(spacing: 4) {
                ForEach([5, 4, 3, 2, 1], id: \.self) { stars in
                    let count = store.count(ofStars: stars)
                    HStack(spacing: 6) {
                        Text("\(stars)")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(Color.hawayaMuted)
                            .frame(width: 10)
                        ProgressView(value: Double(count), total: Double(max(store.reviews.count, 1)))
                            .tint(Color.hawayaCoral)
                        Text("\(count)")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(Color.hawayaMuted)
                            .frame(width: 16, alignment: .trailing)
                    }
                }
            }
        }
        .padding(.vertical, 8)
    }

    /// Full, half or empty star for the average, e.g. 4.5 = four full and one half.
    private func starSymbol(for number: Int) -> String {
        let average = store.averageStars
        if Double(number) <= average { return "star.fill" }
        if Double(number) - 0.5 <= average { return "star.leadinghalf.filled" }
        return "star"
    }
}

/// One review in the list: stars, activity, date, tags, text and author.
struct ReviewRow: View {
    let review: Review

    var body: some View {
        let shared = SharedReviewStore.shared.sharedCopy(of: review)
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(review.activityTitle)
                    .font(.headline)
                    .foregroundStyle(Color.hawayaInk)
                Spacer()
                Text(review.date, format: .dateTime.day().month(.abbreviated))
                    .font(.caption)
                    .foregroundStyle(Color.hawayaMuted)
            }
            HStack(spacing: 2) {
                ForEach(1...5, id: \.self) { number in
                    Image(systemName: number <= review.stars ? "star.fill" : "star")
                        .foregroundStyle(number <= review.stars ? Color.hawayaCoral : Color.hawayaBorder)
                }
            }
            .font(.subheadline)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(review.stars) out of 5 stars")

            if !review.tags.isEmpty {
                FlowLayout(spacing: 6) {
                    ForEach(review.tags, id: \.self) { TagPill(text: $0) }
                }
            }
            if !review.text.isEmpty {
                Text(review.text)
                    .font(.subheadline)
                    .foregroundStyle(Color.hawayaInk)
            }
            Text("by \(review.authorName)" + (review.editedDate != nil ? " · edited" : ""))
                .font(.caption)
                .foregroundStyle(Color.hawayaMuted)
            if let shared, shared.status == .hidden {
                Label("Hidden by an admin: \(shared.hiddenReason ?? "it broke our rules"). Other people can't see it.",
                      systemImage: "eye.slash.fill")
                    .font(.caption)
                    .foregroundStyle(Color.hawayaError)
            }
            if let reply = shared?.reply { ProviderReplyView(text: reply) }
        }
        .padding(.vertical, 6)
        .contentShape(Rectangle())   // the whole row is tappable, not just the text
    }
}

#Preview {
    NavigationStack {
        MyReviewsView()
    }
    .environment(ReviewStore())
    .environment(BookingStore())
}
