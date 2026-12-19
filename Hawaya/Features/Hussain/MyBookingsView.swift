//
//  MyBookingsView.swift
//  Hawaya · Owner: Hussain Abbass (202402527) · Sprint 3 · F5 Booking
//
//  My bookings: the user's saved booking records, split into Upcoming and
//  Past. Tapping one opens its receipt. Records are kept on the phone by
//  BookingStore, so they are still here after closing the app.
//

import SwiftUI

struct MyBookingsView: View {
    @Environment(BookingStore.self) private var store

    enum Filter: String, CaseIterable {
        case upcoming = "Upcoming"
        case past = "Past"
    }

    @State private var section: Filter = .upcoming

    private var shown: [Booking] { section == .upcoming ? store.upcoming : store.past }

    var body: some View {
        VStack(spacing: 0) {
            Picker("Bookings", selection: $section) {
                ForEach(Filter.allCases, id: \.self) { section in
                    Text("\(section.rawValue) (\(count(of: section)))").tag(section)
                }
            }
            .pickerStyle(.segmented)
            .padding(20)

            if shown.isEmpty {
                ContentUnavailableView(
                    section == .upcoming ? "No upcoming bookings" : "No past bookings",
                    systemImage: section == .upcoming ? "calendar.badge.plus" : "clock.arrow.circlepath",
                    description: Text(section == .upcoming
                                      ? "Pick an activity in Discover and book a time."
                                      : "Activities you've been to will show up here.")
                )
            } else {
                List {
                    ForEach(shown) { booking in
                        NavigationLink {
                            BookingReceiptView(booking: booking)
                        } label: {
                            BookingRow(booking: booking)
                        }
                        .listRowBackground(Color.hawayaSurface)
                    }
                    if section == .past {
                        Text("Total spent on Hawaya: BD \(store.totalSpent.formatted(.number.precision(.fractionLength(0...2))))")
                            .font(.footnote)
                            .foregroundStyle(Color.hawayaMuted)
                            .listRowBackground(Color.clear)
                    }
                }
                .scrollContentBackground(.hidden)
            }
        }
        .background(Color.hawayaBackground)
        .navigationTitle("My bookings")
    }

    private func count(of section: Filter) -> Int {
        section == .upcoming ? store.upcoming.count : store.past.count
    }
}

/// One booking in the list.
struct BookingRow: View {
    let booking: Booking

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: booking.symbol)
                .foregroundStyle(Color.hawayaInk)
                .frame(width: 48, height: 48)
                .background(Color(hex: booking.colorHex), in: RoundedRectangle(cornerRadius: 12))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(booking.activityTitle)
                    .font(.headline)
                    .foregroundStyle(Color.hawayaInk)
                Text(booking.start, format: .dateTime.weekday(.abbreviated).day().month(.abbreviated).hour().minute())
                    .font(.subheadline)
                    .foregroundStyle(Color.hawayaMuted)
                Text("\(booking.people) \(booking.people == 1 ? "person" : "people") · \(booking.cardBrand) •••• \(booking.cardLast4)")
                    .font(.caption)
                    .foregroundStyle(Color.hawayaMuted)
            }
            Spacer()
            Text("BD " + booking.total.formatted(.number.precision(.fractionLength(0...2))))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.hawayaInk)
        }
        .padding(.vertical, 4)
    }
}

/// The receipt for one booking.
struct BookingReceiptView: View {
    let booking: Booking

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Image(systemName: booking.isPast ? "checkmark.seal.fill" : "ticket.fill")
                    .font(.system(size: 48))
                    .foregroundStyle(Color.hawayaTeal)
                    .padding(.top, 16)
                Text(booking.isPast ? "Completed" : "Upcoming")
                    .font(.caption.weight(.bold))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .foregroundStyle(booking.isPast ? Color.hawayaSuccess : Color.hawayaTeal)
                    .background(booking.isPast ? Color.hawayaSuccessLight : Color.hawayaTealLight, in: Capsule())

                VStack(alignment: .leading, spacing: 12) {
                    Text(booking.activityTitle)
                        .font(.title3.bold())
                        .foregroundStyle(Color.hawayaInk)
                    Divider()
                    line("When", booking.start.formatted(.dateTime.weekday(.wide).day().month(.wide).hour().minute()))
                    line("People", "\(booking.people)")
                    line("Price per person", "BD " + (booking.total / Double(max(booking.people, 1))).formatted(.number.precision(.fractionLength(0...2))))
                    Divider()
                    line("Total paid", "BD " + booking.total.formatted(.number.precision(.fractionLength(0...2))))
                    line("Paid with", "\(booking.cardBrand) •••• \(booking.cardLast4)")
                    line("Booked on", booking.bookedAt.formatted(date: .abbreviated, time: .shortened))
                    line("Reference", booking.paymentReference)
                }
                .hawayaCard()

                Text("Simulated payment for the Hawaya prototype. No real money was charged.")
                    .font(.caption)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Color.hawayaMuted)
            }
            .padding(20)
        }
        .background(Color.hawayaBackground)
        .navigationTitle("Receipt")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func line(_ label: String, _ value: String) -> some View {
        HStack(alignment: .top) {
            Text(label).foregroundStyle(Color.hawayaMuted)
            Spacer()
            Text(value)
                .fontWeight(.semibold)
                .multilineTextAlignment(.trailing)
                .foregroundStyle(Color.hawayaInk)
        }
        .font(.subheadline)
    }
}

#Preview {
    NavigationStack { MyBookingsView() }
        .environment(BookingStore())
}
