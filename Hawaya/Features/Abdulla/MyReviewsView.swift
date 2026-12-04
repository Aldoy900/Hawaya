//
//  MyReviewsView.swift
//  Hawaya · Owner: Abdulla Albuti (202401334) · F8 Reviews
//
//  Sprint 2: the list of reviews the user has posted, newest first.
//  The + button lets the user pick an activity and write a new review.
//

import SwiftUI

struct MyReviewsView: View {
    @Environment(ReviewStore.self) private var store

    /// The activity picked from the + menu. Setting it opens the write screen.
    @State private var activityToReview: Activity?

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
                    ForEach(store.reviews) { review in
                        ReviewRow(review: review)
                            .listRowBackground(Color.white)
                    }
                    .onDelete { offsets in
                        store.delete(at: offsets)
                    }
                }
                .scrollContentBackground(.hidden)
            }
        }
        .background(Color.hawayaBackground)
        .navigationTitle("My reviews")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    ForEach(SampleData.activities) { activity in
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
        .navigationDestination(item: $activityToReview) { activity in
            WriteReviewView(activity: activity)
                .environment(store)
        }
    }
}

/// One review in the list: stars, activity, date, tags, text and author.
struct ReviewRow: View {
    let review: Review

    var body: some View {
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
            Text("by \(review.authorName)")
                .font(.caption)
                .foregroundStyle(Color.hawayaMuted)
        }
        .padding(.vertical, 6)
    }
}

#Preview {
    NavigationStack {
        MyReviewsView()
    }
    .environment(ReviewStore())
}
