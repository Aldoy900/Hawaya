//
//  ListingReviewsView.swift
//  Hawaya · Owner: Isa Althawadi (202300386) · Final app · Feature F9 (Provider listings)
//
//  The reviews people wrote about one of the provider's live listings. The
//  provider can reply to each one, and everyone sees the reply under the review.
//

import SwiftUI

struct ListingReviewsView: View {
    let listing: Listing

    @State private var store = SharedReviewStore.shared
    /// The review being answered. Setting it opens the reply box.
    @State private var replyingTo: PublicReview?
    @State private var replyText = ""
    @State private var errorMessage: String?

    private var reviews: [PublicReview] {
        store.reviews(of: listing.title, by: listing.provider)
    }

    var body: some View {
        List {
            if let errorMessage {
                Label(errorMessage, systemImage: "exclamationmark.triangle.fill")
                    .foregroundStyle(Color.hawayaError)
            }
            ForEach(reviews) { row($0) }
        }
        .overlay {
            if reviews.isEmpty {
                ContentUnavailableView("No reviews yet", systemImage: "star.bubble",
                                       description: Text("Reviews of \(listing.title) appear here."))
            }
        }
        .scrollContentBackground(.hidden)
        .background(Color.hawayaBackground)
        .navigationTitle("Reviews")
        .navigationBarTitleDisplayMode(.inline)
        .task { await store.refresh() }
        .refreshable { await store.refresh() }
        .alert("Your reply", isPresented: Binding(
            get: { replyingTo != nil },
            set: { if !$0 { replyingTo = nil } }
        ), presenting: replyingTo) { review in
            TextField("Thank them, or explain what you'll fix", text: $replyText)
            Button("Post reply") { send(to: review) }
            Button("Cancel", role: .cancel) { }
        } message: { review in
            Text("Everyone will see it under \(review.author)'s review. Leave it empty to remove your reply.")
        }
    }

    private func row(_ review: PublicReview) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(review.author).font(.headline)
                Spacer()
                Text(review.date.formatted(date: .abbreviated, time: .omitted))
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
            if !review.text.isEmpty {
                Text(review.text).font(.subheadline)
            }
            if let reply = review.reply { ProviderReplyView(text: reply) }
            Button(review.reply == nil ? "Reply" : "Edit reply", systemImage: "arrowshape.turn.up.left") {
                replyText = review.reply ?? ""
                replyingTo = review
            }
            .font(.subheadline.weight(.semibold))
            .buttonStyle(.borderless)
            .tint(Color.hawayaTeal)
        }
        .foregroundStyle(Color.hawayaInk)
        .padding(.vertical, 6)
    }

    private func send(to review: PublicReview) {
        let text = replyText
        Task {
            do {
                try await store.reply(to: review, text: text)
                errorMessage = nil
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }
}

#Preview {
    NavigationStack { ListingReviewsView(listing: Listing.samples[0]) }
}
