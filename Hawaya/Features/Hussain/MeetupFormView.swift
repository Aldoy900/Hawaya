//
//  MeetupFormView.swift
//  Hawaya · Owner: Hussain Abbass (202402527) · Sprint 4 · F6 Community meetups
//
//  The form a host fills in to create or edit a meetup. Tapping the map sets
//  the meeting point. Every field is checked, with the error shown under it,
//  before the meetup is sent to the admin.
//

import SwiftUI
import MapKit
import CoreLocation

struct MeetupFormView: View {
    /// The meetup being edited, or nil for a new one.
    let editing: Meetup?

    @Environment(\.dismiss) private var dismiss
    @State private var store = MeetupStore.shared

    @State private var title: String
    @State private var hobby: String
    @State private var about: String
    @State private var start: Date
    @State private var placeName: String
    @State private var latitude: Double?
    @State private var longitude: Double?
    @State private var maxPeople: Int
    @State private var needsApproval: Bool
    @State private var camera: MapCameraPosition

    /// Errors only show after the host tries to send the form.
    @State private var triedToSend = false
    @State private var showDone = false

    /// Starts empty for a new meetup, or filled in when editing.
    init(editing: Meetup? = nil) {
        self.editing = editing
        let nextWeek = Calendar.current.date(byAdding: .day, value: 7, to: .now) ?? .now
        _title = State(initialValue: editing?.title ?? "")
        _hobby = State(initialValue: editing?.hobby ?? SampleData.interests[0])
        _about = State(initialValue: editing?.about ?? "")
        _start = State(initialValue: editing?.start ?? nextWeek)
        _placeName = State(initialValue: editing?.placeName ?? "")
        _latitude = State(initialValue: editing?.latitude)
        _longitude = State(initialValue: editing?.longitude)
        _maxPeople = State(initialValue: editing?.maxPeople ?? 10)
        _needsApproval = State(initialValue: editing?.needsApproval ?? false)
        // The map opens on the saved pin, or on Manama.
        let center = CLLocationCoordinate2D(latitude: editing?.latitude ?? 26.2235,
                                            longitude: editing?.longitude ?? 50.5876)
        _camera = State(initialValue: .region(
            MKCoordinateRegion(center: center, latitudinalMeters: 8000, longitudinalMeters: 8000)
        ))
    }

    private var staysLive: Bool { editing?.status == .live }

    // MARK: - Checks (nil means the field is fine)

    private var titleError: String? {
        trimmed(title).count < 3 ? "Give your meetup a title of at least 3 letters." : nil
    }
    private var aboutError: String? {
        trimmed(about).count < 10 ? "Tell people what you'll do, in at least 10 letters." : nil
    }
    private var dateError: String? {
        start < .now ? "Pick a date and time in the future." : nil
    }
    private var placeError: String? {
        if trimmed(placeName).isEmpty { return "Name the meeting point, e.g. \"Main gate\"." }
        if latitude == nil { return "Tap the map to drop a pin on the meeting point." }
        return nil
    }
    private var peopleError: String? {
        let going = editing?.going.count ?? 0
        return maxPeople < going ? "\(going) people are already going, so the limit can't be lower." : nil
    }
    private var isValid: Bool {
        [titleError, aboutError, dateError, placeError, peopleError].allSatisfy { $0 == nil }
    }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Title, e.g. Friday sunrise run", text: $title)
                    errorText(titleError)
                    Picker("Hobby", selection: $hobby) {
                        ForEach(SampleData.interests, id: \.self) { Text($0) }
                    }
                    TextField("What will you do? What should people bring?", text: $about, axis: .vertical)
                        .lineLimit(3...6)
                    errorText(aboutError)
                } header: {
                    Text("About")
                }

                Section {
                    DatePicker("Date and time", selection: $start)
                    errorText(dateError)
                } header: {
                    Text("When")
                }

                Section {
                    TextField("Meeting point, e.g. Arad Fort car park", text: $placeName)
                    pinMap
                    errorText(placeError)
                } header: {
                    Text("Where")
                } footer: {
                    Text("Tap the map to move the pin.")
                }

                Section {
                    Stepper("Up to \(maxPeople) people", value: $maxPeople, in: 2...50)
                    errorText(peopleError)
                    Toggle("Approve people before they join", isOn: $needsApproval)
                } header: {
                    Text("People")
                } footer: {
                    Text(needsApproval ? "People ask to join, and you accept or decline."
                                       : "Anyone can join straight away until it's full.")
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.hawayaBackground)
            .tint(Color.hawayaTeal)
            .navigationTitle(editing == nil ? "New meetup" : "Edit meetup")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .safeAreaInset(edge: .bottom) {
                VStack(spacing: 6) {
                    if triedToSend && !isValid {
                        Label("Fix the fields marked in red.", systemImage: "exclamationmark.triangle.fill")
                            .font(.footnote)
                            .foregroundStyle(Color.hawayaError)
                    }
                    Button(staysLive ? "Save changes" : "Send for review", action: send)
                        .buttonStyle(.hawayaPrimary)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
                .background(Color.hawayaBackground)
            }
            .alert(staysLive ? "Changes saved" : "Sent for review", isPresented: $showDone) {
                Button("Done") { dismiss() }
            } message: {
                Text(staysLive
                     ? "If the time or place changed, everyone who joined will see a message."
                     : "An admin checks every meetup. You'll see the answer in your meetups.")
            }
        }
    }

    // MARK: - Pieces

    /// A map where a tap sets the meeting point.
    private var pinMap: some View {
        MapReader { proxy in
            Map(position: $camera) {
                if let latitude, let longitude {
                    Marker("Meeting point",
                           coordinate: CLLocationCoordinate2D(latitude: latitude, longitude: longitude))
                        .tint(Color.hawayaTeal)
                }
            }
            .onTapGesture { point in
                if let coordinate = proxy.convert(point, from: .local) {
                    latitude = coordinate.latitude
                    longitude = coordinate.longitude
                }
            }
        }
        .frame(height: 220)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .accessibilityLabel("Map. Tap to set the meeting point.")
    }

    @ViewBuilder
    private func errorText(_ message: String?) -> some View {
        if triedToSend, let message {
            Label(message, systemImage: "exclamationmark.circle.fill")
                .font(.footnote)
                .foregroundStyle(Color.hawayaError)
        }
    }

    private func trimmed(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // MARK: - Sending

    private func send() {
        triedToSend = true
        guard isValid, let latitude, let longitude else { return }

        if var edited = editing.flatMap({ store.meetup($0.id) }) {
            edited.title = trimmed(title)
            edited.hobby = hobby
            edited.about = trimmed(about)
            edited.start = start
            edited.placeName = trimmed(placeName)
            edited.latitude = latitude
            edited.longitude = longitude
            edited.maxPeople = maxPeople
            edited.needsApproval = needsApproval
            store.update(edited)
        } else {
            store.submit(store.newMeetup(
                title: trimmed(title), hobby: hobby, about: trimmed(about), start: start,
                placeName: trimmed(placeName), latitude: latitude, longitude: longitude,
                maxPeople: maxPeople, needsApproval: needsApproval
            ))
        }
        showDone = true
    }
}

#Preview {
    MeetupFormView()
}
