
//
//  AdminModels.swift
//  Hawaya · Owner: Isa Althawadi (202300386) · Sprint 3/4 · Feature F10 (Admin approval)
//
//  The items the admin has to decide on, and the store that keeps them.
//  Listings come from the shared sample data.
//
//Sprint 4: Approving a listing makes it live in My Listing, and rejecting a listing sends it back to Drafts.
//Final app: the queue and the admin's decisions are saved on the phone.
//
//Only Isa edits this file.
 
import SwiftUI
import Observation

// MARK: - Which tab an item belongs to

enum QueueKind: String, CaseIterable, Identifiable, Codable {
    case listings = "Listings"
    case meetups = "Meetups"
    case reports = "Reports"

    var id: Self { self }

    /// Small heading above the item's longer text in the preview.
    /// The two buttons on a card. Reports are hidden or kept; everything else is approved or rejected.
    var approveTitle: String { self == .reports ? "Hide" : "Approve" }
    var rejectTitle: String { self == .reports ? "Keep" : "Reject…" }

    var detailsLabel: String {
        switch self {
        case .listings: return "Details"
        case .meetups: return "About"
        case .reports: return "Reported review"
        }
    }
}

// MARK: - Decision

enum QueueStatus: String, Codable {
    case pending
    case approved
    case rejected
    case hidden      // reports: the reported review is hidden
    case kept        // reports: the reported review stays

    var title: String {
        switch self {
        case .pending: return "Pending"
        case .approved: return "Approved"
        case .rejected: return "Rejected"
        case .hidden: return "Hidden"
        case .kept: return "Kept"
        }
    }

    /// An icon is always shown next to the colour, so meaning is never colour alone.
    var symbol: String {
        switch self {
        case .pending: return "clock"
        case .approved: return "checkmark.circle.fill"
        case .rejected: return "xmark.circle.fill"
        case .hidden: return "eye.slash.fill"
        case .kept: return "eye.fill"
        }
    }

    var color: Color {
        switch self {
        case .pending, .kept: return .hawayaMuted
        case .approved: return .hawayaSuccess
        case .rejected, .hidden: return .hawayaError
        }
    }

    var lightColor: Color {
        switch self {
        case .pending, .kept: return .hawayaBorder
        case .approved: return .hawayaSuccessLight
        case .rejected, .hidden: return .hawayaErrorLight
        }
    }
}

// MARK: - One line of the checklist, e.g. "CR number added"

struct QueueCheck: Identifiable, Codable {
    var id = UUID()
    let text: String
    let passed: Bool
}

// MARK: - One item in the queue

struct QueueItem: Identifiable, Codable {
    var id = UUID()
    let kind: QueueKind
    let title: String
    let submittedBy: String
    let summary: String        // the grey box, e.g. "Paid class · BD 18 · Adliya"
    let details: String        // longer text shown in the preview
    let submittedAt: Date
    var checks: [QueueCheck] = []
    var listingID: UUID?       // set when the item is a provider's listing in My Listings
    var status: QueueStatus = .pending
    var rejectionReason: String?
    var reportID: UUID?        // set when the item is a report from Firebase
    var reviewID: UUID?        // the shared review it is about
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

    /// The queue item for a listing that a provider has sent for approval in My Listings.
    static func forListing(_ listing: Listing, submittedAt: Date = .now) -> QueueItem {
        let times = listing.slots.sorted()
            .map { "• " + $0.formatted(date: .abbreviated, time: .shortened) }
            .joined(separator: "\n")
        return QueueItem(kind: .listings, title: listing.title,
                         submittedBy: listing.provider,
                         summary: "Paid class · \(listing.priceText) · \(slotText(listing.slots.count))",
                         details: "Time slots:\n" + times,
                         submittedAt: submittedAt,
                         checks: [QueueCheck(text: "Title added", passed: !listing.title.isEmpty),
                                  QueueCheck(text: "Price shown", passed: listing.price > 0),
                                  QueueCheck(text: "Time slots added", passed: !listing.slots.isEmpty)],
                         listingID: listing.id)
    }

