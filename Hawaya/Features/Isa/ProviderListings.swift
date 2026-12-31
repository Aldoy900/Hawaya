//
//  ProviderListings.swift
//  Hawaya · Owner: Isa Althawadi (202300386)//
//  Sprint 1: Layout of the "My Listings" Screen with Live, Pending and Drafts Tabs.
//  Final app (Yousif): shows the signed-in provider's business name and listings, and real dates in the Today card.
//

import SwiftUI

// MARK: - Colors (Hawaya style guide)

extension Color {
    init(hex: UInt) {
        self.init(red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255)
    }

    static let seaTeal = Color(hex: 0x0E6B66)   // Primary, buttons
    static let tealTint = Color(hex: 0xE2EFED)  // Secondary buttons
    static let sand = Color(hex: 0xF2C98A)      // Logo, badges
    static let pearl = Color(hex: 0xF4F1EC)     // Background
    static let ink = Color(hex: 0x1D1B18)       // Text
    static let stone = Color(hex: 0x5F5A52)     // Secondary text
    static let error = Color(hex: 0xB42318)     // Errors only
}

// MARK: - Screen

struct ProviderListings: View {
    @State private var selected: ListingStatus = .live
    @State private var store = ListingStore.shared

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
                        .foregroundStyle(Color.stone)
                        .frame(maxWidth: .infinity, minHeight: 80)
                }
                ForEach(shown) { listing in
                    ListingCard(listing: listing)
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
        }
        .background(Color.pearl.ignoresSafeArea())
        .foregroundStyle(Color.ink)
        .preferredColorScheme(.light)
        .refreshable { await SharedData.refresh() }
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(store.businessName.uppercased())
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color.stone)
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
                    .background(Color.seaTeal, in: Circle())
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
                                    .fill(.white.opacity(0.9))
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
        .background(.black.opacity(0.06), in: RoundedRectangle(cornerRadius: 12))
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
        .background(Color.seaTeal, in: RoundedRectangle(cornerRadius: 22))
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

    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                RoundedRectangle(cornerRadius: 16)
                    .fill(listing.tint)
                    .frame(width: 70, height: 70)
                    .overlay {
                        PotShape()
                            .stroke(Color.ink, style: StrokeStyle(lineWidth: 2, lineJoin: .round))
                            .frame(width: 14, height: 18)
                    }

                VStack(alignment: .leading, spacing: 8) {
                    Text(listing.title)
                        .font(.headline)

                    HStack(spacing: 5) {
                        Circle().frame(width: 8, height: 8)
                        Text(listing.status.badge)
                    }
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color.seaTeal)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(Color.seaTeal.opacity(0.1), in: Capsule())

                    Text(listing.detail)
                        .font(.footnote)
                        .foregroundStyle(Color.stone)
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
        .background(.white.opacity(0.6), in: RoundedRectangle(cornerRadius: 22))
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
                .background(.black.opacity(0.06), in: Capsule())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Pot icon

struct PotShape: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width, h = rect.height
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: rect.minX + x * w, y: rect.minY + y * h)
        }
        var path = Path()
        path.move(to: p(0.15, 0))
        path.addLine(to: p(0.85, 0))
        path.addQuadCurve(to: p(0.8, 1), control: p(1.15, 0.5))
        path.addLine(to: p(0.2, 1))
        path.addQuadCurve(to: p(0.15, 0), control: p(-0.15, 0.5))
        path.closeSubpath()
        return path
    }
}

#Preview {
    ProviderListings()
}
