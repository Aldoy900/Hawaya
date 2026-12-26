//
//  BookingTools.swift
//  Hawaya · Owner: Hussain Abbass (202402527) · Sprint 4 · F5 Booking
//
//  Two helpers for a booking: the QR code shown at check-in, and adding the
//  booking to the iPhone's calendar with a reminder 2 hours before.
//

import SwiftUI
import EventKit
import CoreImage
import CoreImage.CIFilterBuiltins

/// Draws any text as a QR code.
struct QRCodeView: View {
    let text: String

    var body: some View {
        if let image = makeImage() {
            Image(decorative: image, scale: 1)
                .interpolation(.none)      // keeps the squares sharp when enlarged
                .resizable()
                .scaledToFit()
        }
    }

    private func makeImage() -> CGImage? {
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(text.utf8)
        guard let output = filter.outputImage else { return nil }
        return CIContext().createCGImage(output, from: output.extent)
    }
}

enum BookingCalendar {
    /// Asks for permission, adds the booking, and returns the message to show.
    static func add(_ booking: Booking) async -> String {
        let eventStore = EKEventStore()
        do {
            guard try await eventStore.requestWriteOnlyAccessToEvents() else {
                return "Calendar access is off. Turn it on in Settings → Hawaya."
            }
            let event = EKEvent(eventStore: eventStore)
            event.title = booking.activityTitle
            event.startDate = booking.start
            event.endDate = booking.start.addingTimeInterval((booking.activity?.durationHours ?? 1) * 60 * 60)
            event.location = booking.activity.map { "\($0.provider), \($0.area)" }
            event.notes = "Hawaya booking \(booking.paymentReference) for \(booking.people)."
            event.calendar = eventStore.defaultCalendarForNewEvents
            event.addAlarm(EKAlarm(relativeOffset: -2 * 60 * 60))   // 2 hours before
            try eventStore.save(event, span: .thisEvent)
            return "Added to your calendar, with a reminder 2 hours before."
        } catch {
            return "Your calendar couldn't be updated. Please try again."
        }
    }
}
