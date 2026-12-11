//
//  RootTabView.swift
//  Hawaya · Owner: Yousif Aldoy (202404213) · Sprint 2
//
//  The app's tabs, now showing everyone's real screens instead of placeholders:
//  - Explorers: Discover, Map (Ali), Bookings (Hussain), My Log (Abdulla), Profile.
//  - Providers: their Listings (Isa) and Profile.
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
            if session.role == .provider {
                providerTabs
            } else {
                explorerTabs   // Host and Admin screens are added in later sprints
            }
        }
        .environment(bookingStore)
        .environment(reviewStore)
        .environment(hobbyLog)
    }

    private var explorerTabs: some View {
        TabView {
            Tab("Discover", systemImage: "safari") {
                NavigationStack { ActivityListView() }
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
                NavigationStack { BookingsTabView() }
            }
            Tab("My Log", systemImage: "medal") {
                NavigationStack { MyLogView() }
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
