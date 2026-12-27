//
//  MeetupModels.swift
//  Hawaya · Owner: Hussain Abbass (202402527) · Sprint 4 · F6 Community meetups
//
//  The data behind meetups. A host creates a meetup, the admin reviews it in
//  Isa's queue, and explorers join it (or ask to join) once it is live.
//  MeetupStore keeps one list for everyone who uses this phone, so a host, an
//  admin and an explorer can sign in one after the other and see each other's
//  changes.
//

import Foundation
import Observation

// MARK: - People in a meetup

/// Someone who joined, or asked to join, a meetup.
struct MeetupMember: Identifiable, Hashable, Codable {
    enum State: String, Codable {
        case asked      // waiting for the host's answer
        case going
        case declined   // the host said no, or removed them
    }

    let uid: String
    let name: String
    var state: State

    var id: String { uid }
}

// MARK: - A meetup

struct Meetup: Identifiable, Hashable, Codable {
    enum Status: String, Codable {
        case pending    // waiting for the admin
        case live       // approved, explorers can join
        case rejected   // the admin said no, with a reason
        case cancelled  // the host called it off
    }

    let id: UUID
    let hostUID: String
    let hostName: String
    // What the host fills in on the form
    var title: String
    var hobby: String
    var about: String
    var start: Date
    var placeName: String
    var latitude: Double
    var longitude: Double
    var maxPeople: Int
    /// On: people ask first and the host answers. Off: people join instantly.
    var needsApproval: Bool
    // What happens to it afterwards
    var status: Status = .pending
    var rejectionReason: String?
    var members: [MeetupMember] = []

    var going: [MeetupMember] { members.filter { $0.state == .going } }
    var requests: [MeetupMember] { members.filter { $0.state == .asked } }
    var placesLeft: Int { max(maxPeople - going.count, 0) }
    var isFull: Bool { placesLeft == 0 }
    var isPast: Bool { start < .now }

    /// The icon of the matching hobby in the sample activities.
    var symbol: String {
        SampleData.activities.first { $0.hobby == hobby }?.symbol ?? "person.3.fill"
    }

    var dateText: String {
        start.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated).hour().minute())
    }
}

/// A short message for one user, e.g. "Mariam accepted your request".
struct MeetupNotice: Identifiable, Hashable, Codable {
    let id: UUID
    let uid: String
    let text: String
    let date: Date
}

// MARK: - The store

@Observable
final class MeetupStore {
    static let shared = MeetupStore()

    private(set) var meetups: [Meetup] = []
    private(set) var notices: [MeetupNotice] = []

    /// Which item in the admin's queue belongs to which meetup.
    private var queueItemIDs: [UUID: UUID] = [:]

    private static let meetupsKey = "hawaya.hussain.meetups"
    private static let noticesKey = "hawaya.hussain.meetupNotices"

    private init() {
        load()
        syncWithAdmin()
    }

    // MARK: Who is signed in

    var myUID: String {
        let uid = UserSession.shared.uid
        return uid.isEmpty ? "guest" : uid
    }

    private var myName: String {
        let name = UserSession.shared.name
        return name.isEmpty ? "Guest" : name
    }

    // MARK: Lists

    func meetup(_ id: UUID) -> Meetup? {
        meetups.first { $0.id == id }
    }

    /// Live meetups explorers can find, soonest first.
    var upcoming: [Meetup] {
        meetups.filter { $0.status == .live && !$0.isPast }.sorted { $0.start < $1.start }
    }

    /// Upcoming meetups the signed-in user joined or asked to join.
    var joinedByMe: [Meetup] {
        upcoming.filter { myState(in: $0) == .going || myState(in: $0) == .asked }
    }

    /// Meetups the signed-in user hosts.
    var hostedByMe: [Meetup] {
        meetups.filter { $0.hostUID == myUID }.sorted { $0.start < $1.start }
    }

    func myState(in meetup: Meetup) -> MeetupMember.State? {
        meetup.members.first { $0.uid == myUID }?.state
    }

    // MARK: Hosting

    /// Saves a new meetup and sends it to the admin.
    func submit(_ meetup: Meetup) {
        meetups.append(meetup)
        sendToAdmin(meetup)
        save()
    }

    /// Makes an empty meetup owned by the signed-in user, for the form to fill in.
    func newMeetup(title: String, hobby: String, about: String, start: Date, placeName: String,
                   latitude: Double, longitude: Double, maxPeople: Int, needsApproval: Bool) -> Meetup {
        Meetup(id: UUID(), hostUID: myUID, hostName: myName, title: title, hobby: hobby, about: about,
               start: start, placeName: placeName, latitude: latitude, longitude: longitude,
               maxPeople: maxPeople, needsApproval: needsApproval)
    }

