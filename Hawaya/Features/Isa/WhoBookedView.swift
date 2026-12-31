//
//  WhoBookedView.swift
//  Hawaya · Owner: Isa Althawadi (202300386) · Final app · Feature F9 (Provider listings)
//
//  Shows a provider who booked one of their live listings, grouped by
//  session. Opened from the listing's card. The provider marks who arrived,
//  which completes the activity for that person and unlocks their review.
//  The provider can also cancel a session: everyone who booked it is
//  refunded and told the reason the next time they open the app.
//

import SwiftUI

struct WhoBookedView: View {
    let listing: Listing

    @State private var bookings: [BookingRecord] = []
    @State private var isLoading = true
    @State private var errorMessage: String?
    /// The session being cancelled. Setting it opens the question.
    @State private var cancelling: Date?
    @State private var reason = ""
    @State private var isCancelling = false
    /// The person being marked as arrived. Setting it opens the question.
    @State private var arriving: BookingRecord?

    /// The start of every session someone booked, soonest first.
    private var sessions: [Date] {
        Set(bookings.map(\.start)).sorted()
    }

    var body: some View {
        List {
            if let errorMessage {
                Label(errorMessage, systemImage: "exclamationmark.triangle.fill")
                    .foregroundStyle(Color.hawayaError)
            }
            ForEach(sessions, id: \.self) { start in
                let booked = bookings.filter { $0.start == start }
                Section {
                    ForEach(booked) { row($0) }
                    if start > .now && booked.contains(where: { $0.status == .booked }) {
                        Button("Cancel this session", role: .destructive) {
                            reason = ""
                            cancelling = start
                        }
                        .disabled(isCancelling)
                    }
                } header: {
                    Text(start.formatted(date: .abbreviated, time: .shortened))
                } footer: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(peopleComing(booked) == 1 ? "1 place booked in the app" : "\(peopleComing(booked)) places booked in the app")
                        if !isArrivalOpen(start) && booked.contains(where: { $0.status == .booked }) {
                            Text("You can mark people as arrived on the day of the session.")
                        }
                    }
                }
            }
        }
        .overlay {
            if isLoading && bookings.isEmpty {
                ProgressView()
            } else if bookings.isEmpty && errorMessage == nil {
                ContentUnavailableView("No bookings yet", systemImage: "person.2",
                                       description: Text("People who book \(listing.title) appear here."))
            }
        }
        .scrollContentBackground(.hidden)
        .background(Color.hawayaBackground)
        .navigationTitle("Who booked")
        .navigationBarTitleDisplayMode(.inline)
        .refreshable { await load() }
        .task { await load() }
        .alert("Cancel this session?", isPresented: Binding(
            get: { cancelling != nil },
            set: { if !$0 { cancelling = nil } }
        ), presenting: cancelling) { start in
            TextField("Reason, e.g. the instructor is ill", text: $reason)
            Button("Cancel session", role: .destructive) { cancelSession(start) }
            Button("Keep it", role: .cancel) { }
        } message: { start in
            Text("Everyone booked for \(start.formatted(date: .abbreviated, time: .shortened)) will be refunded and told your reason.")
        }
        .alert("Did \(arriving?.userName ?? "this person") arrive?", isPresented: Binding(
            get: { arriving != nil },
            set: { if !$0 { arriving = nil } }
        ), presenting: arriving) { booking in
            Button("Yes, they're here") { markArrived(booking) }
            Button("Not yet", role: .cancel) { }
        } message: { booking in
            Text((booking.start > .now ? "This session hasn't started yet. " : "")
                 + "They can review the activity after this, and it can't be undone.")
        }
    }

    /// People can only arrive on the day of the session, or be marked later.
    private func isArrivalOpen(_ start: Date) -> Bool {
        start < .now || Calendar.current.isDateInToday(start)
    }

    /// Saves that this person came, then loads the list again.
    private func markArrived(_ booking: BookingRecord) {
        Task {
            do {
                try await AuthService.checkInAsProvider(booking)
                await load()
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    /// Cancels every booking of the session, then takes its time off the listing.
    private func cancelSession(_ start: Date) {
        let text = reason.trimmingCharacters(in: .whitespaces)
        isCancelling = true
        Task {
            do {
                try await ListingStore.shared.cancelBookings(of: listing, at: start,
                                                             reason: text.isEmpty ? "The session can't go ahead" : text)
                if var updated = ListingStore.shared.listing(withID: listing.id) {
                    updated.slots.removeAll { $0 == start }
                    ListingStore.shared.update(updated)
                }
                await load()
            } catch {
                errorMessage = error.localizedDescription
            }
            isCancelling = false
        }
    }

    private func row(_ booking: BookingRecord) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(booking.userName).font(.headline)
                Text(booking.people == 1 ? "1 person" : "\(booking.people) people")
                    .font(.subheadline)
                    .foregroundStyle(Color.hawayaMuted)
            }
            Spacer()
            if booking.status == .booked && !isArrivalOpen(booking.start) {
                Text("Booked")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.hawayaMuted)
            } else if booking.status == .booked {
                Button("Mark as arrived") { arriving = booking }
                    .font(.subheadline.weight(.semibold))
                    .buttonStyle(.bordered)
                    .tint(Color.hawayaTeal)
            } else {
                Text(booking.status == .checkedIn ? "Arrived" : "Cancelled")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(booking.status == .checkedIn ? Color.hawayaSuccess : Color.hawayaError)
            }
        }
    }

    /// Cancelled bookings give their places back, so they don't count.
    private func peopleComing(_ booked: [BookingRecord]) -> Int {
        booked.filter { $0.status != .cancelled }.reduce(0) { $0 + $1.people }
    }

    private func load() async {
        isLoading = true
        do {
            bookings = try await AuthService.bookings(forProvider: listing.provider)
                .filter { $0.activityTitle == listing.title }
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }
}

#Preview {
    NavigationStack { WhoBookedView(listing: Listing.samples[0]) }
}
