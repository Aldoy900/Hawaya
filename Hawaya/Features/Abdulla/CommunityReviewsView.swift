//
//  CommunityReviewsView.swift
//  Hawaya · Owner: Abdulla Albuti (202401334) · Sprint 4 · F8 Reviews
//
//  Reviews written by other explorers. Any of them can be reported with a
//  reason, which sends it to the admin's Reports queue (F10).
//  Final app: real reviews from everyone (SharedReviews.swift), and a few samples.
//

import SwiftUI

/// A review by another explorer.
struct CommunityReview: Identifiable {
    let id: String
    let author: String
    let activityTitle: String
    let stars: Int
    let text: String
    /// When it was written. The samples have no date.
    var date: Date? = nil
    /// Its id in Firebase, or nil for a sample.
    var sharedID: UUID? = nil
    /// The provider's answer, if there is one.
    var reply: String? = nil

    static let samples = [
        CommunityReview(id: "sara", author: "Sara H.", activityTitle: "Intro to Pottery", stars: 5,
                        text: "Patient teacher and a lovely studio. I'm going back for level 2."),
        CommunityReview(id: "promo", author: "Best Deals", activityTitle: "Sunset Kayaking", stars: 1,
                        text: "Message me for cheaper trips and discount codes!"),
        CommunityReview(id: "omar", author: "Omar K.", activityTitle: "Indoor Bouldering", stars: 4,
                        text: "Great coach for beginners. It gets busy after 6 PM.")
    ]
}

/// The provider's reply, shown under a review.
struct ProviderReplyView: View {
    let text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Label("Reply from the provider", systemImage: "arrowshape.turn.up.left.fill")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Color.hawayaTeal)
            Text(text)
                .font(.subheadline)
                .foregroundStyle(Color.hawayaInk)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.hawayaTealTint, in: RoundedRectangle(cornerRadius: 12))
    }
}

struct CommunityReviewsView: View {
    static let reasons = ["Spam or advertising", "Offensive language", "Not about this activity"]

    /// The review being reported, while asking for a reason.
    @State private var reviewToReport: CommunityReview?
    /// Ids of the reviews reported since the app opened.
    @State private var reported: Set<String> = []
    @State private var showThanks = false
    @State private var errorMessage: String?
    @State private var sharedStore = SharedReviewStore.shared

    var body: some View {
        List(sharedStore.others) { review in
            VStack(alignment: .leading, spacing: 8) {
                Text(review.activityTitle)
                    .font(.headline)
                    .foregroundStyle(Color.hawayaInk)
                HStack(spacing: 2) {
                    ForEach(1...5, id: \.self) { number in
                        Image(systemName: number <= review.stars ? "star.fill" : "star")
                            .foregroundStyle(number <= review.stars ? Color.hawayaCoral : Color.hawayaBorder)
                    }
                }
                .font(.subheadline)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(review.stars) out of 5 stars")
                if !review.text.isEmpty {
                    Text(review.text)
                        .font(.subheadline)
                        .foregroundStyle(Color.hawayaInk)
                }
                if let reply = review.reply { ProviderReplyView(text: reply) }
                HStack {
                    Text("by \(review.author)")
                        .font(.caption)
                        .foregroundStyle(Color.hawayaMuted)
                    Spacer()
                    if reported.contains(review.id) {
                        Label("Reported", systemImage: "flag.fill")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Color.hawayaMuted)
                    } else {
                        Button("Report", systemImage: "flag") { reviewToReport = review }
                            .font(.caption.weight(.semibold))
                            .buttonStyle(.borderless)
                            .foregroundStyle(Color.hawayaError)
                    }
                }
            }
            .padding(.vertical, 6)
            .listRowBackground(Color.hawayaSurface)
        }
        .scrollContentBackground(.hidden)
        .background(Color.hawayaBackground)
        .navigationTitle("Explorer reviews")
        .task { await sharedStore.refresh() }
        .refreshable { await sharedStore.refresh() }
        .confirmationDialog("Why are you reporting this review?", isPresented: Binding(
            get: { reviewToReport != nil },
            set: { if !$0 { reviewToReport = nil } }
        ), titleVisibility: .visible, presenting: reviewToReport) { review in
            ForEach(Self.reasons, id: \.self) { reason in
                Button(reason) { report(review, reason: reason) }
            }
            Button("Cancel", role: .cancel) { }
        }
        .alert("Thanks for telling us", isPresented: $showThanks) {
            Button("OK") { }
        } message: {
            Text("An admin will check this review.")
        }
        .alert("Report not sent", isPresented: Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )) {
            Button("OK") { }
        } message: {
            Text(errorMessage ?? "")
        }
    }

    /// Sends the report to the admin. A sample isn't in Firebase, so its
    /// report goes to the queue on this phone.
    private func report(_ review: CommunityReview, reason: String) {
        if let sharedID = review.sharedID {
            Task {
                do {
                    try await sharedStore.report(review, sharedID: sharedID, reason: reason)
                    reported.insert(review.id)
                    showThanks = true
                } catch {
                    errorMessage = error.localizedDescription
                }
            }
            return
        }
        let name = UserSession.shared.name
        AdminQueueStore.shared.items.append(QueueItem(
            kind: .reports,
            title: review.activityTitle,
            submittedBy: "Reported by \(name.isEmpty ? "an explorer" : name)",
            summary: "Reason given: \(reason)",
            details: "“\(review.text)” – \(review.author)",
            submittedAt: .now
        ))
        reported.insert(review.id)
        showThanks = true
    }
}

#Preview {
    NavigationStack { CommunityReviewsView() }
}
