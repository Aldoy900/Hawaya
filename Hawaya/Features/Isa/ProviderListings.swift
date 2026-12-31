//
//  ProviderListings.swift
//  Hawaya · Owner: Isa Althawadi (202300386)//
//  Sprint 1: Layout of the "My Listings" Screen with Live, Pending and Drafts Tabs.
//  Final app: the colours come from Shared/Theme.swift, so this screen has a dark mode too.
//  Final app (Yousif): shows the signed-in provider's business name and listings, and real dates in the Today card.
//

import SwiftUI

// MARK: - Screen

struct ProviderListings: View {
    @State private var selected: ListingStatus = .live
    @State private var store = ListingStore.shared
    /// Everyone who booked this provider. Nil until it has loaded.
    @State private var bookings: [BookingRecord]?

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                header
                TodayCard()
                tabs
                let shown = store.myListings(with: selected)
                if shown.isEmpty {
                    Text("No \(selected.rawValue.lowercased()) listings yet")
                        .font(.subheadline)
                        .foregroundStyle(Color.hawayaMuted)
                        .frame(maxWidth: .infinity, minHeight: 80)
                }
                ForEach(shown) { listing in
                    ListingCard(listing: listing, peopleComing: peopleComing(to: listing))
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .readableWidth()
        }
        .background(Color.hawayaBackground.ignoresSafeArea())
        .foregroundStyle(Color.hawayaInk)
        // Runs each time the screen appears, so an approval or a new booking shows.
        .task {
            await store.refresh()
            await loadBookings()
        }
        .refreshable {
            await SharedData.refresh()
            await loadBookings()
        }
    }

    private func loadBookings() async {
        if let latest = try? await AuthService.bookings(forProvider: store.businessName) { bookings = latest }
    }

    /// The people booked for the listing's coming sessions.
    private func peopleComing(to listing: Listing) -> Int? {
        bookings?.people(for: listing).filter { $0.key > .now }.values.reduce(0, +)
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(store.businessName.uppercased())
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color.hawayaMuted)
                Text("My Listings")
                    .font(.largeTitle.bold())
            }
            Spacer()
            NavigationLink {
                ListingFormView(mode: .add) {
                    // A new listing is saved as Pending, so show that tab.
                    selected = .pending
                }
            } label: {
                Image(systemName: "plus")
                    .font(.title2)
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(Color.hawayaTealFill, in: Circle())
            }
            .accessibilityLabel("Add listing")
        }
    }

    private var tabs: some View {
        HStack(spacing: 0) {
            ForEach(ListingStatus.allCases) { status in
                let count = store.myListings(with: status).count
                Button {
                    withAnimation(.snappy) { selected = status }
                } label: {
                    Text("\(status.rawValue) (\(count))")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background {
                            if selected == status {
                                RoundedRectangle(cornerRadius: 10)
                                    .fill(Color.hawayaSurface)
                                    .shadow(color: .black.opacity(0.08), radius: 3, y: 1)
                            }
                        }
                        .contentShape(Rectangle())
                        .accessibilityAddTraits(selected == status ? .isSelected : [])
                }
                .buttonStyle(.plain)
            }
        }
        .padding(3)
        .background(Color.hawayaDisabled, in: RoundedRectangle(cornerRadius: 12))
    }
}

// MARK: - Today card

/// Today's date, and the provider's real sessions from their live listings.
struct TodayCard: View {
    @State private var store = ListingStore.shared

    private var live: [Listing] { store.myListings(with: .live) }

    private var sessionsToday: Int {
        live.flatMap(\.slots).filter { Calendar.current.isDateInToday($0) }.count
    }

    /// The soonest session that hasn't started yet, and its listing.
    private var next: (listing: Listing, start: Date)? {
        live
            .flatMap { listing in listing.slots.map { (listing: listing, start: $0) } }
            .filter { $0.start > .now }
            .min { $0.start < $1.start }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Today").font(.headline)
                Spacer()
                Text(Date.now, format: .dateTime.weekday(.abbreviated).day().month(.abbreviated))
                    .font(.footnote)
                    .opacity(0.8)
            }

            HStack {
                stat("\(sessionsToday)", sessionsToday == 1 ? "session today" : "sessions today")
                stat("\(live.count)", live.count == 1 ? "live listing" : "live listings")
            }

            if let next {
                NavigationLink {
                    ManageSlotsView(listing: next.listing)
                } label: {
                    HStack {
                        Text("Next: \(next.start.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated).hour().minute())) \(next.listing.title)")
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                        Spacer()
                        Image(systemName: "chevron.right")
                    }
                    .font(.subheadline)
                    .padding(.horizontal, 12)
                    .frame(minHeight: 44)
                    .background(.white.opacity(0.12), in: Capsule())
                }
                .buttonStyle(.plain)
            } else {
                Text("No upcoming sessions").font(.subheadline).opacity(0.8)
            }
        }
        .foregroundStyle(.white)
        .padding(16)
        .background(Color.hawayaTealFill, in: RoundedRectangle(cornerRadius: 22))
    }

    private func stat(_ value: String, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(value).font(.largeTitle.bold())
            Text(label).font(.footnote).opacity(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Listing card

struct ListingCard: View {
    let listing: Listing
    var peopleComing: Int? = nil

    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                ActivityPhoto(listing: listing)
                    .frame(width: 70, height: 70)
                    .clipShape(RoundedRectangle(cornerRadius: 16))

                VStack(alignment: .leading, spacing: 8) {
                    Text(listing.title)
                        .font(.headline)

                    HStack(spacing: 5) {
                        Circle().frame(width: 8, height: 8)
                        Text(listing.status.badge)
                    }
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color.hawayaTeal)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(Color.hawayaTeal.opacity(0.1), in: Capsule())

                    Text(listing.detail(peopleComing: peopleComing))
                        .font(.footnote)
                        .foregroundStyle(Color.hawayaMuted)
                }
                Spacer(minLength: 0)
            }

            HStack(spacing: 8) {
                actionButton("Edit") {
                    ListingFormView(mode: .edit(listing))
                }
                actionButton("Manage slots") {
                    ManageSlotsView(listing: listing)
                }
            }
            if listing.status == .live {
                HStack(spacing: 8) {
                    actionButton("Who booked") {
                        WhoBookedView(listing: listing)
                    }
                    actionButton("Reviews") {
                        ListingReviewsView(listing: listing)
                    }
                }
            }
        }
        .padding(16)
        .background(Color.hawayaSurface, in: RoundedRectangle(cornerRadius: 22))
    }

    private func actionButton<Destination: View>(
        _ title: String,
        @ViewBuilder destination: @escaping () -> Destination
    ) -> some View {
        NavigationLink {
            destination()
        } label: {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(Color.primary.opacity(0.07), in: Capsule())
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    ProviderListings()
}
