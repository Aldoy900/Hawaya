//
//  MyBookingsView.swift
//  Hawaya · Owner: Hussain Abbass (202402527) · Sprints 3 and 4 · F5 Booking
//
//  My bookings: the user's saved booking records, split into Upcoming and
//  Past. Tapping one opens its receipt. Records are kept on the phone by
//  BookingStore, so they are still here after closing the app.
//  Sprint 4: past bookings show if they were completed, missed or cancelled,
//  and the Meetups button opens F6. The receipt moved to its own file.
//

import SwiftUI

struct MyBookingsView: View {
    @Environment(BookingStore.self) private var store

    enum Filter: String, CaseIterable {
        case upcoming = "Upcoming"
        case past = "Past"
    }

    @State private var section: Filter = .upcoming
    /// The booking tapped in the list. Setting it opens the booking, which
    /// stays open even if cancelling moves it to the other list.
    @State private var openedID: UUID?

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
                        Button { openedID = booking.id } label: {
                            BookingRow(booking: booking)
                        }
                        .buttonStyle(.plain)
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
        .navigationDestination(item: $openedID) { id in BookingReceiptView(bookingID: id) }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                NavigationLink { MeetupsView() } label: {
                    Label("Meetups", systemImage: "person.3")
                }
            }
        }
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
                .foregroundStyle(Color.hawayaDarkInk)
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
                Text("\(booking.people) \(booking.people == 1 ? "person" : "people") · \(booking.cardText)")
                    .font(.caption)
                    .foregroundStyle(Color.hawayaMuted)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 6) {
                Text(booking.totalText)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.hawayaInk)
                if booking.status != .upcoming { BookingStatusPill(status: booking.status) }
            }
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())   // the whole row can be tapped
    }
}

/// A small coloured label such as "Completed" or "Cancelled".
struct BookingStatusPill: View {
    let status: BookingStatus

    var body: some View {
        Text(status.rawValue)
            .font(.caption.weight(.bold))
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .foregroundStyle(textColor)
            .background(backColor, in: Capsule())
    }

    private var textColor: Color {
        switch status {
        case .upcoming: return .hawayaTeal
        case .completed: return .hawayaSuccess
        case .missed: return .hawayaMuted
        case .cancelled: return .hawayaError
        }
    }

    private var backColor: Color {
        switch status {
        case .upcoming: return .hawayaTealLight
        case .completed: return .hawayaSuccessLight
        case .missed: return .hawayaBorder
        case .cancelled: return .hawayaErrorLight
        }
    }
}

#Preview {
    NavigationStack { MyBookingsView() }
        .environment(BookingStore())
}
