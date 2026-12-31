//
//  ListingFormView.swift
//  Hawaya · Owner: Isa Althawadi (202300386)
//
//  Sprint 2 · F9: the new listing form (title, price, time slots) with checks
//  for empty fields. A new listing is saved as Pending. The same form edits
//  and deletes an existing listing. Also holds the time-slot editor.
// Sprint 4: new, resubmitted and edited listings are kept in step with the admin queue.
// Final app (Yousif): session details (length, places, indoor, beginners) and the provider's own business name.
//

import SwiftUI

// MARK: - New / edit form

struct ListingFormView: View {
    enum Mode {
        case add
        case edit(Listing)
    }

    let mode: Mode
    var onSaved: (() -> Void)? = nil

    @Environment(\.dismiss) private var dismiss
    @State private var store = ListingStore.shared

    @State private var title: String
    @State private var priceText: String
    @State private var slots: [Date]
    @State private var durationHours: Double
    @State private var maxGroupSize: Int
    @State private var area: String
    @State private var latitude: Double?
    @State private var longitude: Double?
    @State private var isIndoor: Bool
    @State private var isBeginnerFriendly: Bool
    @State private var showErrors = false
    @State private var confirmDelete = false
    @State private var isDeleting = false
    @State private var deleteError: String?
    /// The most people booked in one coming session. Places can't go below it.
    @State private var mostBooked = 0

    init(mode: Mode, onSaved: (() -> Void)? = nil) {
        self.mode = mode
        self.onSaved = onSaved
        switch mode {
        case .add:
            _title = State(initialValue: "")
            _priceText = State(initialValue: "")
            _slots = State(initialValue: [])
            _durationHours = State(initialValue: 2)
            _maxGroupSize = State(initialValue: 8)
            _area = State(initialValue: "")
            _latitude = State(initialValue: nil)
            _longitude = State(initialValue: nil)
            _isIndoor = State(initialValue: true)
            _isBeginnerFriendly = State(initialValue: true)
        case .edit(let listing):
            _title = State(initialValue: listing.title)
            _priceText = State(initialValue: Self.plainText(for: listing.price))
            _slots = State(initialValue: listing.slots)
            _durationHours = State(initialValue: listing.durationHours)
            _maxGroupSize = State(initialValue: listing.maxGroupSize)
            _area = State(initialValue: listing.area ?? "")
            _latitude = State(initialValue: listing.latitude)
            _longitude = State(initialValue: listing.longitude)
            _isIndoor = State(initialValue: listing.isIndoor)
            _isBeginnerFriendly = State(initialValue: listing.isBeginnerFriendly)
        }
    }

    // MARK: Checks

    /// The listing being changed, or nil for a new one.
    private var editedListing: Listing? {
        if case .edit(let listing) = mode { return listing }
        return nil
    }

    /// Bookings are found by the listing's title, so a live one keeps its title.
    private var isTitleLocked: Bool { editedListing?.status == .live }

