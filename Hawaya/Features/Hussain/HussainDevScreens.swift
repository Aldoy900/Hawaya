//
//  HussainDevScreens.swift
//  Hawaya · Owner: Hussain Abbass (202402527) · Sprints 3 and 4 · F5 Booking, F6 Meetups
//
//  Hussain's buttons in the Developer menu. Only Hussain edits this file.
//  Sprint 3: uses the app's shared BookingStore (from RootTabView), so a
//  booking made here also shows in the Bookings tab, and adds My bookings
//  and Payment methods.
//  Sprint 4: adds both sides of Meetups.
//

import SwiftUI

struct HussainDevScreens: View {
    @Environment(BookingStore.self) private var bookingStore

    var body: some View {
        NavigationLink("F5 · Book an activity") {
            BookingView(activity: SampleData.activities[0])
        }
        NavigationLink("F5 · My bookings (\(bookingStore.upcoming.count) upcoming, \(bookingStore.past.count) past)") {
            MyBookingsView()
        }
        NavigationLink("F5 · Payment methods") {
            PaymentMethodsView()
        }
        NavigationLink("F6 · Find a meetup") {
            ExploreMeetupsView()
        }
        NavigationLink("F6 · My meetups (host)") {
            HostMeetupsView()
        }
    }
}
