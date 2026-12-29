//
//  ExploreMeetupsView.swift
//  Hawaya · Owner: Hussain Abbass (202402527) · Sprint 4 · F6 Community meetups
//
//  The explorer's side: find a free meetup, open it, join it (or ask to
//  join), see the host's answer, and leave again.
//

import SwiftUI
import MapKit
import CoreLocation

/// The way in to meetups: hosts see the meetups they run, everyone else sees
/// meetups to join.
struct MeetupsView: View {
    var body: some View {
        if UserSession.shared.role == .host {
            HostMeetupsView()
        } else {
            ExploreMeetupsView()
        }
    }
}

struct ExploreMeetupsView: View {
    enum Filter: String, CaseIterable {
        case find = "Find"
        case mine = "Joined"
    }

    @State private var store = MeetupStore.shared
    @State private var filter: Filter = .find
    /// The hobby picked in the filter menu, or nil for all.
    @State private var hobby: String?
    @State private var openedID: UUID?

    private var shown: [Meetup] {
        let list = filter == .find ? store.upcoming : store.joinedByMe
        return list.filter { hobby == nil || $0.hobby == hobby }
    }

    var body: some View {
        VStack(spacing: 0) {
            Picker("Meetups", selection: $filter) {
                Text(Filter.find.rawValue).tag(Filter.find)
                Text("\(Filter.mine.rawValue) (\(store.joinedByMe.count))").tag(Filter.mine)
            }
            .pickerStyle(.segmented)
            .padding(20)

            List {
                MeetupNoticesSection()
                if shown.isEmpty {
                    ContentUnavailableView(
                        filter == .find ? "No meetups found" : "You haven't joined any",
                        systemImage: "person.3",
                        description: Text(filter == .find ? "Try another hobby, or check again soon."
                                                          : "Open a meetup under Find and tap Join.")
                    )
                    .listRowBackground(Color.clear)
                } else {
                    ForEach(shown) { meetup in
                        Button { openedID = meetup.id } label: { MeetupRow(meetup: meetup) }
                            .buttonStyle(.plain)
                            .listRowBackground(Color.hawayaSurface)
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .refreshable { await store.refresh() }
        }
        .background(Color.hawayaBackground)
        .navigationTitle("Meetups")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Picker("Hobby", selection: $hobby) {
                        Text("All hobbies").tag(String?.none)
                        ForEach(SampleData.interests, id: \.self) { Text($0).tag(String?.some($0)) }
                    }
                } label: {
                    Label("Filter by hobby", systemImage: hobby == nil
                          ? "line.3.horizontal.decrease.circle" : "line.3.horizontal.decrease.circle.fill")
                }
            }
        }
        .navigationDestination(item: $openedID) { id in MeetupDetailView(meetupID: id) }
        .onAppear { store.syncWithAdmin() }
        .task { await store.refresh() }
    }
}

// MARK: - One meetup

struct MeetupDetailView: View {
    let meetupID: UUID

    @State private var store = MeetupStore.shared
    @State private var askLeave = false

    var body: some View {
        Group {
            if let meetup = store.meetup(meetupID) {
                content(meetup)
            } else {
                ContentUnavailableView("Meetup not found", systemImage: "questionmark.circle")
            }
        }
        .background(Color.hawayaBackground)
        .navigationTitle("Meetup")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func content(_ meetup: Meetup) -> some View {
        let point = CLLocationCoordinate2D(latitude: meetup.latitude, longitude: meetup.longitude)
        return ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 8) {
                    TagPill(text: meetup.hobby)
                    Text(meetup.title)
                        .font(.title2.bold())
                        .foregroundStyle(Color.hawayaInk)
                    Text("Hosted by \(meetup.hostName) · Free")
                        .font(.subheadline)
                        .foregroundStyle(Color.hawayaMuted)
                }

                VStack(alignment: .leading, spacing: 12) {
                    Label(meetup.dateText, systemImage: "calendar")
                    Label(meetup.placeName, systemImage: "mappin.and.ellipse")
                    Label(meetup.isFull ? "Full (\(meetup.maxPeople) people)"
                                        : "\(meetup.going.count) going · \(meetup.placesLeft) places left",
                          systemImage: "person.3")
                    if meetup.needsApproval {
                        Label("The host approves people first", systemImage: "checkmark.shield")
                    }
                }
                .font(.subheadline)
                .foregroundStyle(Color.hawayaInk)
                .hawayaCard()

                Text(meetup.about)
                    .foregroundStyle(Color.hawayaInk)

                Map(initialPosition: .region(
                    MKCoordinateRegion(center: point, latitudinalMeters: 1500, longitudinalMeters: 1500)
                )) {
                    Marker(meetup.placeName, coordinate: point).tint(Color.hawayaTeal)
                }
                .frame(height: 180)
                .clipShape(RoundedRectangle(cornerRadius: 20))
                .allowsHitTesting(false)   // just a picture, so it doesn't block scrolling
            }
            .padding(20)
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                ShareLink(item: "Join me at \(meetup.title), \(meetup.dateText) at \(meetup.placeName). Find it on Hawaya!")
            }
        }
        .safeAreaInset(edge: .bottom) {
            joinBar(meetup)
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
                .background(Color.hawayaBackground)
        }
        .confirmationDialog("Leave this meetup?", isPresented: $askLeave, titleVisibility: .visible) {
            Button("Leave", role: .destructive) { store.leave(meetup.id) }
            Button("Stay", role: .cancel) { }
        } message: {
            Text("Your place opens up for someone else.")
        }
    }

    /// The button at the bottom changes with the user's place in the meetup.
    @ViewBuilder
    private func joinBar(_ meetup: Meetup) -> some View {
        if meetup.status != .live || meetup.isPast {
            note(meetup.status == .cancelled ? "This meetup was cancelled." : "This meetup isn't open.")
        } else if meetup.hostUID == store.myUID {
            note("This is your meetup.")
        } else {
            switch store.myState(in: meetup) {
            case .going?:
                VStack(spacing: 8) {
                    note("You're going!")
                    Button("Leave meetup") { askLeave = true }.buttonStyle(.hawayaSecondary)
                }
            case .asked?:
                VStack(spacing: 8) {
                    note("Waiting for \(meetup.hostName) to answer.")
                    Button("Take back request") { store.leave(meetup.id) }.buttonStyle(.hawayaSecondary)
                }
            case .declined?:
                note("The host couldn't give you a place this time.")
            case nil:
                Button(meetup.isFull ? "Full" : (meetup.needsApproval ? "Ask to join" : "Join")) {
                    store.join(meetup.id)
                }
                .buttonStyle(.hawayaPrimary)
                .disabled(meetup.isFull)
            }
        }
    }

    private func note(_ text: String) -> some View {
        Text(text)
            .font(.headline)
            .foregroundStyle(Color.hawayaInk)
            .frame(maxWidth: .infinity)
    }
}

#Preview {
    NavigationStack { ExploreMeetupsView() }
}
