//
//  ProviderListings.swift
//  Hawaya · Owner: Isa Althawadi (202300386)//
//  Sprint 1: Layout of the "My Listings" Screen with Live, Pending and Drafts Tabs.
//

import SwiftUI

// MARK: - Model

enum ListingStatus: String, CaseIterable, Identifiable {
    case live = "Live"
    case pending = "Pending"
    case drafts = "Drafts"

    var id: Self { self }
    var badge: String { self == .drafts ? "Draft" : rawValue }
}

struct Listing: Identifiable {
    let id = UUID()
    let title: String
    let status: ListingStatus
    let detail: String
    let tint: Color

    static let samples: [Listing] = [
        Listing(title: "Intro to Pottery", status: .live,
                detail: "18 bookings this week · ★ 4.8 (126)", tint: Color(hex: 0xD9A884)),
        Listing(title: "Family Pottery Morning", status: .live,
                detail: "7 bookings this week · ★ 4.9 (41)", tint: Color(hex: 0xDDCAAD)),
        // MARK: Placeholders for pending and drafts
        Listing(title: "Pending class", status: .pending,
                detail: "Awaiting review", tint: .sand),
        Listing(title: "Draft class", status: .drafts,
                detail: "Not published yet", tint: .sand)
    ]
}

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
    private let listings = Listing.samples

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                header
                TodayCard()
                tabs
                ForEach(listings.filter { $0.status == selected }) { listing in
                    ListingCard(listing: listing)
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
        }
        .background(Color.pearl.ignoresSafeArea())
        .foregroundStyle(Color.ink)
        .preferredColorScheme(.light)
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("CLAY HOUSE STUDIO")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color.stone)
                Text("My Listings")
                    .font(.largeTitle.bold())
            }
            Spacer()
            Button {
                // TODO: add a new listing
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
                let count = listings.filter { $0.status == status }.count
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

struct TodayCard: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Today").font(.headline)
                Spacer()
                Text("Thu 22 Oct")
                    .font(.footnote)
                    .opacity(0.8)
            }

            HStack {
                stat("2", "sessions")
                stat("11", "people booked")
            }

            Button {
                // TODO: open the next session
            } label: {
                HStack {
                    Text("Next: 16:00 Intro to Pottery · 6 people")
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
                actionButton("Edit")
                actionButton("Manage slots")
            }
        }
        .padding(16)
        .background(.white.opacity(0.6), in: RoundedRectangle(cornerRadius: 22))
    }

    private func actionButton(_ title: String) -> some View {
        Button {
            // TODO: handle action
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
