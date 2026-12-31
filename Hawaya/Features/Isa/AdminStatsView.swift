//
//  AdminStatsView.swift
//  Hawaya · Owner: Isa Althawadi (202300386) · Final app · Feature F10 (Admin)
//
//  The admin's Stats tab: how many users, bookings and live listings there
//  are, the most booked activities, and what is waiting for a decision.
//

import SwiftUI
import Charts

struct AdminStatsView: View {
    @State private var users: [UserRecord] = []
    @State private var bookings: [BookingRecord] = []
    @State private var isLoading = true
    @State private var errorMessage: String?
    @State private var queue = AdminQueueStore.shared
    @State private var listings = ListingStore.shared

    /// How often one activity was booked.
    private struct ActivityCount: Identifiable {
        let title: String
        let count: Int
        var id: String { title }
    }

    private var activeBookings: [BookingRecord] { bookings.filter { $0.status != .cancelled } }

    /// The five most booked activities, most booked first.
    private var topActivities: [ActivityCount] {
        let groups = Dictionary(grouping: activeBookings, by: \.activityTitle)
        let counts = groups.map { ActivityCount(title: $0.key, count: $0.value.count) }
        let sorted = counts.sorted { $0.count == $1.count ? $0.title < $1.title : $0.count > $1.count }
        return Array(sorted.prefix(5))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if let errorMessage { FormErrorBanner(message: errorMessage) }

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    stat("Users", users.count, icon: "person.2.fill")
                    stat("Suspended", users.filter(\.isSuspended).count, icon: "person.slash.fill")
                    stat("Bookings", activeBookings.count, icon: "ticket.fill")
                    stat("Checked in", bookings.filter { $0.status == .checkedIn }.count, icon: "checkmark.circle.fill")
                    stat("Cancelled", bookings.filter { $0.status == .cancelled }.count, icon: "xmark.circle.fill")
                    stat("Live listings", listings.listings(with: .live).count, icon: "storefront.fill")
                }

                topActivitiesCard
                rolesCard
                queueCard
            }
            .padding(20)
            .readableWidth()
        }
        .background(Color.hawayaBackground)
        .foregroundStyle(Color.hawayaInk)
        .overlay { if isLoading && users.isEmpty { ProgressView() } }
        .navigationTitle("Stats")
        .refreshable { await load() }
        .task { await load() }
    }

    private func stat(_ title: String, _ value: Int, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Image(systemName: icon).foregroundStyle(Color.hawayaTeal)
            Text("\(value)").font(.title.bold())
            Text(title).font(.subheadline).foregroundStyle(Color.hawayaMuted)
        }
        .hawayaCard()
        .accessibilityElement(children: .combine)
    }

    private var topActivitiesCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Most booked").font(.headline)
            if topActivities.isEmpty {
                Text("No bookings yet.").font(.subheadline).foregroundStyle(Color.hawayaMuted)
            } else {
                Chart(topActivities) { item in
                    BarMark(x: .value("Bookings", item.count), y: .value("Activity", item.title))
                        .foregroundStyle(Color.hawayaTeal)
                        .annotation(position: .trailing) { Text("\(item.count)").font(.caption) }
                }
                .chartXAxis(.hidden)
                .frame(height: CGFloat(topActivities.count) * 44)
            }
        }
        .hawayaCard()
    }

    private var rolesCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Users by role").font(.headline)
            ForEach(UserRole.allCases) { role in
                LabeledContent(role.title, value: "\(users.filter { $0.role == role }.count)")
            }
        }
        .font(.subheadline)
        .hawayaCard()
    }

    private var queueCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Waiting for a decision").font(.headline)
            ForEach(QueueKind.allCases) { kind in
                LabeledContent(kind.rawValue, value: "\(queue.pendingCount(of: kind))")
            }
        }
        .font(.subheadline)
        .hawayaCard()
    }

    private func load() async {
        isLoading = true
        do {
            users = try await AuthService.allUsers()
            bookings = try await AuthService.allBookings()
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }
}

#Preview {
    NavigationStack { AdminStatsView() }
}
