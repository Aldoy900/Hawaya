
//
//  AdminModels.swift
//  Hawaya · Owner: Isa Althawadi (202300386) · Sprint 3 · Feature F10 (Admin approval)
//
//  The items the admin has to decide on, and the store that keeps them.
//  Listings come from the shared sample data.
//  Only Isa edits this file.
//
 
import SwiftUI
import Observation

// MARK: - Which tab an item belongs to

enum QueueKind: String, CaseIterable, Identifiable {
    case listings = "Listings"
    case meetups = "Meetups"
    case reports = "Reports"

    var id: Self { self }

    /// Small heading above the item's longer text in the preview.
    var detailsLabel: String {
        switch self {
        case .listings: return "Description"
        case .meetups: return "About"
        case .reports: return "Reported review"
        }
    }
}

// MARK: - Decision

enum QueueStatus {
    case pending
    case approved
    case rejected

    var title: String {
        switch self {
        case .pending: return "Pending"
        case .approved: return "Approved"
        case .rejected: return "Rejected"
        }
    }

    /// An icon is always shown next to the colour, so meaning is never colour alone.
    var symbol: String {
        switch self {
        case .pending: return "clock"
        case .approved: return "checkmark.circle.fill"
        case .rejected: return "xmark.circle.fill"
        }
    }

    var color: Color {
        switch self {
        case .pending: return .hawayaMuted
        case .approved: return .hawayaSuccess
        case .rejected: return .hawayaError
        }
    }

    var lightColor: Color {
        switch self {
        case .pending: return .hawayaBorder
        case .approved: return .hawayaSuccessLight
        case .rejected: return .hawayaErrorLight
        }
    }
}

// MARK: - One line of the checklist, e.g. "CR number added"

struct QueueCheck: Identifiable {
    let id = UUID()
    let text: String
    let passed: Bool
}

// MARK: - One item in the queue

struct QueueItem: Identifiable {
    let id = UUID()
    let kind: QueueKind
    let title: String
    let submittedBy: String
    let summary: String        // the grey box, e.g. "Paid class · BD 18 · Adliya"
    let details: String        // longer text shown in the preview
    let submittedAt: Date
    var checks: [QueueCheck] = []
    var status: QueueStatus = .pending
    var rejectionReason: String?
}

// MARK: - Sample items

extension QueueItem {
    private static func hoursAgo(_ hours: Double) -> Date {
        Date.now.addingTimeInterval(-hours * 3600)
    }

    /// "1 time slot" or "4 time slots".
    private static func slotText(_ count: Int) -> String {
        count == 1 ? "1 time slot" : "\(count) time slots"
    }

    // Listings waiting for approval.
    private static var listingSamples: [QueueItem] {
        var list = [
            QueueItem(kind: .listings, title: "Wheel Throwing, Level 2",
                      submittedBy: "Clay House Studio",
                      summary: "Paid class · BD 18 · 3 time slots a week · Adliya",
                      details: "Move on from the basics and learn to centre, pull and trim taller forms on the wheel. Intro to Pottery is recommended first.",
                      submittedAt: hoursAgo(2),
                      checks: [QueueCheck(text: "CR number added", passed: true),
                               QueueCheck(text: "3 photos", passed: true),
                               QueueCheck(text: "Price shown", passed: true),
                               QueueCheck(text: "Location set", passed: true)])
        ]

        // Desert Stargazing comes from the team's shared sample data (Shared/SampleData.swift).
        if let stars = SampleData.activities.first(where: { $0.provider == "Sakhir Adventures" }) {
            list.append(
                QueueItem(kind: .listings, title: stars.title,
                          submittedBy: stars.provider,
                          summary: "Paid tour · \(stars.priceText) · \(slotText(stars.slots.count)) · \(stars.area)",
                          details: stars.about,
                          submittedAt: hoursAgo(5),
                          checks: [QueueCheck(text: "CR number added", passed: true),
                                   QueueCheck(text: "4 photos", passed: true),
                                   QueueCheck(text: "Price shown", passed: true),
                                   QueueCheck(text: "Location missing", passed: false)])
            )
        }
        return list
    }

    // Meetups waiting for approval.
    private static var meetupSamples: [QueueItem] {
        [
            QueueItem(kind: .meetups, title: "Friday sunrise run",
                      submittedBy: "Noor Al Khalifa",
                      summary: "Running · Fridays 06:00 · Max 12 · Bahrain Bay",
                      details: "Easy 5 km pace along the bay. All levels welcome, bring water.",
                      submittedAt: hoursAgo(3),
                      checks: [QueueCheck(text: "Meeting point set", passed: true),
                               QueueCheck(text: "Date and time set", passed: true),
                               QueueCheck(text: "Max people set", passed: true),
                               QueueCheck(text: "Description added", passed: true)])
        ]
    }

    // Reported reviews. The activity name comes from the shared sample data.
    private static var reportSamples: [QueueItem] {
        [
            QueueItem(kind: .reports, title: SampleData.activities.first?.title ?? "Intro to Pottery",
                      submittedBy: "Reported by Sara H.",
                      summary: "Reason given: Spam",
                      details: "“Best prices in Bahrain, visit my page for a discount code on all classes!”",
                      submittedAt: hoursAgo(4))
        ]
    }

    static var samples: [QueueItem] { listingSamples + meetupSamples + reportSamples }
}

// MARK: - Store

/// One copy of the admin's queue, shared by every screen in this feature.
@MainActor
@Observable
final class AdminQueueStore {
    static let shared = AdminQueueStore()

    var items: [QueueItem] = QueueItem.samples

    private init() {}

    /// Items of one kind with one status, newest first.
    func items(of kind: QueueKind, status: QueueStatus) -> [QueueItem] {
        items
            .filter { $0.kind == kind && $0.status == status }
            .sorted { $0.submittedAt > $1.submittedAt }
    }

    /// Items of one kind that have already been approved or rejected.
    func decided(of kind: QueueKind) -> [QueueItem] {
        items.filter { $0.kind == kind && $0.status != .pending }
    }

    func pendingCount(of kind: QueueKind) -> Int {
        items(of: kind, status: .pending).count
    }

    func approve(_ item: QueueItem) {
        guard let index = items.firstIndex(where: { $0.id == item.id }) else { return }
        items[index].status = .approved
        items[index].rejectionReason = nil
    }

    func reject(_ item: QueueItem, reason: String) {
        guard let index = items.firstIndex(where: { $0.id == item.id }) else { return }
        items[index].status = .rejected
        items[index].rejectionReason = reason
    }

    /// Puts the sample items back, so the demo can be run again.
    func reset() {
        items = QueueItem.samples
    }
}