    private var titleError: String? {
        if title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return "Enter a title" }
        return isTitleUsed ? "Another activity already has this title" : nil
    }

    /// Bookings and reviews are found by title, so every activity needs its own.
    private var isTitleUsed: Bool {
        guard !isTitleLocked else { return false }
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let otherListings = store.listings.filter { $0.id != editedListing?.id }
        let usedTitles = ActivityCatalog.shared.all.map(\.title) + otherListings.map(\.title)
        return usedTitles.contains { $0.caseInsensitiveCompare(cleanTitle) == .orderedSame }
    }

    private var priceError: String? {
        let text = priceText.trimmingCharacters(in: .whitespacesAndNewlines)
        if text.isEmpty { return "Enter a price" }
        guard let value = Self.parsePrice(text), value > 0 else {
            return "Enter a valid price, for example 12 or 7.5"
        }
        return nil
    }

    private var placeError: String? {
        if area.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return "Enter the area, for example Adliya" }
        return latitude == nil ? "Tap the map to drop a pin on the place" : nil
    }

    private var slotsError: String? {
        slots.isEmpty ? "Add at least one time slot" : nil
    }

    // MARK: Body

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                field("Title", error: showErrors ? titleError : nil) {
                    TextField("e.g. Intro to Pottery", text: $title)
                        .textInputAutocapitalization(.words)
                        .disabled(isTitleLocked)
                }
                if isTitleLocked {
                    Text("The title can't be changed while the listing is live, because people's bookings use it.")
                        .font(.footnote)
                        .foregroundStyle(Color.hawayaMuted)
                }

                field("Price per person (BD)", error: showErrors ? priceError : nil) {
                    TextField("e.g. 12", text: $priceText)
                        .keyboardType(.decimalPad)
                }

                field("Area", error: showErrors ? placeError : nil) {
                    TextField("e.g. Adliya", text: $area)
                        .textInputAutocapitalization(.words)
                }
                PinMap(label: "Place", latitude: $latitude, longitude: $longitude)
                Text("Tap the map to place the pin. Explorers use it for the distance and directions.")
                    .font(.footnote)
                    .foregroundStyle(Color.hawayaMuted)

                sessionDetails

                VStack(alignment: .leading, spacing: 8) {
                    Text("Time slots").font(.headline)
                    SlotsEditor(slots: $slots, listing: editedListing)
                    if showErrors, let slotsError {
                        FormError(text: slotsError)
                    }
                }

                if case .add = mode {
                    Text("New listings are saved as Pending until an admin approves them.")
                        .font(.footnote)
                        .foregroundStyle(Color.hawayaMuted)
                }

                Button(saveTitle) { save() }
                    .buttonStyle(.hawayaPrimary)
                    .padding(.top, 4)

                if case .edit = mode {
                    if let deleteError { FormError(text: deleteError) }
                    Button(isDeleting ? "Deleting…" : "Delete listing") { confirmDelete = true }
                        .disabled(isDeleting)
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: 52)
                        .foregroundStyle(Color.hawayaError)
                        .background(Color.hawayaErrorLight, in: Capsule())
                        .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .readableWidth()
        }
        .task { await loadMostBooked() }
        .scrollDismissesKeyboard(.interactively)
        .background(Color.hawayaBackground.ignoresSafeArea())
        .foregroundStyle(Color.hawayaInk)
        .navigationTitle(navigationTitle)
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog("Delete this listing?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Delete", role: .destructive) { deleteListing() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Anyone who booked a coming session is refunded and told. This can't be undone.")
        }
    }

    /// What explorers see about each session.
    private var sessionDetails: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Each session").font(.headline)
            VStack(spacing: 12) {
                Stepper("Length: \(durationHours.formatted()) h", value: $durationHours, in: 0.5...8, step: 0.5)
                Stepper("Places: \(maxGroupSize)", value: $maxGroupSize, in: max(mostBooked, 1)...30)
                if mostBooked > 0 {
                    Text("\(mostBooked == 1 ? "1 person" : "\(mostBooked) people") booked one of your sessions, so it can't have fewer places.")
                        .font(.footnote)
                        .foregroundStyle(Color.hawayaMuted)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                Toggle("Indoor", isOn: $isIndoor)
                Toggle("Good for beginners", isOn: $isBeginnerFriendly)
            }
            .tint(Color.hawayaTeal)
            .hawayaCard()
        }
    }

    private var navigationTitle: String {
        if case .add = mode { return "New listing" }
        return "Edit listing"
    }

    private var saveTitle: String {
        switch mode {
        case .add: return "Submit for approval"
        case .edit(let listing): return listing.status == .drafts ? "Submit for approval" : "Save changes"
        }
    }

    // MARK: Actions

    private func loadMostBooked() async {
        guard let listing = editedListing,
              let found = try? await AuthService.bookings(forProvider: listing.provider) else { return }
        mostBooked = found.people(for: listing).filter { $0.key > .now }.values.max() ?? 0
    }

    private func save() {
        showErrors = true
        guard titleError == nil, priceError == nil, placeError == nil, slotsError == nil,
              let price = Self.parsePrice(priceText) else { return }

        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanArea = area.trimmingCharacters(in: .whitespacesAndNewlines)

        switch mode {
        case .add:
            // The business, hobby and governorate come from the details the admin approved.
            let vendor = UserSession.shared.vendor
            let listing = Listing(title: cleanTitle, price: price, slots: slots.sorted(), status: .pending,
                                  provider: store.businessName,
                                  hobby: vendor?.category ?? "Pottery",
                                  governorate: vendor?.governorate ?? "Capital",
                                  area: cleanArea, latitude: latitude, longitude: longitude,
                                  about: vendor?.about ?? "",
                                  durationHours: durationHours, maxGroupSize: maxGroupSize,
                                  isIndoor: isIndoor, isBeginnerFriendly: isBeginnerFriendly,
                                  ownerUID: UserSession.shared.uid)
            store.add(listing)
            AdminQueueStore.shared.submit(listing)   // it now waits in the admin's queue
        case .edit(let original):
            // Start from the latest copy in the store, then change only what the form edits.
            var updated = store.listing(withID: original.id) ?? original
            updated.title = cleanTitle
            updated.price = price
            updated.area = cleanArea
            updated.latitude = latitude
            updated.longitude = longitude
            updated.slots = slots.sorted()
            updated.durationHours = durationHours
            updated.maxGroupSize = maxGroupSize
            updated.isIndoor = isIndoor
            updated.isBeginnerFriendly = isBeginnerFriendly
            if updated.status == .drafts {
                // Saving a draft (or a rejected listing) sends it for approval.
                updated.status = .pending
                updated.rejectionReason = nil
                store.update(updated)
                AdminQueueStore.shared.submit(updated)
            } else {
                store.update(updated)
                AdminQueueStore.shared.refresh(updated)   // keep a waiting queue item up to date
            }
        }
        onSaved?()
        dismiss()
    }

    private func deleteListing() {
        guard case .edit(let original) = mode else { return }
        let listing = store.listing(withID: original.id) ?? original
        isDeleting = true
        Task {
            do {
                try await store.delete(listing)
                AdminQueueStore.shared.remove(listingID: listing.id)
                dismiss()
            } catch {
                deleteError = error.localizedDescription
            }
            isDeleting = false
        }
    }

    // MARK: Helpers

    /// A white rounded box with a label above it and an error below it.
    private func field<Content: View>(
        _ label: String,
        error: String?,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(label).font(.headline)
            content()
                .padding(.horizontal, 16)
                .frame(minHeight: 52)
                .background(Color.hawayaSurface, in: RoundedRectangle(cornerRadius: 16))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(error == nil ? Color.hawayaBorder : Color.hawayaError, lineWidth: 1.5)
                )
            if let error {
                FormError(text: error)
            }
        }
    }

    /// 12 -> "12", 7.5 -> "7.5" (no locale digits, so it can be edited and parsed again).
    private static func plainText(for price: Double) -> String {
        price == price.rounded() ? String(Int(price)) : String(price)
    }

    /// Accepts "12", "7.5" and "7,5", including Arabic digits.
    private static func parsePrice(_ text: String) -> Double? {
        let normal = text.replacingOccurrences(of: ",", with: ".")
        if let value = Double(normal) { return value }
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        return formatter.number(from: text)?.doubleValue
    }
}

