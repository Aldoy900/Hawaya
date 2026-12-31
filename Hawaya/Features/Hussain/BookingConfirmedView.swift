//
//  BookingConfirmedView.swift
//  Hawaya · Owner: Hussain Abbass (202402527) · F5 Booking
//
//  Sprint 2: the "You're booked!" sheet shown after a booking is saved,
//  with what was booked, when, for how many people and the total.
//  Sprint 3: also shows the card it was paid with and the payment reference.
//  Sprint 4: invite a friend, and the text says where to find the QR code.
//  Final app: shows how many people are going to the session.
//

import SwiftUI

struct BookingConfirmedView: View {
    let booking: Booking

    @Environment(BookingStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 64))
                .foregroundStyle(Color.hawayaTeal)
                .padding(.top, 32)

            Text("You're booked!")
                .font(.title.bold())
                .foregroundStyle(Color.hawayaInk)

            // The booking details in one card.
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    Image(systemName: booking.symbol)
                        .foregroundStyle(Color.hawayaDarkInk)
                        .frame(width: 44, height: 44)
                        .background(Color(hex: booking.colorHex), in: RoundedRectangle(cornerRadius: 12))
                    Text(booking.activityTitle)
                        .font(.headline)
                        .foregroundStyle(Color.hawayaInk)
                }
                Divider()
                detailRow("When", booking.start.formatted(.dateTime.weekday(.wide).day().month(.abbreviated).hour().minute()))
                detailRow("People", "\(booking.people)")
                detailRow("Total paid", "BD " + booking.total.formatted(.number.precision(.fractionLength(0...2))))
                detailRow("Paid with", "\(booking.cardBrand) •••• \(booking.cardLast4)")
                detailRow("Reference", booking.paymentReference)
            }
            .hawayaCard()

            if let going = store.peopleGoing(to: booking), let size = booking.activity?.maxGroupSize {
                Label("\(going) of \(size) places are taken, including yours", systemImage: "person.3.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.hawayaTeal)
            }

            Text("Show your QR code at the activity to check in. You can find it, and change or cancel, in My bookings.")
                .font(.subheadline)
                .multilineTextAlignment(.center)
                .foregroundStyle(Color.hawayaMuted)

            Spacer()

            ShareLink(item: "I'm going to \(booking.activityTitle) on \(booking.start.formatted(date: .abbreviated, time: .shortened)). Join me on Hawaya!") {
                Label("Invite a friend", systemImage: "person.badge.plus")
            }
            .buttonStyle(.hawayaSecondary)

            Button("Done") { dismiss() }
                .buttonStyle(.hawayaPrimary)
        }
        .padding(20)
        .background(Color.hawayaBackground)
        .interactiveDismissDisabled()   // close it with Done
    }

    /// One label and value, e.g. "People   4".
    private func detailRow(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label)
                .foregroundStyle(Color.hawayaMuted)
            Spacer()
            Text(value)
                .fontWeight(.semibold)
                .foregroundStyle(Color.hawayaInk)
        }
    }
}

#Preview {
    BookingConfirmedView(booking: Booking(
        id: UUID(), activityTitle: "Intro to Pottery", symbol: "hands.sparkles.fill",
        colorHex: "E8B89A", slotID: UUID(), start: .now, people: 2, total: 24, bookedAt: .now,
        cardBrand: "Visa", cardLast4: "4242", paymentReference: "HWY-7F3A9C"
    ))
    .environment(BookingStore())
}
