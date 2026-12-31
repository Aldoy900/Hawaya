//
//  ChangeBookingView.swift
//  Hawaya · Owner: Hussain Abbass (202402527) · Sprint 4 · F5 Booking
//
//  Lets the user move a booking to another time or change how many people are
//  coming. If the price goes up, the difference is charged to the same card;
//  if it goes down, it is refunded. Both are simulated.
//

import SwiftUI

struct ChangeBookingView: View {
    let booking: Booking

    @Environment(BookingStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    @State private var selectedSlot: TimeSlot?
    @State private var people: Int
    @State private var isSaving = false
    @State private var errorMessage: String?
    @State private var showDone = false

    init(booking: Booking) {
        self.booking = booking
        _people = State(initialValue: booking.people)
    }

    var body: some View {
        NavigationStack {
            Group {
                if let activity = booking.activity {
                    form(activity)
                } else {
                    ContentUnavailableView("This activity is no longer listed", systemImage: "calendar.badge.exclamationmark")
                }
            }
            .background(Color.hawayaBackground)
            .navigationTitle("Change booking")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }.disabled(isSaving)
                }
            }
        }
        .interactiveDismissDisabled(isSaving)
    }

    private func form(_ activity: Activity) -> some View {
        List {
            Section(activity.title) {
                ForEach(futureSlots(of: activity)) { slot in slotRow(slot) }
            }
            Section {
                Stepper("People: \(people)", value: $people, in: 1...maxPeople(for: activity))
            } footer: {
                Text("Up to \(maxPeople(for: activity)) at this time.")
            }
            Section {
                Text(priceNote(for: activity))
                    .font(.subheadline)
                    .foregroundStyle(Color.hawayaInk)
                if let errorMessage {
                    Label(errorMessage, systemImage: "exclamationmark.triangle.fill")
                        .font(.subheadline)
                        .foregroundStyle(Color.hawayaError)
                }
            }
        }
        .scrollContentBackground(.hidden)
        .tint(Color.hawayaTeal)
        .safeAreaInset(edge: .bottom) {
            Button(isSaving ? "Saving…" : "Save changes") { saveChanges(activity) }
                .buttonStyle(.hawayaPrimary)
                .disabled(isSaving || !hasChanges)
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
                .background(Color.hawayaBackground)
        }
        .task { await store.refreshPlaces(for: activity) }
        .onAppear {
            // Start with the time that is booked now.
            if selectedSlot == nil {
                selectedSlot = activity.slots.first { $0.start.isSameSession(as: booking.start) }
            }
        }
        .alert("Booking changed", isPresented: $showDone) {
            Button("Done") { dismiss() }
        } message: {
            Text("Your booking and receipt are up to date.")
        }
    }

    /// One time to pick, with the places left. Full times can't be tapped.
    private func slotRow(_ slot: TimeSlot) -> some View {
        let left = store.placesLeft(in: slot, ignoring: booking)
        let isOn = slot.id == selectedSlot?.id
        return Button {
            selectedSlot = slot
            people = min(people, left)
        } label: {
            HStack {
                Text(slot.start, format: .dateTime.weekday(.abbreviated).day().month(.abbreviated).hour().minute())
                    .foregroundStyle(left == 0 ? Color.hawayaMuted : Color.hawayaInk)
                Spacer()
                Text(left == 0 ? "Full" : "\(left) left")
                    .font(.caption)
                    .foregroundStyle(Color.hawayaMuted)
                Image(systemName: isOn ? "largecircle.fill.circle" : "circle")
                    .foregroundStyle(isOn ? Color.hawayaTeal : Color.hawayaBorder)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(left == 0)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    // MARK: - Worked out from the choices

    private func futureSlots(of activity: Activity) -> [TimeSlot] {
        activity.slots.filter { $0.start > .now }.sorted { $0.start < $1.start }
    }

    private func maxPeople(for activity: Activity) -> Int {
        guard let selectedSlot else { return max(people, 1) }
        return max(min(activity.maxGroupSize, store.placesLeft(in: selectedSlot, ignoring: booking)), 1)
    }

    private var hasChanges: Bool {
        guard let selectedSlot else { return false }
        return !selectedSlot.start.isSameSession(as: booking.start) || people != booking.people
    }

    /// Positive: the user pays more. Negative: the user gets money back.
    private func difference(for activity: Activity) -> Double {
        activity.price * Double(people) - booking.total
    }

    private func priceNote(for activity: Activity) -> String {
        let difference = difference(for: activity)
        let amount = "BD " + abs(difference).formatted(.number.precision(.fractionLength(0...2)))
        if difference > 0 { return "\(amount) more will be charged to \(booking.cardText) (simulated)." }
        if difference < 0 { return "\(amount) will be refunded to \(booking.cardText) (simulated)." }
        return "The price stays the same."
    }

    // MARK: - Saving

    /// Checks the places, charges any difference, then saves the change.
    private func saveChanges(_ activity: Activity) {
        guard let slot = selectedSlot else { return }
        errorMessage = nil
        isSaving = true
        Task {
            var refundNote = ""     // added to an error that comes after paying
            do {
                guard booking.canChange else { throw BookingError.tooLate }   // before charging anything
                await store.refreshPlaces(for: activity)
                try store.checkAvailability(of: slot, people: people, changing: booking)
                let extra = difference(for: activity)
                if extra > 0 {
                    _ = try await PaymentSimulator.charge(
                        amount: extra,
                        brand: CardBrand(rawValue: booking.cardBrand) ?? .other,
                        last4: booking.cardLast4
                    )
                    refundNote = " The extra payment was refunded."
                }
                try await store.change(booking, of: activity, to: slot, people: people)
                showDone = true
            } catch let error as BookingError {
                errorMessage = error.message + refundNote
            } catch let error as PaymentError {
                errorMessage = error.message
            } catch {
                errorMessage = "Something went wrong. Please try again."
            }
            isSaving = false
        }
    }
}
