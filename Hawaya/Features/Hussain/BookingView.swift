//
//  BookingView.swift
//  Hawaya · Owner: Hussain Abbass (202402527) · F5 Booking
//
//  Sprint 1: the layout of the booking screen from the Figma prototype:
//  pick a day, pick a time slot, choose how many people, see the total.
//  Sprint 2: "Confirm booking" checks the slot again and saves the
//  booking in BookingStore. If the slot was just taken it shows a
//  "Slot taken" error; if it works it shows "You're booked!".
//  Sprint 3: "Confirm booking" now opens a payment step (PaymentView).
//  The places are checked before paying, and the booking is only saved
//  once the (simulated) payment goes through.
//  Final app: the places other people booked are loaded when the screen opens,
//  before paying and again after paying.
//

import SwiftUI

struct BookingView: View {
    /// The activity being booked.
    let activity: Activity

    @Environment(BookingStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    @State private var selectedDay: Date?
    @State private var selectedSlot: TimeSlot?
    @State private var people = 1
    /// The error to show, if confirming failed.
    @State private var bookingError: BookingError?
    /// The booking just made. Setting it opens the "You're booked!" sheet.
    @State private var confirmedBooking: Booking?
    /// The slot being paid for. Setting it opens the payment sheet.
    @State private var slotToPay: TimeSlot?
    /// The booking saved after paying, shown once the payment sheet closes.
    @State private var paidBooking: Booking?
    /// True while the places are checked before paying.
    @State private var isChecking = false
    /// Set if the last places went while the user was paying.
    @State private var errorAfterPaying: BookingError?

    // MARK: - Data worked out from the activity

    /// Sessions that already started can't be booked.
    private var futureSlots: [TimeSlot] {
        activity.slots.filter { $0.start > .now }
    }

    /// Every day that has at least one slot, in order.
    private var days: [Date] {
        let starts = futureSlots.map { Calendar.current.startOfDay(for: $0.start) }
        return Array(Set(starts)).sorted()
    }

    /// The slots on the selected day, earliest first.
    private var slotsForSelectedDay: [TimeSlot] {
        guard let day = selectedDay else { return [] }
        return futureSlots
            .filter { Calendar.current.isDate($0.start, inSameDayAs: day) }
            .sorted { $0.start < $1.start }
    }

    /// The most people allowed: the group size, or fewer if the slot has fewer places left.
    private var maxPeople: Int {
        min(activity.maxGroupSize, selectedSlot.map { store.placesLeft(in: $0) } ?? activity.maxGroupSize)
    }

    private var total: Double { activity.price * Double(people) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                activityHeader
                daySection
                slotSection
                peopleSection
            }
            .padding(20)
        }
        .background(Color.hawayaBackground)
        .navigationTitle("Book")
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom) { bottomBar }
        // Start with the first day already picked.
        .onAppear {
            if selectedDay == nil { selectedDay = days.first }
        }
        .task { await store.refreshPlaces(for: activity) }
        .alert(bookingError?.title ?? "", isPresented: Binding(
            get: { bookingError != nil },
            set: { if !$0 { bookingError = nil } }
        )) {
            Button("OK") { errorAfterPaying = nil }
        } message: {
            Text((bookingError?.message ?? "") + (errorAfterPaying == nil ? "" : " Your payment was refunded."))
        }
        .sheet(item: $slotToPay, onDismiss: showConfirmation) { slot in
            PaymentView(activity: activity, slot: slot, people: people) { receipt in
                await finishBooking(slot: slot, receipt: receipt)
            }
        }
        .sheet(item: $confirmedBooking, onDismiss: { dismiss() }) { booking in
            BookingConfirmedView(booking: booking)
        }
    }

    // MARK: - Confirming

    /// Step 1: check the places again (someone else may have booked while
    /// this screen was open), then open the payment step.
    private func confirm() {
        guard let slot = selectedSlot else { return }
        isChecking = true
        Task {
            await store.refreshPlaces(for: activity)
            do {
                try store.checkAvailability(of: slot, people: people)
                slotToPay = slot
            } catch {
                show(error)
            }
            isChecking = false
        }
    }

    /// Step 2: the payment went through. Check once more that nobody took the
    /// places meanwhile, save the booking and close the payment sheet.
    private func finishBooking(slot: TimeSlot, receipt: PaymentReceipt) async {
        await store.refreshPlaces(for: activity)
        do {
            paidBooking = try store.book(activity, slot: slot, people: people, payment: receipt)
        } catch {
            errorAfterPaying = error as? BookingError
        }
        slotToPay = nil
    }

    /// Step 3: once the payment sheet has closed, show "You're booked!" or the error.
    private func showConfirmation() {
        if let errorAfterPaying { show(errorAfterPaying) }
        if let paidBooking {
            confirmedBooking = paidBooking
            self.paidBooking = nil
        }
    }

    private func show(_ error: Error) {
        let bookingError = error as? BookingError ?? .slotTaken
        self.bookingError = bookingError
        if bookingError == .slotTaken { selectedSlot = nil }   // make the user pick again
        people = max(1, min(people, maxPeople))
    }

    // MARK: - Sections

    /// Which activity is being booked, and its price.
    private var activityHeader: some View {
        HStack(spacing: 14) {
            Image(systemName: activity.symbol)
                .font(.title2)
                .foregroundStyle(Color.hawayaInk)
                .frame(width: 56, height: 56)
                .background(Color(hex: activity.colorHex), in: RoundedRectangle(cornerRadius: 14))
            VStack(alignment: .leading, spacing: 2) {
                Text(activity.title)
                    .font(.headline)
                    .foregroundStyle(Color.hawayaInk)
                Text("\(activity.priceText) per person · \(activity.durationHours.formatted()) h")
                    .font(.subheadline)
                    .foregroundStyle(Color.hawayaMuted)
            }
        }
        .hawayaCard()
    }

    /// A row of day cards, scrolling sideways.
    private var daySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Pick a day")
                .font(.headline)
                .foregroundStyle(Color.hawayaInk)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(days, id: \.self) { day in
                        let isOn = day == selectedDay
                        Button {
                            selectedDay = day
                            selectedSlot = nil     // a new day means picking a new time
                            people = 1
                        } label: {
                            VStack(spacing: 4) {
                                Text(day, format: .dateTime.weekday(.abbreviated))
                                    .font(.caption.weight(.semibold))
                                Text(day, format: .dateTime.day())
                                    .font(.title3.bold())
                                Text(day, format: .dateTime.month(.abbreviated))
                                    .font(.caption)
                            }
                            .frame(width: 64, height: 80)
                            .foregroundStyle(isOn ? Color.white : Color.hawayaInk)
                            .background(isOn ? Color.hawayaTeal : Color.white, in: RoundedRectangle(cornerRadius: 16))
                            .overlay(RoundedRectangle(cornerRadius: 16)
                                .stroke(isOn ? Color.clear : Color.hawayaBorder, lineWidth: 1.5))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    /// The time slots for the picked day. Full slots are greyed out and can't be tapped.
    private var slotSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Pick a time")
                .font(.headline)
                .foregroundStyle(Color.hawayaInk)
            FlowLayout(spacing: 10) {
                ForEach(slotsForSelectedDay) { slot in
                    let isOn = slot.id == selectedSlot?.id
                    let left = store.placesLeft(in: slot)
                    let isFull = left == 0
                    Button {
                        selectedSlot = slot
                        people = min(people, maxPeople)
                    } label: {
                        VStack(spacing: 2) {
                            Text(slot.start, format: .dateTime.hour().minute())
                                .font(.headline)
                            Text(isFull ? "Full" : "\(left) left")
                                .font(.caption)
                        }
                        .padding(.horizontal, 18)
                        .frame(minHeight: 56)
                        .foregroundStyle(isFull ? Color.hawayaMuted : (isOn ? Color.white : Color.hawayaInk))
                        .background(
                            isFull ? Color.hawayaBorder : (isOn ? Color.hawayaTeal : Color.white),
                            in: RoundedRectangle(cornerRadius: 14)
                        )
                        .overlay(RoundedRectangle(cornerRadius: 14)
                            .stroke(isOn || isFull ? Color.clear : Color.hawayaBorder, lineWidth: 1.5))
                    }
                    .buttonStyle(.plain)
                    .disabled(isFull)
                }
            }
        }
    }

    /// How many people are coming, from 1 up to the limit.
    private var peopleSection: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("People")
                    .font(.headline)
                    .foregroundStyle(Color.hawayaInk)
                Text("Up to \(maxPeople)")
                    .font(.subheadline)
                    .foregroundStyle(Color.hawayaMuted)
            }
            Spacer()
            Button { people -= 1 } label: { Image(systemName: "minus") }
                .disabled(people <= 1)
                .accessibilityLabel("One person fewer")
            Text("\(people)")
                .font(.title3.bold())
                .frame(minWidth: 36)
                .foregroundStyle(Color.hawayaInk)
            Button { people += 1 } label: { Image(systemName: "plus") }
                .disabled(people >= maxPeople)
                .accessibilityLabel("One more person")
        }
        .buttonStyle(.bordered)
        .tint(Color.hawayaTeal)
        .hawayaCard()
    }

    /// Total price and the Confirm button, fixed at the bottom.
    private var bottomBar: some View {
        VStack(spacing: 10) {
            HStack {
                Text("Total")
                    .foregroundStyle(Color.hawayaMuted)
                Spacer()
                Text("BD " + total.formatted(.number.precision(.fractionLength(0...2))))
                    .font(.title3.bold())
                    .foregroundStyle(Color.hawayaInk)
            }
            Button(isChecking ? "Checking places…" : "Confirm booking", action: confirm)
                .buttonStyle(.hawayaPrimary)
                .disabled(selectedSlot == nil || isChecking)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(Color.hawayaBackground)
    }
}

#Preview {
    NavigationStack {
        BookingView(activity: SampleData.activities[0])
    }
    .environment(BookingStore())
}
