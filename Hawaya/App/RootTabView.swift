//
//  RootTabView.swift
//  Hawaya · Owner: Yousif Aldoy (202404213) · Sprint 2, linked Sprint 4
//
//  The app's tabs, now showing everyone's real screens instead of placeholders:
//  - Explorers: Discover (Sprint 3), Map (Ali), Bookings (Hussain), My Log (Abdulla), Profile.
//  - Providers: their Listings (Isa) and Profile, once a supervisor approves them.
//  - Supervisor (Admin): Vendor requests (Sprint 3), Isa's review queue (F10) and Profile.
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

    var body: some View {
        Group {
            switch session.role {
            case .provider: providerTabs
            case .admin: supervisorTabs
            default: explorerTabs   // Host screens are added in a later sprint
            }
        }
        .environment(bookingStore)
        .environment(reviewStore)
        .environment(hobbyLog)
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
            Tab("Bookings", systemImage: "calendar") {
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

    /// Admin role: the supervisor approves new providers (Sprint 3).
    private var supervisorTabs: some View {
        TabView {
            Tab("Vendors", systemImage: "person.badge.shield.checkmark") {
                NavigationStack { VendorApprovalsView() }
            }
            Tab("Review", systemImage: "checklist") {
                NavigationStack { AdminQueueView() }
            }
            Tab("Profile", systemImage: "person.crop.circle") {
                NavigationStack { ProfileView() }
            }
        }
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
