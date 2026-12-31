
//
//  AdminQueueView.swift
//  Hawaya · Owner: Isa Althawadi (202300386) · Sprint 3 · Feature F10 (Admin approval)
//
//  The admin's queue with Listings, Meetups and Reports tabs. Each waiting item
//  can be approved, or rejected with a reason. Decided items move to a
//  "Decided" list under the queue. Only Isa edits this file.
//Sprint 4: approved listings go live in My Listings, and reported reviews are hidden or kept.
//  Final app: hiding or keeping a reported review also needs the admin's own reason.
//
 
import SwiftUI

// MARK: - Queue screen

struct AdminQueueView: View {
    @State private var store = AdminQueueStore.shared
    @State private var selected: QueueKind = .listings
    /// The decision that needs a reason. Setting it opens the reason sheet.
    @State private var deciding: ReasonRequest?
    @State private var previewing: QueueItem?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header
                tabs

                let waiting = store.items(of: selected, status: .pending)
                if waiting.isEmpty {
                    ContentUnavailableView("All caught up",
                                           systemImage: "checkmark.seal",
                                           description: Text("Nothing is waiting in \(selected.rawValue)."))
                        .padding(.top, 24)
                }

                ForEach(waiting) { item in
                    QueueCard(item: item,
                              onPreview: { previewing = item },
                              onApprove: {
                                  // Reports are hidden or kept; everything else is approved or rejected.
                                  if item.kind == .reports {
                                      deciding = ReasonRequest(item: item, decision: .hidden)
                                  } else {
                                      store.approve(item)
                                  }
                              },
                              onReject: {
                                  deciding = ReasonRequest(item: item,
                                                           decision: item.kind == .reports ? .kept : .rejected)
                              })
                }

                let decided = store.decided(of: selected)
                if !decided.isEmpty {
                    Text("Decided")
                        .font(.headline)
                        .padding(.top, 8)
                    ForEach(decided) { item in
                        DecidedRow(item: item)
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .readableWidth()
        }
        .background(Color.hawayaBackground)
        .foregroundStyle(Color.hawayaInk)
        .navigationBarTitleDisplayMode(.inline)
        .refreshable { await SharedData.refresh() }
        .task { await SharedData.refresh() }
        .sheet(item: $deciding) { request in
            ReasonSheet(request: request) { reason in
                switch request.decision {
                case .hidden: store.hide(request.item, reason: reason)
                case .kept: store.keep(request.item, reason: reason)
                default: store.reject(request.item, reason: reason)
                }
            }
        }
        .sheet(item: $previewing) { item in
            ItemPreviewSheet(item: item)
        }
    }

    // MARK: Header

    private var header: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("ADMIN")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Color.hawayaMuted)
            Text("Review queue")
                .font(.largeTitle.bold())
        }
    }

    // MARK: Tabs

    private var tabs: some View {
        HStack(spacing: 0) {
            ForEach(QueueKind.allCases) { kind in
                let isOn = selected == kind
                Button {
                    withAnimation(.snappy) { selected = kind }
                } label: {
                    Text("\(kind.rawValue) \(store.pendingCount(of: kind))")
                        .font(.subheadline.weight(isOn ? .bold : .medium))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background {
                            if isOn {
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(Color.hawayaSurface)
                                    .shadow(color: .black.opacity(0.08), radius: 3, y: 1)
                            }
                        }
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isOn ? .isSelected : [])
            }
        }
        .padding(3)
        .background(Color.hawayaBorder.opacity(0.7), in: RoundedRectangle(cornerRadius: 14))
    }
}

// MARK: - A waiting item with Preview, Reject and Approve

struct QueueCard: View {
    let item: QueueItem
    let onPreview: () -> Void
    let onApprove: () -> Void
    let onReject: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(item.title).font(.headline)
                    Text("\(item.submittedBy) · \(item.submittedAt.formatted(.relative(presentation: .numeric)))")
                        .font(.subheadline)
                        .foregroundStyle(Color.hawayaMuted)
                }
                Spacer()
                Button("Preview", action: onPreview)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.hawayaTeal)
                    .frame(minHeight: 44)
                    .accessibilityLabel("Preview \(item.title)")
            }

            Text(item.summary)
                .font(.subheadline)
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.hawayaBackground, in: RoundedRectangle(cornerRadius: 12))

            CheckGrid(checks: item.checks)

            HStack(spacing: 12) {
                Button(action: onReject) {
                    Text(item.kind.rejectTitle)
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: 56)
                        .foregroundStyle(Color.hawayaInk)
                        .background(Color.hawayaBackground, in: Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(item.kind.rejectTitle) \(item.title)")

                Button(item.kind.approveTitle, action: onApprove)
                    .buttonStyle(.hawayaPrimary)
                    .accessibilityLabel("\(item.kind.approveTitle) \(item.title)")
            }
        }
        .hawayaCard()
    }
}

// MARK: - The checklist: ✓ in teal when done, ✗ in red when missing

struct CheckGrid: View {
    let checks: [QueueCheck]

    var body: some View {
        if !checks.isEmpty {
            LazyVGrid(columns: [GridItem(.flexible(), alignment: .leading),
                                GridItem(.flexible(), alignment: .leading)],
                      alignment: .leading, spacing: 8) {
                // Two columns, filled row by row: CR number | photos, then price | location.
                ForEach(checks) { check in
                    Label(check.text, systemImage: check.passed ? "checkmark" : "xmark")
                        .font(.subheadline)
                        .foregroundStyle(check.passed ? Color.hawayaTeal : Color.hawayaError)
                }
            }
        }
    }
}