    /// Saves the host's changes. A live meetup stays live and its members are
    /// told about a new time or place. A waiting or rejected one is reviewed again.
    func update(_ edited: Meetup) {
        guard let index = meetups.firstIndex(where: { $0.id == edited.id }) else { return }
        let old = meetups[index]
        meetups[index] = edited

        if old.status == .live {
            if old.start != edited.start || old.placeName != edited.placeName {
                tellMembers(of: edited, "\(edited.title) changed: now \(edited.dateText) at \(edited.placeName).")
            }
        } else {
            meetups[index].status = .pending
            meetups[index].rejectionReason = nil
            sendToAdmin(meetups[index])
        }
        save()
    }

    /// Calls the meetup off and tells everyone who joined or asked.
    func cancel(_ id: UUID) {
        guard let index = meetups.firstIndex(where: { $0.id == id }) else { return }
        meetups[index].status = .cancelled
        removeFromAdmin(id)
        tellMembers(of: meetups[index], "\(meetups[index].title) was cancelled by the host.")
        save()
    }

    /// Accepts a join request, if there is still a place.
    func accept(_ member: MeetupMember, in id: UUID) {
        guard let meetup = meetup(id), !meetup.isFull else { return }
        setState(.going, for: member.uid, in: id)
        tell(member.uid, "You're in! \(meetup.hostName) accepted your request for \(meetup.title).")
        save()
    }

    func decline(_ member: MeetupMember, in id: UUID) {
        guard let meetup = meetup(id) else { return }
        setState(.declined, for: member.uid, in: id)
        tell(member.uid, "\(meetup.hostName) couldn't accept your request for \(meetup.title).")
        save()
    }

    func remove(_ member: MeetupMember, from id: UUID) {
        guard let meetup = meetup(id) else { return }
        setState(.declined, for: member.uid, in: id)
        tell(member.uid, "The host removed you from \(meetup.title).")
        save()
    }

    // MARK: Joining

    /// Joins straight away, or sends a request if the host approves people first.
    func join(_ id: UUID) {
        guard let index = meetups.firstIndex(where: { $0.id == id }),
              meetups[index].status == .live, !meetups[index].isFull,
              myState(in: meetups[index]) == nil else { return }
        let needsApproval = meetups[index].needsApproval
        meetups[index].members.append(
            MeetupMember(uid: myUID, name: myName, state: needsApproval ? .asked : .going)
        )
        tell(meetups[index].hostUID,
             needsApproval ? "\(myName) asked to join \(meetups[index].title)."
                           : "\(myName) joined \(meetups[index].title).")
        save()
    }

    /// Leaves a meetup, or takes back a request.
    func leave(_ id: UUID) {
        guard let index = meetups.firstIndex(where: { $0.id == id }) else { return }
        meetups[index].members.removeAll { $0.uid == myUID }
        tell(meetups[index].hostUID, "\(myName) is no longer coming to \(meetups[index].title).")
        save()
    }

    // MARK: Messages inside the app

    var myNotices: [MeetupNotice] {
        notices.filter { $0.uid == myUID }.sorted { $0.date > $1.date }
    }

    func dismiss(_ notice: MeetupNotice) {
        notices.removeAll { $0.id == notice.id }
        save()
    }

    private func tell(_ uid: String, _ text: String) {
        notices.append(MeetupNotice(id: UUID(), uid: uid, text: text, date: .now))
    }

    private func tellMembers(of meetup: Meetup, _ text: String) {
        for member in meetup.members where member.state != .declined {
            tell(member.uid, text)
        }
    }

    private func setState(_ state: MeetupMember.State, for uid: String, in id: UUID) {
        guard let index = meetups.firstIndex(where: { $0.id == id }),
              let member = meetups[index].members.firstIndex(where: { $0.uid == uid }) else { return }
        meetups[index].members[member].state = state
    }

    // MARK: The admin's queue (Isa's F10)

    /// Copies the admin's decisions back to the meetups. Called whenever a
    /// meetup screen opens. The queue is empty again after the app restarts,
    /// so meetups that are still waiting are sent again.
    func syncWithAdmin() {
        for index in meetups.indices where meetups[index].status == .pending {
            let meetup = meetups[index]
            guard let itemID = queueItemIDs[meetup.id],
                  let item = AdminQueueStore.shared.items.first(where: { $0.id == itemID }) else {
                sendToAdmin(meetup)
                continue
            }
            switch item.status {
            case .pending, .hidden, .kept:   // hidden and kept are only used for reported reviews
                break
            case .approved:
                meetups[index].status = .live
                tell(meetup.hostUID, "\(meetup.title) was approved and is now live.")
            case .rejected:
                meetups[index].status = .rejected
                meetups[index].rejectionReason = item.rejectionReason
                tell(meetup.hostUID, "\(meetup.title) wasn't approved. Open it to see why and send it again.")
            }
        }
        save()
    }

