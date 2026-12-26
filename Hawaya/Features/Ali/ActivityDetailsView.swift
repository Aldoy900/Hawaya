//
//  ActivityDetailsView.swift
//  Hawaya – Sprint 3/4 (F4 Activity details)
//
//  Details for any sample activity: info, rating, save heart and reviews.
//  Opened from the card that appears when a pin is tapped on the map.
//  Requires iOS 17+.
//

import SwiftUI
import MapKit
import CoreLocation

/// Sample reviews for this screen. Swap for the team's shared reviews once they exist.
private struct DetailReview: Identifiable {
    let id = UUID()
    let name: String
    let stars: Int
    let text: String
}

struct ActivityDetailsView: View {
    let activity: Activity
    let distance: CLLocationDistance

    @State private var isSaved = false

    private let reviews: [DetailReview] = [
        DetailReview(name: "Maryam", stars: 5, text: "Friendly host and a great first session. I would book again."),
        DetailReview(name: "Khalid", stars: 4, text: "Well organised, and good for beginners."),
        DetailReview(name: "Noor", stars: 5, text: "Loved it. Small group, so everyone got attention.")
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                header
                facts
                aboutSection
                nextSlotSection
                reviewsSection
            }
            .padding(16)
        }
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
                    withAnimation(.spring(duration: 0.25)) { isSaved.toggle() }
                } label: {
                    Image(systemName: isSaved ? "heart.fill" : "heart")
                        .foregroundStyle(isSaved ? Color.red : Color.hawayaTeal)
                }
                .accessibilityLabel(isSaved ? "Remove from saved" : "Save")
            }
        }
        .safeAreaInset(edge: .bottom) {
            Button(action: openDirections) {
                Label("Get directions", systemImage: "arrow.triangle.turn.up.right.diamond.fill")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Color.hawayaTeal, in: Capsule())
                    .foregroundStyle(.white)
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 72)        // keeps the button above the tab bar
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
            Image(systemName: activity.mapIcon)
                .font(.system(size: 28, weight: .semibold))
                .foregroundStyle(Color.hawayaTeal)
                .frame(width: 72, height: 72)
                .background(Color.hawayaTeal.opacity(0.12), in: RoundedRectangle(cornerRadius: 20))

            VStack(alignment: .leading, spacing: 4) {
                Text(activity.mapTitle)
                    .font(.title2.weight(.bold))
                Text("by \(activity.provider)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text("\(activity.mapArea) · \(LocationManager.format(distance))")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                HStack(spacing: 8) {
                    stars(activity.mapRating)
                    Text(String(format: "%.1f", activity.mapRating))
                        .font(.subheadline.weight(.semibold))
                    Text("(\(activity.reviewCount) reviews)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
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
            if let slot = activity.nextOpenSlot {
                HStack {
                    Image(systemName: "calendar")
                        .foregroundStyle(Color.hawayaTeal)
                    Text(slot.start.formatted(date: .abbreviated, time: .shortened))
                    Spacer()
                    Text("\(slot.spotsLeft) places left")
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
            Text("Reviews").font(.headline)
            ForEach(reviews) { review in
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(review.name).font(.subheadline.weight(.semibold))
                        Spacer()
                        stars(Double(review.stars))
                    }
                    Text(review.text)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14))
            }
        }
    }
}

#Preview {
    NavigationStack {
        if let first = SampleData.activities.first {
            ActivityDetailsView(activity: first, distance: 1800)
        }
    }
}
