//
//  RootTabView.swift
//  Hawaya · Owner: Yousif Aldoy (202404213) · Sprint 2, linked Sprint 4 and final app
//
//  The app's tabs, now showing everyone's real screens instead of placeholders:
//  - Explorers: Discover (Sprint 3), Map (Ali), Bookings (Hussain), My Log (Abdulla), Profile.
//  - Providers: their Listings (Isa) and Profile, once a supervisor approves them.
//  - Supervisor (Admin): Vendor requests (Sprint 3), Isa's review queue (F10) and Profile.
//  - Hosts: their Meetups (Hussain, F6), Discover, Calendar (F11), Bookings and Profile.
//  Sprint 4: Bookings shows Hussain's My bookings, and Admin gets Isa's queue.
//  The shared stores are created once here, so a booking or review made in
//  one tab is still there in the others.
//

import SwiftUI

struct RootTabView: View {
    @State private var session = UserSession.shared

    // One copy of each feature's data for the whole app.
    @State private var bookingStore = BookingStore()
    @State private var reviewStore = ReviewStore()
    @State private var hobbyLog = HobbyLog()
    @Environment(\.scenePhase) private var scenePhase
    /// News for the user: a provider checked them in or cancelled (F9), or a review was hidden (F8).
    @State private var news: String?

    var body: some View {
        Group {
            switch session.role {
            case .provider: providerTabs
            case .admin: supervisorTabs
            case .host: hostTabs
            case .explorer: explorerTabs
            }
        }
        .environment(bookingStore)
        .environment(reviewStore)
        .environment(hobbyLog)
        // Each time the app opens, load what everyone shares, then check the
        // bookings of explorers and hosts.
        .onChange(of: scenePhase, initial: true) {
            guard scenePhase == .active else { return }
            Task {
                await SharedData.refresh()
                guard session.role == .explorer || session.role == .host else { return }
                await reviewStore.loadFromFirebase()
                await bookingStore.loadFromFirebase()
                await SavedReminders.update()
                let messages = await bookingStore.loadProviderChanges()
                    + SharedReviewStore.shared.newlyHiddenMessages()
                if !messages.isEmpty { news = messages.joined(separator: "\n\n") }
                await FriendStore.shared.refresh()
                await FriendStore.shared.update(bookingStore.bookings)
            }
        }
        // Friends see a new, changed or cancelled booking straight away.
        .onChange(of: bookingStore.bookings) { _, latest in
            Task { await FriendStore.shared.update(latest) }
        }
        .alert("News about your activities", isPresented: Binding(
            get: { news != nil },
            set: { if !$0 { news = nil } }
        )) {
            Button("OK") { }
        } message: {
            Text(news ?? "")
        }
    }

    private var explorerTabs: some View {
        TabView {
            Tab("Discover", systemImage: "safari") {
                NavigationStack { DiscoverView() }
            }
            Tab("Map", systemImage: "map") {
                NavigationStack {
                    ActivityMapView()
                        .ignoresSafeArea(edges: .bottom)
                        .navigationTitle("Map")
                        .navigationBarTitleDisplayMode(.inline)
                }
            }
            Tab("Bookings", systemImage: "ticket") {
                NavigationStack { MyBookingsView() }
            }
            Tab("My Log", systemImage: "medal") {
                NavigationStack { MyLogView() }
            }
            Tab("Profile", systemImage: "person.crop.circle") {
                NavigationStack { ProfileView() }
            }
        }
    }

    /// Host role: running meetups comes first, but a host can still find and
    /// book activities like everyone else.
    private var hostTabs: some View {
        TabView {
            Tab("Meetups", systemImage: "person.3") {
                NavigationStack { MeetupsView() }
            }
            Tab("Discover", systemImage: "safari") {
                NavigationStack { DiscoverView() }
            }
            Tab("Calendar", systemImage: "calendar") {
                NavigationStack { EventCalendarView() }
            }
            Tab("Bookings", systemImage: "ticket") {
                NavigationStack { MyBookingsView() }
            }
            Tab("Profile", systemImage: "person.crop.circle") {
                NavigationStack { ProfileView() }
            }
        }
    }

    /// Admin role: the supervisor approves new providers (Sprint 3).
    private var supervisorTabs: some View {
        TabView {
            Tab("Vendors", systemImage: "person.badge.shield.checkmark") {
                NavigationStack { VendorApprovalsView() }
            }
            Tab("Review", systemImage: "checklist") {
                NavigationStack { AdminQueueView() }
            }
            Tab("Users", systemImage: "person.2") {
                NavigationStack { AdminUsersView() }
            }
            Tab("Stats", systemImage: "chart.bar") {
                NavigationStack { AdminStatsView() }
            }
            Tab("Profile", systemImage: "person.crop.circle") {
                NavigationStack { ProfileView() }
            }
        }
        // Puts meetups that are still waiting into the Review queue after a restart.
        .onAppear { MeetupStore.shared.syncWithAdmin() }
    }

    private var providerTabs: some View {
        TabView {
            Tab("Listings", systemImage: "storefront") {
                NavigationStack { ProviderListings() }
            }
            Tab("Profile", systemImage: "person.crop.circle") {
                NavigationStack { ProfileView() }
            }
        }
    }
}

#Preview {
    RootTabView()
}
