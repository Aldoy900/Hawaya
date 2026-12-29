//
//  HostMeetupsView.swift
//  Hawaya · Owner: Hussain Abbass (202402527) · Sprint 4 · F6 Community meetups
//
//  The host's side: their meetups split into Pending, Live and Past, and a
//  screen to manage one meetup (answer join requests, remove people, edit,
//  cancel, or fix a rejected meetup and send it again).
//

import SwiftUI

struct HostMeetupsView: View {
    enum Filter: String, CaseIterable {
        case pending = "Pending"
        case live = "Live"
        case past = "Past"
    }

    @State private var store = MeetupStore.shared
    @State private var filter: Filter = .live
    @State private var showForm = false
    /// The meetup tapped in the list. Setting it opens the manage screen.
    @State private var openedID: UUID?

    var body: some View {
        VStack(spacing: 0) {
            Picker("Meetups", selection: $filter) {
                ForEach(Filter.allCases, id: \.self) { filter in
                    Text("\(filter.rawValue) (\(meetups(in: filter).count))").tag(filter)
                }
            }
            .pickerStyle(.segmented)
            .padding(20)

            List {
                MeetupNoticesSection()
                if meetups(in: filter).isEmpty {
                    ContentUnavailableView(emptyTitle, systemImage: "person.3", description: Text(emptyText))
                        .listRowBackground(Color.clear)
                } else {
                    ForEach(meetups(in: filter)) { meetup in
                        Button { openedID = meetup.id } label: {
                            MeetupRow(meetup: meetup, showsStatus: true)
                        }
                        .buttonStyle(.plain)
                        .listRowBackground(Color.hawayaSurface)
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .refreshable { await store.refresh() }
        }
        .background(Color.hawayaBackground)
        .navigationTitle("My meetups")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("New meetup", systemImage: "plus") { showForm = true }
            }
        }
        .sheet(isPresented: $showForm) { MeetupFormView() }
        .navigationDestination(item: $openedID) { id in ManageMeetupView(meetupID: id) }
        .onAppear { store.syncWithAdmin() }
        .task { await store.refresh() }
    }

    /// Rejected meetups stay under Pending, because the host still has to act on them.
    private func meetups(in filter: Filter) -> [Meetup] {
        store.hostedByMe.filter { meetup in
            switch filter {
            case .pending: !meetup.isPast && (meetup.status == .pending || meetup.status == .rejected)
            case .live: !meetup.isPast && meetup.status == .live
            case .past: meetup.isPast || meetup.status == .cancelled
            }
        }
        .filter { filter == .past || $0.status != .cancelled }
    }

    private var emptyTitle: String {
        switch filter {
        case .pending: "Nothing waiting"
        case .live: "No live meetups"
        case .past: "No past meetups"
        }
    }

    private var emptyText: String {
        switch filter {
        case .pending: "Meetups you send for review show up here."
        case .live: "Tap + to create a free meetup. It goes live once an admin approves it."
        case .past: "Finished and cancelled meetups show up here."
        }
    }
}

// MARK: - Managing one meetup

struct ManageMeetupView: View {
    let meetupID: UUID

    @State private var store = MeetupStore.shared
    @State private var showEdit = false
    @State private var askCancel = false
    /// The person the host wants to remove, while asking to confirm.
    @State private var memberToRemove: MeetupMember?