// MARK: - An item that has been decided

struct DecidedRow: View {
    let item: QueueItem

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(item.title).font(.subheadline.weight(.semibold))
                Spacer()
                StatusBadge(status: item.status)
            }
            if let reason = item.rejectionReason {
                Text("Reason: \(reason)")
                    .font(.footnote)
                    .foregroundStyle(Color.hawayaMuted)
            }
            // What happened in My Listings (only for a provider's own listing).
            if item.listingID != nil, item.status == .approved {
                Label("Now Live in My Listings", systemImage: "arrow.right.circle")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color.hawayaTeal)
            }
            if item.listingID != nil, item.status == .rejected {
                Label("Sent back to Drafts", systemImage: "arrow.uturn.backward.circle")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color.hawayaMuted)
            }
        }
        .hawayaCard()
    }
}

struct StatusBadge: View {
    let status: QueueStatus

    var body: some View {
        Label(status.title, systemImage: status.symbol)
            .font(.footnote.weight(.semibold))
            .foregroundStyle(status.color)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(status.lightColor, in: Capsule())
    }
}

// MARK: - Preview of an item

struct ItemPreviewSheet: View {
    let item: QueueItem
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(item.title).font(.title2.bold())
                    Text(item.submittedBy)
                        .font(.subheadline)
                        .foregroundStyle(Color.hawayaMuted)
                }

                Text(item.summary)
                    .font(.subheadline)
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.hawayaSurface, in: RoundedRectangle(cornerRadius: 12))

                VStack(alignment: .leading, spacing: 4) {
                    Text(item.kind.detailsLabel)
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Color.hawayaMuted)
                    Text(item.details).font(.body)
                }

                CheckGrid(checks: item.checks)

                Button("Done") { dismiss() }
                    .buttonStyle(.hawayaSecondary)
                    .padding(.top, 8)
            }
            .padding(20)
            .readableWidth()
        }
        .background(Color.hawayaBackground)
        .foregroundStyle(Color.hawayaInk)
        .presentationDetents([.medium, .large])
        .presentationCornerRadius(28)
    }
}

// MARK: - Reject, hide or keep with a reason

/// The item the admin is deciding on, and the decision: rejected, hidden or kept.
struct ReasonRequest: Identifiable {
    let item: QueueItem
    let decision: QueueStatus
    var id: UUID { item.id }

    var buttonTitle: String {
        switch decision {
        case .hidden: return "Hide review"
        case .kept: return "Keep review"
        default: return "Reject"
        }
    }

    var question: String {
        switch decision {
        case .hidden: return "Hide this review?"
        case .kept: return "Keep this review?"
        default: return "Reject “\(item.title)”?"
        }
    }

    /// Who sees the reason.
    var explanation: String {
        switch decision {
        case .hidden: return "The writer of the review will see your reason."
        case .kept: return "The review stays. Your reason is saved in Decided."
        default: return "\(item.submittedBy) will see your reason."
        }
    }

    var example: String {
        switch decision {
        case .hidden: return "e.g. It advertises another business"
        case .kept: return "e.g. It's an honest opinion"
        default: return "e.g. Add a location so people can find you"
        }
    }
}

struct ReasonSheet: View {
    let request: ReasonRequest
    let onConfirm: (String) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var reason = ""
    @State private var showError = false

    private var cleanReason: String {
        reason.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(request.question)
                .font(.title2.bold())
            Text(request.explanation)
                .font(.subheadline)
                .foregroundStyle(Color.hawayaMuted)
                .fixedSize(horizontal: false, vertical: true)   // two lines instead of "…"

            VStack(alignment: .leading, spacing: 8) {
                Text("Reason").font(.headline)
                TextField(request.example, text: $reason, axis: .vertical)
                    .lineLimit(3...5)
                    .padding(16)
                    .background(Color.hawayaSurface, in: RoundedRectangle(cornerRadius: 16))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(showError ? Color.hawayaError : Color.hawayaBorder, lineWidth: 1.5)
                    )
                if showError {
                    Label("Enter a reason", systemImage: "exclamationmark.circle.fill")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Color.hawayaError)
                }
            }

            Spacer(minLength: 0)

            Button(action: confirm) {
                Text(request.buttonTitle)
                    .font(.headline)
                    .frame(maxWidth: .infinity, minHeight: 56)
                    .foregroundStyle(Color.white)
                    .background(request.decision == .kept ? Color.hawayaTealFill : Color.hawayaErrorFill, in: Capsule())
            }
            .buttonStyle(.plain)

            Button("Cancel") { dismiss() }
                .buttonStyle(.hawayaSecondary)
        }
        .padding(20)
        .background(Color.hawayaBackground)
        .foregroundStyle(Color.hawayaInk)
        .presentationDetents([.medium])
        .presentationCornerRadius(28)
    }

    private func confirm() {
        guard !cleanReason.isEmpty else {
            showError = true
            return
        }
        onConfirm(cleanReason)
        dismiss()
    }
}

#Preview {
    NavigationStack { AdminQueueView() }
}
