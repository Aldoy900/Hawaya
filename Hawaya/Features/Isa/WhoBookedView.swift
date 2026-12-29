//
//  WhoBookedView.swift
//  Hawaya · Owner: Isa Althawadi (202300386) · Final app · Feature F9 (Provider listings)
//
//  Shows a provider who booked one of their live listings, grouped by
//  session, and who has checked in. Opened from the listing's card.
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
                    if start > .now && peopleComing(booked) > 0 {
                        Button("Cancel this session", role: .destructive) {
                            reason = ""
                            cancelling = start
                        }
                        .disabled(isCancelling)
                    }
                } header: {
                    Text(start.formatted(date: .abbreviated, time: .shortened))
                } footer: {
                    Text("\(peopleComing(booked)) of \(listing.maxGroupSize) places booked")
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
    }

    /// Cancels every booking of the session, then takes its time off the listing.
    private func cancelSession(_ start: Date) {
        let text = reason.trimmingCharacters(in: .whitespaces)
        isCancelling = true
        Task {
            do {
                for booking in bookings where booking.start == start && booking.status == .booked {
                    try await AuthService.cancelAsProvider(booking, reason: text.isEmpty ? "The session can't go ahead" : text)
                }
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
            Text(label(for: booking.status))
                .font(.caption.weight(.semibold))
                .foregroundStyle(color(for: booking.status))
        }
    }

    /// Cancelled bookings give their places back, so they don't count.
    private func peopleComing(_ booked: [BookingRecord]) -> Int {
        booked.filter { $0.status != .cancelled }.reduce(0) { $0 + $1.people }
    }

    private func label(for status: BookingRecord.Status) -> String {
        switch status {
        case .booked: "Booked"
        case .checkedIn: "Checked in"
        case .cancelled: "Cancelled"
        }
    }

    private func color(for status: BookingRecord.Status) -> Color {
        switch status {
        case .booked: Color.hawayaTeal
        case .checkedIn: Color.hawayaSuccess
        case .cancelled: Color.hawayaError
        }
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
