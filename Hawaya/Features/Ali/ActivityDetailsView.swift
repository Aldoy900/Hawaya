//
//  ActivityDetailsView.swift
//  Hawaya – Sprint 3/4 (F4 Activity details)
//
//  Details for any activity: info, rating, save heart, reviews, directions and Book now.
//  Opened from the card that appears when a pin is tapped on the map.
//  Final app (Yousif): the heart uses the Saved list (F2), reviews come from
//  Abdulla's F8, and Book now is on this screen, so it works from the map too.
//  The provider's name opens their page, and See all opens the full reviews list.
//  A photo of the activity is at the top.
//  Requires iOS 17+.
//

import SwiftUI
import MapKit
import CoreLocation

struct ActivityDetailsView: View {
    let activity: Activity
    let distance: CLLocationDistance

    @Environment(ReviewStore.self) private var reviewStore
    @Environment(BookingStore.self) private var bookingStore
    @State private var session = UserSession.shared

    private var isSaved: Bool { session.isSaved(activity) }

    /// A provider's listing has no exact place, so it has no distance or directions.
    private var hasExactPlace: Bool { !ActivityCatalog.shared.isListing(activity) }

    /// The soonest session that still has places, counting everyone's bookings.
    private var nextSlot: TimeSlot? {
        activity.slots
            .filter { $0.start > .now && bookingStore.placesLeft(in: $0) > 0 }
            .min { $0.start < $1.start }
    }