    private func sendToAdmin(_ meetup: Meetup) {
        removeFromAdmin(meetup.id)
        let item = QueueItem(
            kind: .meetups,
            title: meetup.title,
            submittedBy: meetup.hostName,
            summary: "\(meetup.hobby) · \(meetup.dateText) · Max \(meetup.maxPeople) · \(meetup.placeName)",
            details: meetup.about,
            submittedAt: .now,
            checks: [
                QueueCheck(text: "Meeting point set", passed: true),
                QueueCheck(text: "Date is in the future", passed: !meetup.isPast),
                QueueCheck(text: "Max people set", passed: true),
                QueueCheck(text: "Description added", passed: true)
            ]
        )
        AdminQueueStore.shared.items.append(item)
        queueItemIDs[meetup.id] = item.id
    }

    private func removeFromAdmin(_ meetupID: UUID) {
        guard let itemID = queueItemIDs[meetupID] else { return }
        AdminQueueStore.shared.items.removeAll { $0.id == itemID }
        queueItemIDs[meetupID] = nil
    }

    // MARK: Saving

    private func save() {
        let defaults = UserDefaults.standard
        if let data = try? JSONEncoder().encode(meetups) { defaults.set(data, forKey: Self.meetupsKey) }
        if let data = try? JSONEncoder().encode(notices) { defaults.set(data, forKey: Self.noticesKey) }
    }

    private func load() {
        let defaults = UserDefaults.standard
        if let data = defaults.data(forKey: Self.noticesKey),
           let saved = try? JSONDecoder().decode([MeetupNotice].self, from: data) {
            notices = saved
        }
        if let data = defaults.data(forKey: Self.meetupsKey),
           let saved = try? JSONDecoder().decode([Meetup].self, from: data) {
            meetups = saved
        } else {
            meetups = Self.samples()
        }
        // The sample meetups happen every week, so there is always one to find.
        for index in meetups.indices where meetups[index].hostUID.hasPrefix("sample-") {
            while meetups[index].isPast {
                meetups[index].start = Calendar.current.date(byAdding: .day, value: 7, to: meetups[index].start)!
            }
        }
    }

    // MARK: Sample meetups

    private static func samples() -> [Meetup] {
        func date(_ days: Int, _ hour: Int) -> Date {
            let day = Calendar.current.date(byAdding: .day, value: days, to: .now)!
            return Calendar.current.date(bySettingHour: hour, minute: 0, second: 0, of: day)!
        }
        func people(_ names: [String]) -> [MeetupMember] {
            names.map { MeetupMember(uid: "sample-" + $0, name: $0, state: .going) }
        }
        return [
            Meetup(id: UUID(), hostUID: "sample-mariam", hostName: "Mariam Hassan",
                   title: "Morning walk at Arad Fort", hobby: "Hiking",
                   about: "An easy 4 km walk around the bay, then karak nearby. All levels are welcome.",
                   start: date(3, 7), placeName: "Arad Fort car park",
                   latitude: 26.2527, longitude: 50.6270, maxPeople: 15, needsApproval: false,
                   status: .live, members: people(["Sara", "Ahmed", "Layla"])),
            Meetup(id: UUID(), hostUID: "sample-yusuf", hostName: "Yusuf Ebrahim",
                   title: "Sketching at Bab Al Bahrain", hobby: "Painting",
                   about: "Bring a sketchbook and draw the old souq together. A small group, so I approve people first.",
                   start: date(5, 16), placeName: "Bab Al Bahrain",
                   latitude: 26.2337, longitude: 50.5756, maxPeople: 8, needsApproval: true,
                   status: .live, members: people(["Noora", "Khalid"])),
            Meetup(id: UUID(), hostUID: "sample-fatima", hostName: "Fatima Ali",
                   title: "Friendly padel doubles", hobby: "Padel",
                   about: "A relaxed doubles game for beginners. Rackets can be borrowed at the club.",
                   start: date(4, 19), placeName: "Budaiya Padel Club",
                   latitude: 26.2170, longitude: 50.4480, maxPeople: 4, needsApproval: false,
                   status: .live, members: people(["Hasan", "Reem", "Omar", "Dana"]))
        ]
    }
}
