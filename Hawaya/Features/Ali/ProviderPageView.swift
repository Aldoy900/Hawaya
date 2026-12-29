//
//  ProviderPageView.swift
//  Hawaya · Owner: Ali Jeraish (202300643) · Final app · Feature F4 (Activity details)
//
//  A provider's public page, opened by tapping their name on the details
//  screen: a verified badge, their rating and everything they offer.
//

import SwiftUI

struct ProviderPageView: View {
    let providerName: String

    /// Everything this provider offers, including their approved listings.
    private var activities: [Activity] {
        ActivityCatalog.shared.all.filter { $0.provider == providerName }
    }

    private var ratingCount: Int {
        activities.reduce(0) { $0 + $1.reviewCount }
    }

    /// The average of all their activities. One with more ratings counts more.
    private var averageRating: Double {
        guard ratingCount > 0 else { return 0 }
        let total = activities.reduce(0) { $0 + $1.rating * Double($1.reviewCount) }
        return total / Double(ratingCount)
    }

    /// The places they work in, each named once.
    private var areas: String {
        Set(activities.map(\.area)).sorted().joined(separator: ", ")
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header
                Text("Activities").font(.headline)
                ForEach(activities) { activity in
                    NavigationLink {
                        ActivityDetailsWithBooking(activity: activity)
                    } label: {
                        row(activity)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(16)
        }
        .background(Color.hawayaBackground)
        .foregroundStyle(Color.hawayaInk)
        .navigationTitle("Provider")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(providerName).font(.title2.bold())
            Label("Verified provider", systemImage: "checkmark.seal.fill")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.hawayaSuccess)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Color.hawayaSuccessLight, in: Capsule())
            // Only approved providers can list activities (F12), so every
            // provider shown to explorers has been checked.
            Text("An admin checks every business before it can list activities.")
                .font(.caption)
                .foregroundStyle(Color.hawayaMuted)
            Label(areas, systemImage: "mappin.and.ellipse")
                .font(.subheadline)
            if ratingCount > 0 {
                Label("\(averageRating.formatted(.number.precision(.fractionLength(1)))) from \(ratingCount) ratings",
                      systemImage: "star.fill")
                    .font(.subheadline)
            }
        }
        .hawayaCard()
    }

    private func row(_ activity: Activity) -> some View {
        HStack(spacing: 12) {
            Image(systemName: activity.symbol)
                .foregroundStyle(Color.hawayaInk)
                .frame(width: 48, height: 48)
                .background(Color(hex: activity.colorHex), in: RoundedRectangle(cornerRadius: 12))
            VStack(alignment: .leading, spacing: 2) {
                Text(activity.title).font(.headline)
                Text(activity.nextOpenSlot.map { "Next: " + $0.start.formatted(date: .abbreviated, time: .shortened) }
                     ?? "No open sessions")
                    .font(.subheadline)
                    .foregroundStyle(Color.hawayaMuted)
            }
            Spacer()
            Text(activity.priceText).font(.subheadline.weight(.semibold))
            Image(systemName: "chevron.right")
                .font(.footnote)
                .foregroundStyle(Color.hawayaMuted)
        }
        .hawayaCard(padding: 12)
    }
}

#Preview {
    NavigationStack { ProviderPageView(providerName: "Clay House Studio") }
        .environment(ReviewStore())
        .environment(BookingStore())
}