    private var reviews: [ActivityReview] { ActivityReview.all(for: activity, in: reviewStore) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                ActivityPhoto(activity: activity, iconSize: 60)
                    .frame(height: 210)
                    .clipShape(RoundedRectangle(cornerRadius: 20))
                header
                facts
                aboutSection
                nextSlotSection
                reviewsSection
            }
            .padding(16)
            .readableWidth()
        }
        .background(Color.hawayaBackground)
        .task { await bookingStore.refreshPlaces(for: activity) }
        .navigationTitle(activity.mapTitle)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                ShareLink(item: shareText) {
                    Image(systemName: "square.and.arrow.up")
                        .foregroundStyle(Color.hawayaTeal)
                }
                .accessibilityLabel("Share")

                Button {
                    withAnimation(.spring(duration: 0.25)) { session.toggleSaved(activity) }
                } label: {
                    Image(systemName: isSaved ? "heart.fill" : "heart")
                        .foregroundStyle(isSaved ? Color.red : Color.hawayaTeal)
                }
                .accessibilityLabel(isSaved ? "Remove from saved" : "Save")
            }
        }
        .safeAreaInset(edge: .bottom) {
            HStack(spacing: 12) {
                if hasExactPlace {
                    Button("Directions", action: openDirections)
                        .buttonStyle(.hawayaSecondary)
                }
                NavigationLink("Book now") {
                    BookingView(activity: activity)
                }
                .buttonStyle(.hawayaPrimary)
                .disabled(nextSlot == nil)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(.ultraThinMaterial)
        }
    }

    // MARK: Share and directions

    private var shareText: String {
        "\(activity.mapTitle) by \(activity.provider) in \(activity.mapArea), \(activity.mapPrice) per person. Found on Hawaya."
    }

    /// Opens Apple Maps with directions to the activity.
    private func openDirections() {
        let location = CLLocation(latitude: activity.latitude, longitude: activity.longitude)
        let item = MKMapItem(location: location, address: nil)
        item.name = activity.mapTitle
        item.openInMaps(launchOptions: [
            MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeDriving
        ])
    }

    // MARK: Header

    private var header: some View {
        HStack(alignment: .top, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text(activity.mapTitle)
                    .font(.title2.weight(.bold))
                NavigationLink {
                    ProviderPageView(providerName: activity.provider)
                } label: {
                    HStack(spacing: 4) {
                        Text("by \(activity.provider)")
                        Image(systemName: "checkmark.seal.fill")
                        Image(systemName: "chevron.right").font(.caption2)
                    }
                    .font(.subheadline)
                    .foregroundStyle(Color.hawayaTeal)
                }
                .accessibilityLabel("\(activity.provider), verified provider")
                Text(hasExactPlace ? "\(activity.mapArea) · \(LocationManager.format(distance))" : activity.mapArea)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                if activity.reviewCount == 0 && !reviews.isEmpty {
                    // A provider's new listing: only the written reviews count.
                    let average = Double(reviews.reduce(0) { $0 + $1.stars }) / Double(reviews.count)
                    Text("★ \(average.formatted(.number.precision(.fractionLength(1)))) from \(reviews.count) written")
                        .font(.subheadline.weight(.semibold))
                } else if activity.reviewCount == 0 {
                    Text("New on Hawaya")
                        .font(.subheadline.weight(.semibold))
                } else {
                    HStack(spacing: 8) {
                        stars(activity.mapRating)
                        Text(String(format: "%.1f", activity.mapRating))
                            .font(.subheadline.weight(.semibold))
                        Text("(\(activity.reviewCount) ratings)")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }

                Text(activity.mapPrice + " per person")
                    .font(.headline)
                    .foregroundStyle(Color.hawayaTeal)
                    .padding(.top, 2)
            }
        }
    }

    private func stars(_ rating: Double) -> some View {
        HStack(spacing: 2) {
            ForEach(1...5, id: \.self) { i in
                Image(systemName: rating >= Double(i) ? "star.fill" : "star")
                    .font(.caption)
                    .foregroundStyle(.orange)
            }
        }
    }

    // MARK: Quick facts

    private var facts: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
            fact("clock", activity.durationHours.formatted(.number.precision(.fractionLength(0...1))) + " hours")
            fact("person.2", "Up to \(activity.maxGroupSize) people")
            fact("chart.bar", activity.level)
            fact(activity.isIndoor ? "house" : "sun.max", activity.isIndoor ? "Indoor" : "Outdoor")
            if activity.isBeginnerFriendly {
                fact("checkmark.seal", "Beginner friendly")
            }
        }
    }

    private func fact(_ icon: String, _ text: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .foregroundStyle(Color.hawayaTeal)
            Text(text)
                .font(.subheadline)
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(Color.hawayaTeal.opacity(0.08), in: RoundedRectangle(cornerRadius: 14))
    }

    // MARK: About

    private var aboutSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("About").font(.headline)
            Text(activity.about)
                .font(.body)
                .foregroundStyle(.secondary)
        }
    }

    // MARK: Next slot

    @ViewBuilder
    private var nextSlotSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Next session").font(.headline)
            if let slot = nextSlot {
                HStack {
                    Image(systemName: "calendar")
                        .foregroundStyle(Color.hawayaTeal)
                    Text(slot.start.formatted(date: .abbreviated, time: .shortened))
                    Spacer()
                    let left = bookingStore.placesLeft(in: slot)
                    Text(left == 1 ? "1 place left" : "\(left) places left")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(14)
                .background(Color.hawayaTeal.opacity(0.08), in: RoundedRectangle(cornerRadius: 14))
            } else {
                Text("No open sessions right now.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
    }

    // MARK: Reviews

    private var reviewsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Latest reviews").font(.headline)
                Spacer()
                if !reviews.isEmpty {
                    NavigationLink("See all (\(reviews.count))") {
                        ActivityReviewsView(activity: activity)
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.hawayaTeal)
                }
            }
            if reviews.isEmpty {
                Text("No written reviews yet. Check in to a booking to write the first one.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            // Only the newest two here. See all opens the rest.
            ForEach(reviews.prefix(2)) { ActivityReviewRow(review: $0) }
        }
    }
}

#Preview {
    NavigationStack {
        if let first = SampleData.activities.first {
            ActivityDetailsView(activity: first, distance: 1800)
        }
    }
    .environment(ReviewStore())
    .environment(BookingStore())
}
