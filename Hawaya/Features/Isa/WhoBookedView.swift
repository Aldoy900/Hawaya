//
//  WhoBookedView.swift
//  Hawaya · Owner: Isa Althawadi (202300386) · Final app · Feature F9 (Provider listings)
//
//  Shows a provider who booked one of their live listings, grouped by
//  session, and who has checked in. Opened from the listing's card.
//

import SwiftUI

struct WhoBookedView: View {
    let listing: Listing

    @State private var bookings: [BookingRecord] = []
    @State private var isLoading = true
    @State private var errorMessage: String?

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
