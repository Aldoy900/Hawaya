//
//  BookingsTabView.swift
//  Hawaya · Owner: Yousif Aldoy (202404213) · Sprint 2
//
//  The Bookings tab: the bookings made with Hussain's booking screen.
//

import SwiftUI

struct BookingsTabView: View {
    @Environment(BookingStore.self) private var store

    var body: some View {
        Group {
            if store.bookings.isEmpty {
                ContentUnavailableView(
                    "No bookings yet",
                    systemImage: "calendar",
                    description: Text("Pick an activity in Discover and book a time.")
                )
            } else {
                List(store.bookings) { booking in
                    HStack(spacing: 12) {
                        Image(systemName: booking.symbol)
                            .frame(width: 48, height: 48)
                            .background(Color(hex: booking.colorHex), in: RoundedRectangle(cornerRadius: 12))
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(booking.activityTitle).font(.headline)
                            Text("\(booking.start.formatted(.dateTime.weekday(.abbreviated).day().month().hour().minute())) · \(booking.people) people")
                                .font(.footnote)
                                .foregroundStyle(Color.hawayaMuted)
                        }
                        Spacer()
                        Text("BD \(booking.total.formatted())").font(.subheadline.weight(.semibold))
                    }
                    .padding(.vertical, 4)
                }
            }
        }
        .navigationTitle("Bookings")
    }
}

#Preview {
    NavigationStack { BookingsTabView() }
        .environment(BookingStore())
}