    var body: some View {
        Group {
            if let meetup = store.meetup(meetupID) {
                content(meetup)
            } else {
                ContentUnavailableView("Meetup not found", systemImage: "questionmark.circle")
            }
        }
        .background(Color.hawayaBackground)
        .navigationTitle("Manage meetup")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func content(_ meetup: Meetup) -> some View {
        List {
            Section {
                MeetupRow(meetup: meetup, showsStatus: true)
                Text(meetup.about)
                    .font(.subheadline)
                    .foregroundStyle(Color.hawayaInk)
                if meetup.status == .rejected {
                    Label(meetup.rejectionReason ?? "No reason was given.",
                          systemImage: "exclamationmark.triangle.fill")
                        .font(.subheadline)
                        .foregroundStyle(Color.hawayaError)
                }
            }

            if meetup.status == .live {
                requestsSection(meetup)
                goingSection(meetup)
            }

            if meetup.status != .cancelled && !meetup.isPast {
                Section {
                    Button(meetup.status == .rejected ? "Fix and send again" : "Edit meetup",
                           systemImage: "pencil") { showEdit = true }
                    Button("Cancel meetup", systemImage: "xmark.circle", role: .destructive) { askCancel = true }
                }
            }
        }
        .scrollContentBackground(.hidden)
        .tint(Color.hawayaTeal)
        .sheet(isPresented: $showEdit) { MeetupFormView(editing: meetup) }
        .confirmationDialog("Cancel \(meetup.title)?", isPresented: $askCancel, titleVisibility: .visible) {
            Button("Cancel meetup", role: .destructive) { store.cancel(meetup.id) }
            Button("Keep it", role: .cancel) { }
        } message: {
            Text("Everyone who joined will see a message. This can't be undone.")
        }
        .confirmationDialog("Remove this person?", isPresented: Binding(
            get: { memberToRemove != nil },
            set: { if !$0 { memberToRemove = nil } }
        ), titleVisibility: .visible, presenting: memberToRemove) { member in
            Button("Remove \(member.name)", role: .destructive) { store.remove(member, from: meetup.id) }
            Button("Keep them", role: .cancel) { }
        } message: { member in
            Text("\(member.name) will see a message and their place opens up.")
        }
    }

    /// People waiting for an answer.
    private func requestsSection(_ meetup: Meetup) -> some View {
        Section {
            if meetup.requests.isEmpty {
                Text(meetup.needsApproval ? "No one is waiting." : "People join instantly, so there are no requests.")
                    .font(.subheadline)
                    .foregroundStyle(Color.hawayaMuted)
            }
            ForEach(meetup.requests) { member in
                HStack {
                    Text(member.name).foregroundStyle(Color.hawayaInk)
                    Spacer()
                    Button("Decline") { store.decline(member, in: meetup.id) }
                        .buttonStyle(.bordered)
                        .tint(Color.hawayaError)
                    Button("Accept") { store.accept(member, in: meetup.id) }
                        .buttonStyle(.borderedProminent)
                        .disabled(meetup.isFull)
                }
            }
        } header: {
            Text("Join requests (\(meetup.requests.count))")
        } footer: {
            if meetup.isFull && !meetup.requests.isEmpty {
                Text("It's full. Remove someone or raise the limit to accept more people.")
            }
        }
    }

    /// People who are coming.
    private func goingSection(_ meetup: Meetup) -> some View {
        Section("Going (\(meetup.going.count) of \(meetup.maxPeople))") {
            if meetup.going.isEmpty {
                Text("No one has joined yet.")
                    .font(.subheadline)
                    .foregroundStyle(Color.hawayaMuted)
            }
            ForEach(meetup.going) { member in
                HStack {
                    Text(member.name).foregroundStyle(Color.hawayaInk)
                    Spacer()
                    Button("Remove") { memberToRemove = member }
                        .buttonStyle(.borderless)
                        .foregroundStyle(Color.hawayaError)
                }
            }
        }
    }
}

// MARK: - Shared pieces

/// One meetup in a list.
struct MeetupRow: View {
    let meetup: Meetup
    var showsStatus = false

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: meetup.symbol)
                .foregroundStyle(Color.hawayaTeal)
                .frame(width: 48, height: 48)
                .background(Color.hawayaTealLight, in: RoundedRectangle(cornerRadius: 12))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(meetup.title)
                    .font(.headline)
                    .foregroundStyle(Color.hawayaInk)
                Text(meetup.dateText)
                    .font(.subheadline)
                    .foregroundStyle(Color.hawayaMuted)
                Text("\(meetup.placeName) · \(meetup.going.count) of \(meetup.maxPeople) going")
                    .font(.caption)
                    .foregroundStyle(Color.hawayaMuted)
            }
            Spacer()
            if showsStatus {
                pill(statusText, isBad: meetup.status == .rejected || meetup.status == .cancelled)
            } else if meetup.isFull {
                pill("Full", isBad: true)
            } else {
                pill("Free", isBad: false)
            }
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())   // the whole row can be tapped
    }

    private var statusText: String {
        if meetup.status == .live && meetup.isPast { return "Finished" }
        return meetup.status.rawValue.capitalized
    }

    private func pill(_ text: String, isBad: Bool) -> some View {
        Text(text)
            .font(.caption.weight(.bold))
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .foregroundStyle(isBad ? Color.hawayaError : Color.hawayaSuccess)
            .background(isBad ? Color.hawayaErrorLight : Color.hawayaSuccessLight, in: Capsule())
    }
}

/// Messages for the signed-in user, e.g. "You're in!". Tapping ✕ clears one.
struct MeetupNoticesSection: View {
    @State private var store = MeetupStore.shared

    var body: some View {
        if !store.myNotices.isEmpty {
            Section("Updates") {
                ForEach(store.myNotices) { notice in
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: "bell.fill")
                            .foregroundStyle(Color.hawayaTeal)
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(notice.text)
                                .font(.subheadline)
                                .foregroundStyle(Color.hawayaInk)
                            Text(notice.date, format: .relative(presentation: .named))
                                .font(.caption)
                                .foregroundStyle(Color.hawayaMuted)
                        }
                        Spacer()
                        Button("Clear", systemImage: "xmark") { store.dismiss(notice) }
                            .labelStyle(.iconOnly)
                            .buttonStyle(.borderless)
                            .foregroundStyle(Color.hawayaMuted)
                    }
                    .listRowBackground(Color.hawayaTealTint)
                }
            }
        }
    }
}

#Preview {
    NavigationStack { HostMeetupsView() }
}
