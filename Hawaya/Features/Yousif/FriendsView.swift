//
//  FriendsView.swift
//  Hawaya · Owner: Yousif Aldoy (202404213) · Final app · Following friends
//
//  Opened from Profile. The user can share what they do with a friend code,
//  follow friends with theirs, and see what those friends booked or did.
//  Tapping a friend's activity opens its details, to book the same one.
//

import SwiftUI

struct FriendsView: View {
    @Environment(BookingStore.self) private var bookingStore
    @State private var store = FriendStore.shared

    @State private var typedCode = ""
    @State private var isWorking = false
    @State private var errorMessage: String?
    @State private var askStopSharing = false
    /// The activity the user tapped. Setting it opens its details.
    @State private var opened: Activity?

    var body: some View {
        List {
            sharingSection
            followSection
            if store.following.isEmpty {
                Section("Friends") {
                    Text("Friends you follow show up here.").foregroundStyle(Color.hawayaMuted)
                }
            }
            ForEach(store.following) { friendSection($0) }
        }
        .scrollContentBackground(.hidden)
        .background(Color.hawayaBackground)
        .tint(Color.hawayaTeal)
        .navigationTitle("Friends")
        .task { await store.refresh() }
        .refreshable { await store.refresh() }
        .navigationDestination(item: $opened) { ActivityDetailsWithBooking(activity: $0) }
        .confirmationDialog("Stop sharing?", isPresented: $askStopSharing, titleVisibility: .visible) {
            Button("Stop sharing", role: .destructive) {
                run { try await store.stopSharing() }
            }
        } message: {
            Text("Your code stops working. You get a new one if you share again.")
        }
        .alert("That didn't work", isPresented: Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )) {
            Button("OK") { }
        } message: {
            Text(errorMessage ?? "")
        }
    }

    // MARK: Sections

    private var sharingSection: some View {
        Section {
            if let code = store.myCode {
                LabeledContent("My code") {
                    Text(code).font(.headline.monospaced()).textSelection(.enabled)
                }
                ShareLink(item: "Follow me on Hawaya with the code \(code).") {
                    Label("Send my code", systemImage: "square.and.arrow.up")
                }
                Button("Stop sharing", role: .destructive) { askStopSharing = true }
            } else {
                Button("Share my activities") {
                    run { try await store.startSharing(bookingStore.bookings) }
                }
            }
        } header: {
            Text("My activities")
        } footer: {
            Text("Anyone with your code sees your first name, and the activities you booked or finished with their dates and times. They don't see what you paid.")
        }
        .disabled(isWorking)
    }

    private var followSection: some View {
        Section("Follow a friend") {
            HStack {
                TextField("Friend code", text: $typedCode)
                    .textInputAutocapitalization(.characters)
                    .autocorrectionDisabled()
                Button("Follow") {
                    run {
                        try await store.follow(code: typedCode)
                        typedCode = ""
                    }
                }
                .disabled(typedCode.isEmpty)
            }
        }
        .disabled(isWorking)
    }

    /// One friend: what they booked or did, soonest first.
    private func friendSection(_ friend: Friend) -> some View {
        Section {
            if let feed = store.feeds[friend.code] {
                if feed.items.isEmpty {
                    Text("Nothing booked yet.").foregroundStyle(Color.hawayaMuted)
                }
                ForEach(feed.items) { itemRow($0) }
            } else {
                Text("\(friend.name) isn't sharing right now.").foregroundStyle(Color.hawayaMuted)
            }
        } header: {
            HStack {
                Text(friend.name)
                Spacer()
                Button("Unfollow") {
                    run { try await store.unfollow(friend) }
                }
                .font(.caption)
                .disabled(isWorking)
            }
        }
    }

    private func itemRow(_ item: FriendFeed.Item) -> some View {
        Button {
            opened = ActivityCatalog.shared.all.first { $0.title == item.title }
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.title).font(.headline).foregroundStyle(Color.hawayaInk)
                    Text(item.start.formatted(date: .abbreviated, time: .shortened))
                        .font(.subheadline)
                        .foregroundStyle(Color.hawayaMuted)
                }
                Spacer()
                Text(item.isDone ? "Done" : "Going")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(item.isDone ? Color.hawayaSuccess : Color.hawayaTeal)
            }
        }
    }

    /// Runs something that needs the internet, and shows the error if it fails.
    private func run(_ work: @escaping () async throws -> Void) {
        isWorking = true
        Task {
            do {
                try await work()
            } catch {
                errorMessage = error.localizedDescription
            }
            isWorking = false
        }
    }
}

#Preview {
    NavigationStack { FriendsView() }
        .environment(BookingStore())
        .environment(ReviewStore())
}
