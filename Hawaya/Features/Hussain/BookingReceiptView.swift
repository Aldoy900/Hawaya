//
//  BookingReceiptView.swift
//  Hawaya · Owner: Hussain Abbass (202402527) · Sprint 3, extended Sprint 4 · F5 Booking
//
//  One booking: its status and receipt. Sprint 4 adds the QR code for
//  checking in, Add to Calendar, changing the booking, and cancelling it with
//  a confirmation and a simulated refund.
//  Final app: the QR code holds normal text, so any phone's camera can read it.
//  The provider confirms who came (F9), and this screen changes by itself.
//

import SwiftUI

struct BookingReceiptView: View {
    let bookingID: UUID

    @Environment(BookingStore.self) private var store
    @Environment(ReviewStore.self) private var reviewStore
    @State private var showChange = false
    @State private var askCancel = false
    /// The alert to show after cancelling or using the calendar.
    @State private var alertTitle = ""
    @State private var alertText = ""
    @State private var showAlert = false

    var body: some View {
        Group {
            if let booking = store.booking(bookingID) {
                content(booking)
            } else {
                ContentUnavailableView("Booking not found", systemImage: "questionmark.circle")
            }
        }
        .background(Color.hawayaBackground)
        .navigationTitle("Booking")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func content(_ booking: Booking) -> some View {
        ScrollView {
            VStack(spacing: 16) {
                BookingStatusPill(status: booking.status)
                    .padding(.top, 8)
                if booking.status == .upcoming { checkInCard(booking) }
                receiptCard(booking)
                if booking.status == .upcoming { actions(booking) }
                if booking.status == .completed { reviewLink(booking) }

                Text("This is a simulated payment. No real money was charged.")
                    .font(.caption)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Color.hawayaMuted)
            }
            .padding(20)
            .readableWidth()
        }
        .sheet(isPresented: $showChange) { ChangeBookingView(booking: booking) }
        .confirmationDialog("Cancel this booking?", isPresented: $askCancel, titleVisibility: .visible) {
            Button("Cancel booking", role: .destructive) { cancel(booking) }
            Button("Keep booking", role: .cancel) { }
        } message: {
            Text("\(booking.totalText) will be refunded to \(booking.cardText).")
        }
        .alert(alertTitle, isPresented: $showAlert) {
            Button("OK") { }
        } message: {
            Text(alertText)
        }
    }

    // MARK: - Check-in

    private func checkInCard(_ booking: Booking) -> some View {
        VStack(spacing: 12) {
            QRCodeView(text: qrText(booking))
                .frame(width: 180, height: 180)
                .padding(16)               // scanners need an empty white border
                .background(Color.white)
                .accessibilityLabel("Check-in QR code for \(booking.paymentReference)")
            Text("Show this code when you arrive")
                .font(.headline)
                .foregroundStyle(Color.hawayaInk)
            Text("\(booking.activity?.provider ?? "The provider") marks you as arrived. Then the activity is completed, and you can review it.")
                .font(.subheadline)
                .multilineTextAlignment(.center)
                .foregroundStyle(Color.hawayaMuted)
        }
        .frame(maxWidth: .infinity)
        .hawayaCard()
        .task { await waitForProvider() }
    }

    /// While the QR code is on screen, asks every 5 seconds if the provider
    /// marked the user as arrived. It stops when the code goes away.
    private func waitForProvider() async {
        while !Task.isCancelled {
            let messages = await store.loadProviderChanges()
            if !messages.isEmpty { show("News about your booking", messages.joined(separator: "\n\n")) }
            try? await Task.sleep(for: .seconds(5))
        }
    }

    /// What a camera shows after scanning the code. It is normal text: the old
    /// "hawaya-booking:" looked like a link that no app could open.
    private func qrText(_ booking: Booking) -> String {
        """
        Hawaya booking \(booking.paymentReference)
        \(booking.activityTitle)
        \(booking.start.formatted(.dateTime.day().month(.abbreviated).year()))
        People: \(booking.people)
        """
    }

    // MARK: - Receipt

    private func receiptCard(_ booking: Booking) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(booking.activityTitle)
                .font(.title3.bold())
                .foregroundStyle(Color.hawayaInk)
            Divider()
            line("When", booking.start.formatted(.dateTime.weekday(.wide).day().month(.wide).hour().minute()))
            line("People", "\(booking.people)")
            if let checkedInAt = booking.checkedInAt {
                line("Checked in", checkedInAt.formatted(date: .abbreviated, time: .shortened))
            }
            Divider()
            line(booking.status == .cancelled ? "Refunded" : "Total paid", booking.totalText)
            line("Card", booking.cardText)
            line("Booked on", booking.bookedAt.formatted(date: .abbreviated, time: .shortened))
            if let cancelledAt = booking.cancelledAt {
                line("Cancelled on", cancelledAt.formatted(date: .abbreviated, time: .shortened))
            }
            if let reason = booking.providerReason {
                line("Cancelled by the provider", reason)
            }
            line("Reference", booking.paymentReference)
        }
        .hawayaCard()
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

    // MARK: - Actions

    /// Opens the review screen (F8), until the user has reviewed this activity.
    @ViewBuilder
    private func reviewLink(_ booking: Booking) -> some View {
        if let activity = booking.activity,
           !reviewStore.reviews.contains(where: { $0.activityTitle == booking.activityTitle }) {
            NavigationLink {
                WriteReviewView(activity: activity)
            } label: {
                Label("Write a review", systemImage: "star")
            }
            .buttonStyle(.hawayaPrimary)
        }
    }

    private func actions(_ booking: Booking) -> some View {
        VStack(spacing: 12) {
            Button {
                Task { show("Calendar", await BookingCalendar.add(booking)) }
            } label: {
                Label("Add to Calendar", systemImage: "calendar.badge.plus")
            }
            .buttonStyle(.hawayaSecondary)

            if booking.canChange {
                Button { showChange = true } label: {
                    Label("Change booking", systemImage: "arrow.triangle.2.circlepath")
                }
                .buttonStyle(.hawayaSecondary)
                Button("Cancel booking", role: .destructive) { askCancel = true }
                    .foregroundStyle(Color.hawayaError)
                    .frame(minHeight: 44)
                Text("Free to change or cancel until \(booking.changeDeadline.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated).hour().minute())).")
                    .font(.footnote)
                    .foregroundStyle(Color.hawayaMuted)
            } else {
                Text(BookingError.tooLate.message)
                    .font(.footnote)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Color.hawayaMuted)
            }
        }
    }

    private func cancel(_ booking: Booking) {
        do {
            try store.cancel(booking)
            show("Booking cancelled", "\(booking.totalText) was refunded to \(booking.cardText) (simulated).")
        } catch {
            show(BookingError.tooLate.title, BookingError.tooLate.message)
        }
    }

    private func show(_ title: String, _ text: String) {
        alertTitle = title
        alertText = text
        showAlert = true
    }
}
