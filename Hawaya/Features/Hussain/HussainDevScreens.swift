//
//  HussainDevScreens.swift
//  Hawaya · Owner: Hussain Abbass (202402527)
//
//  Hussain's buttons in the Developer menu. Only Hussain edits this file.
//  One BookingStore is shared by every booking opened from here, so places
//  booked once are taken the next time the screen opens.
//

import SwiftUI

struct HussainDevScreens: View {
    @State private var bookingStore = BookingStore()

    var body: some View {
        NavigationLink("F5 · Book an activity") {
            BookingView(activity: SampleData.activities[0])
                .environment(bookingStore)
        }
        Text("Bookings saved: \(bookingStore.bookings.count)")
            .foregroundStyle(.secondary)
    }
}