    // Listings waiting for approval: the pending ones in My Listings, and one from another provider.
    private static var listingSamples: [QueueItem] {
        var list = ListingStore.shared.listings(with: .pending).map {
            forListing($0, submittedAt: hoursAgo(2))
        }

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
    fileprivate static var meetupSamples: [QueueItem] {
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

    // Reported reviews. The first activity name comes from the shared sample data.
    private static var reportSamples: [QueueItem] {
        [
            QueueItem(kind: .reports, title: "Sunset Kayaking",
                      submittedBy: "Reported by Omar T.",
                      summary: "Reason given: Not relevant",
                      details: "“The mangroves at sunset were beautiful and the guide was very patient with beginners.”",
                      submittedAt: hoursAgo(6)),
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

    /// Every change is saved straight away.
    var items: [QueueItem] = [] {
        didSet { save() }
    }

    private static let saveKey = "hawaya.isa.adminQueue"

    /// Loads the saved queue, or the samples the first time.
    private init() {
        if let data = UserDefaults.standard.data(forKey: Self.saveKey),
           let saved = try? JSONDecoder().decode([QueueItem].self, from: data) {
            // Waiting meetups aren't saved, so put the sample one back unless it was decided.
            items = saved + QueueItem.meetupSamples.filter { sample in
                !saved.contains { $0.title == sample.title }
            }
        } else {
            items = QueueItem.samples
        }
        save()
    }

    /// Meetups that are still waiting are left out: the meetups feature (F6)
    /// sends them again when the app opens, so saving them would show them twice.
    private func save() {
        let toSave = items.filter { !($0.kind == .meetups && $0.status == .pending) }
        if let data = try? JSONEncoder().encode(toSave) {
            UserDefaults.standard.set(data, forKey: Self.saveKey)
        }
    }

    /// Items of one kind with one status, newest first.
    func items(of kind: QueueKind, status: QueueStatus) -> [QueueItem] {
        items
            .filter { $0.kind == kind && $0.status == status }
            .sorted { $0.submittedAt > $1.submittedAt }
    }

    /// Items of one kind that have already been decided.
    func decided(of kind: QueueKind) -> [QueueItem] {
        items.filter { $0.kind == kind && $0.status != .pending }
    }

    func pendingCount(of kind: QueueKind) -> Int {
        items(of: kind, status: .pending).count
    }

    /// Approve: a provider's listing becomes Live in My Listings.
    func approve(_ item: QueueItem) {
        guard let index = items.firstIndex(where: { $0.id == item.id }) else { return }
        items[index].status = .approved
        items[index].rejectionReason = nil
        if let listingID = item.listingID {
            ListingStore.shared.setStatus(of: listingID, to: .live)
        }
        if item.kind == .meetups { MeetupStore.shared.syncWithAdmin() }   // the host is told straight away
    }

    /// Reject: a provider's listing goes back to Drafts, with the reason shown on its card.
    func reject(_ item: QueueItem, reason: String) {
        guard let index = items.firstIndex(where: { $0.id == item.id }) else { return }
        items[index].status = .rejected
        items[index].rejectionReason = reason
        if let listingID = item.listingID {
            ListingStore.shared.setStatus(of: listingID, to: .drafts, reason: reason)
        }
        if item.kind == .meetups { MeetupStore.shared.syncWithAdmin() }
    }

    /// Reports: hide the reported review.
    func hide(_ item: QueueItem) {
        decide(item, as: .hidden)
    }

    /// Reports: keep the reported review.
    func keep(_ item: QueueItem) {
        decide(item, as: .kept)
    }

    /// True if the admin hid a sample review with this text.
    func isHidden(reviewText: String) -> Bool {
        guard !reviewText.isEmpty else { return false }
        return items.contains { $0.status == .hidden && $0.reportID == nil && $0.details.contains(reviewText) }
    }

    private func decide(_ item: QueueItem, as status: QueueStatus) {
        guard let index = items.firstIndex(where: { $0.id == item.id }) else { return }
        items[index].status = status
        let decided = items[index]
        Task { await shareDecision(on: decided) }
    }

    // MARK: Reports from Firebase

    /// Saves the decision online. Hiding a review removes it for everyone.
    /// If this fails, `matchReports` tries again.
    private func shareDecision(on item: QueueItem) async {
        guard let reportID = item.reportID, let reviewID = item.reviewID else { return }
        if item.status == .hidden {
            // This also fails if the writer deleted the review. Then there is nothing to hide.
            try? await AuthService.changeShared(PublicReview.self, in: PublicReview.collection, id: reviewID,
                                                fields: ["status"]) { review in
                review.status = .hidden
                return true
            }
            await SharedReviewStore.shared.refresh()
        }
        let answer: ReviewReport.Status = item.status == .hidden ? .hidden : .kept
        try? await AuthService.changeShared(ReviewReport.self, in: ReviewReport.collection, id: reportID,
                                            fields: ["status"]) { report in
            report.status = answer
            return true
        }
    }

    /// For the admin: loads the waiting reports, one queue item for each.
    func matchReports() async {
        guard let waiting = try? await AuthService.loadShared(ReviewReport.self, in: ReviewReport.collection,
                                                              where: "status", is: ReviewReport.Status.pending.rawValue)
        else { return }
        items.removeAll { item in
            guard item.status == .pending, let reportID = item.reportID else { return false }
            return !waiting.contains { $0.id == reportID }   // decided on another phone
        }
        for report in waiting {
            if let item = items.first(where: { $0.reportID == report.id }) {
                if item.status != .pending { await shareDecision(on: item) }   // wasn't saved online
            } else {
                items.append(QueueItem(kind: .reports, title: report.activityTitle,
                                       submittedBy: "Reported by \(report.reporterName)",
                                       summary: "Reason given: \(report.reason)",
                                       details: "“\(report.text)” – \(report.author)",
                                       submittedAt: report.date,
                                       reportID: report.id, reviewID: report.reviewID))
            }
        }
    }

    // MARK: Listings sent from My Listings

    /// A provider sent a listing for approval: add it to the queue (once).
    func submit(_ listing: Listing) {
        guard !items.contains(where: { $0.listingID == listing.id && $0.status == .pending }) else { return }
        items.append(QueueItem.forListing(listing))
    }

    /// A provider changed a listing that is still waiting: update its queue item.
    func refresh(_ listing: Listing) {
        guard let index = items.firstIndex(where: { $0.listingID == listing.id && $0.status == .pending }) else { return }
        var item = QueueItem.forListing(listing, submittedAt: items[index].submittedAt)
        item.id = items[index].id   // the same item, so an open sheet still works
        items[index] = item
    }

    /// After the listings were loaded from Firebase: every waiting listing gets
    /// one queue item, and items for listings that no longer wait are removed.
    func matchListings() {
        let waiting = ListingStore.shared.listings(with: .pending)
        items.removeAll { item in
            guard item.status == .pending, let listingID = item.listingID else { return false }
            return !waiting.contains { $0.id == listingID }
        }
        for listing in waiting {
            submit(listing)    // does nothing if it is already waiting
            refresh(listing)
        }
    }

    /// A provider deleted a listing: take it out of the queue.
    func remove(listingID: UUID) {
        items.removeAll { $0.listingID == listingID }
    }

    /// Puts the sample listings and queue items back, so the demo can be run again.
    func reset() {
        ListingStore.shared.reset()
        items = QueueItem.samples
    }
}