// MARK: - Error message (icon + text, never colour alone)

private struct FormError: View {
    let text: String

    var body: some View {
        Label(text, systemImage: "exclamationmark.circle.fill")
            .font(.footnote.weight(.semibold))
            .foregroundStyle(Color.hawayaError)
    }
}

// MARK: - Time slot editor (used by the form and by Manage slots)

struct SlotsEditor: View {
    @Binding var slots: [Date]
    /// The saved listing, or nil for a new one that nobody could have booked.
    var listing: Listing? = nil
    @State private var newSlot = SlotsEditor.defaultSlot()
    /// How many people booked each time. These can't just be removed: the
    /// provider cancels them in Who booked, so the people are told.
    @State private var peopleBooked: [Date: Int] = [:]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            VStack(spacing: 12) {
                DatePicker("New slot", selection: $newSlot, in: Date.now...,
                           displayedComponents: [.date, .hourAndMinute])
                Button("Add slot") { addSlot() }
                    .buttonStyle(.hawayaSecondary)
            }
            .hawayaCard()

            ForEach(slots.sorted(), id: \.self) { slot in
                HStack {
                    Text(slot.formatted(date: .abbreviated, time: .shortened))
                        .font(.subheadline)
                    Spacer()
                    if let people = peopleBooked[slot] {
                        Text("\(people) booked")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(Color.hawayaTeal)
                            .padding(.trailing, 16)
                    } else {
                        Button {
                            slots.removeAll { $0 == slot }
                        } label: {
                            Image(systemName: "minus.circle.fill")
                                .font(.title3)
                                .foregroundStyle(Color.hawayaError)
                                .frame(width: 44, height: 44)
                        }
                        .accessibilityLabel("Remove slot \(slot.formatted(date: .abbreviated, time: .shortened))")
                    }
                }
                .padding(.leading, 16)
                .frame(minHeight: 48)
                .background(Color.hawayaSurface, in: Capsule())
            }
            if !peopleBooked.isEmpty {
                Text("To cancel a time people booked, open Who booked on the listing.")
                    .font(.footnote)
                    .foregroundStyle(Color.hawayaMuted)
            }
        }
        .task { await loadBookings() }
    }

    private func loadBookings() async {
        guard let listing,
              let found = try? await AuthService.bookings(forProvider: listing.provider) else { return }
        peopleBooked = found.people(for: listing)
    }

    private func addSlot() {
        let calendar = Calendar.current
        let parts = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: newSlot)
        guard let slot = calendar.date(from: parts), slot > .now, !slots.contains(slot) else { return }
        slots.append(slot)
    }

    /// Tomorrow at 10:00.
    private static func defaultSlot() -> Date {
        let calendar = Calendar.current
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: .now) ?? .now
        return calendar.date(bySettingHour: 10, minute: 0, second: 0, of: tomorrow) ?? tomorrow
    }
}

// MARK: - Manage slots

struct ManageSlotsView: View {
    let listing: Listing

    @Environment(\.dismiss) private var dismiss
    @State private var store = ListingStore.shared
    @State private var slots: [Date]
    @State private var showError = false

    init(listing: Listing) {
        self.listing = listing
        _slots = State(initialValue: listing.slots)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(listing.title).font(.title2.bold())

                SlotsEditor(slots: $slots, listing: listing)

                if showError && slots.isEmpty {
                    FormError(text: "Add at least one time slot")
                }

                Button("Save slots") { save() }
                    .buttonStyle(.hawayaPrimary)
                    .padding(.top, 4)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .readableWidth()
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Color.hawayaBackground.ignoresSafeArea())
        .foregroundStyle(Color.hawayaInk)
        .navigationTitle("Manage slots")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func save() {
        guard !slots.isEmpty else {
            showError = true
            return
        }
        var updated = store.listing(withID: listing.id) ?? listing
        updated.slots = slots.sorted()
        store.update(updated)
        AdminQueueStore.shared.refresh(updated)
        dismiss()
    }
}
