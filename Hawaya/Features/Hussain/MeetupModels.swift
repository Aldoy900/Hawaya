//
//  MeetupModels.swift
//  Hawaya · Owner: Hussain Abbass (202402527) · Sprint 4 · F6 Community meetups
//
//  The data behind meetups. A host creates a meetup, the admin reviews it in
//  Isa's queue, and explorers join it (or ask to join) once it is live.
//  Final app: meetups and messages are shared through Firebase, so people on
//  different phones see each other's changes. A copy stays on the phone.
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
        Task { await send(meetup) }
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

        let changed = meetups[index]
        if unsent.ids.contains(changed.id) {
            Task { await send(changed) }   // it was never online, so send all of it
        } else {
            // Everything except the members, who may have changed since.
            let fields = ["title", "hobby", "about", "start", "placeName", "latitude", "longitude",
                          "maxPeople", "needsApproval", "status", "rejectionReason"]
            changeOnline(changed, fields: fields) { online in
                let members = online.members
                online = changed
                online.members = members
                return true
            }
        }
    }

    /// Calls the meetup off and tells everyone who joined or asked.
    func cancel(_ id: UUID) {
        guard let index = meetups.firstIndex(where: { $0.id == id }) else { return }
        meetups[index].status = .cancelled
        removeFromAdmin(id)
        tellMembers(of: meetups[index], "\(meetups[index].title) was cancelled by the host.")
        save()
        changeOnline(meetups[index], fields: ["status"]) { online in
            online.status = .cancelled
            return true
        }
    }

    /// Accepts a join request, if there is still a place.
    func accept(_ member: MeetupMember, in id: UUID) {
        guard let meetup = meetup(id), !meetup.isFull else { return }
        setState(.going, for: member.uid, in: id)
        save()
        changeState(.going, of: member, in: meetup,
                    message: "You're in! \(meetup.hostName) accepted your request for \(meetup.title).")
    }

    func decline(_ member: MeetupMember, in id: UUID) {
        guard let meetup = meetup(id) else { return }
        setState(.declined, for: member.uid, in: id)
        save()
        changeState(.declined, of: member, in: meetup,
                    message: "\(meetup.hostName) couldn't accept your request for \(meetup.title).")
    }

    func remove(_ member: MeetupMember, from id: UUID) {
        guard let meetup = meetup(id) else { return }
        setState(.declined, for: member.uid, in: id)
        save()
        changeState(.declined, of: member, in: meetup, message: "The host removed you from \(meetup.title).")
    }

    // MARK: Joining

    /// Joins straight away, or sends a request if the host approves people first.
    func join(_ id: UUID) {
        guard let index = meetups.firstIndex(where: { $0.id == id }),
              meetups[index].status == .live, !meetups[index].isFull,
              myState(in: meetups[index]) == nil else { return }
        let needsApproval = meetups[index].needsApproval
        let me = MeetupMember(uid: myUID, name: myName, state: needsApproval ? .asked : .going)
        meetups[index].members.append(me)
        save()
        let message = needsApproval ? "\(myName) asked to join \(meetups[index].title)."
                                    : "\(myName) joined \(meetups[index].title)."
        changeOnline(meetups[index], fields: ["members"], thenTell: message, to: meetups[index].hostUID) { online in
            // Someone else may have taken the last place, or the host cancelled.
            guard online.status == .live, !online.isFull,
                  !online.members.contains(where: { $0.uid == me.uid }) else { return false }
            online.members.append(me)
            return true
        }
    }

    /// Leaves a meetup, or takes back a request.
    func leave(_ id: UUID) {
        guard let index = meetups.firstIndex(where: { $0.id == id }) else { return }
        let me = myUID
        meetups[index].members.removeAll { $0.uid == me }
        save()
        changeOnline(meetups[index], fields: ["members"],
                     thenTell: "\(myName) is no longer coming to \(meetups[index].title).",
                     to: meetups[index].hostUID) { online in
            online.members.removeAll { $0.uid == me }
            return true
        }
    }

    // MARK: Messages inside the app

    var myNotices: [MeetupNotice] {
        notices.filter { $0.uid == myUID }.sorted { $0.date > $1.date }
    }

    func dismiss(_ notice: MeetupNotice) {
        notices.removeAll { $0.id == notice.id }
        save()
        Task { try? await AuthService.deleteShared(in: Self.noticesCollection, id: notice.id) }
    }

    /// Leaves a message for someone. They see it on their own phone too.
    private func tell(_ uid: String, _ text: String) {
        let notice = MeetupNotice(id: UUID(), uid: uid, text: text, date: .now)
        notices.append(notice)
        save()
        guard !Self.isSample(uid) else { return }
        Task { try? await AuthService.saveShared(notice, in: Self.noticesCollection, id: notice.id) }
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

    // MARK: Firebase

    private static let collection = "meetups"
    private static let noticesCollection = "notices"
    private let unsent = UnsentChanges(key: "hawaya.hussain.unsentMeetups")

    /// The sample hosts aren't real accounts, so nobody reads their messages.
    private static func isSample(_ uid: String) -> Bool { uid.hasPrefix("sample-") }

    /// Saves the user's new meetup online. If it fails, `refresh` tries again.
    private func send(_ meetup: Meetup) async {
        unsent.ids.insert(meetup.id)
        do {
            try await AuthService.saveShared(meetup, in: Self.collection, id: meetup.id)
            unsent.ids.remove(meetup.id)
        } catch {
            print("Meetup not sent yet: \(error.localizedDescription)")
        }
    }

    /// Makes the same change to the online copy, then leaves a message for
    /// someone. If it isn't possible, the newest version is loaded back and
    /// the user is told.
    private func changeOnline(_ meetup: Meetup, fields: [String], thenTell message: String? = nil,
                              to receiver: String = "", change: @escaping (inout Meetup) -> Bool) {
        let isOnline = ActivityStore.shared.isOnline || !Self.isSample(meetup.hostUID)
        guard isOnline, AuthService.isFirebaseOn else {
            if let message { tell(receiver, message) }
            return
        }
        let uid = myUID
        Task {
            do {
                try await AuthService.changeShared(Meetup.self, in: Self.collection, id: meetup.id,
                                                   fields: fields, change: change)
                if let message { tell(receiver, message) }
            } catch {
                await refresh()
                notices.append(MeetupNotice(id: UUID(), uid: uid, text: "\(meetup.title) wasn't changed. \(error.localizedDescription)", date: .now))
                save()
            }
        }
    }

    /// The host's answer to one person, saved online with a message for them.
    private func changeState(_ state: MeetupMember.State, of member: MeetupMember, in meetup: Meetup, message: String) {
        changeOnline(meetup, fields: ["members"], thenTell: message, to: member.uid) { online in
            guard let index = online.members.firstIndex(where: { $0.uid == member.uid }),
                  state != .going || !online.isFull else { return false }
            online.members[index].state = state
            return true
        }
    }

    /// Loads the live meetups and the user's own from Firebase (the admin gets
    /// all of them), and the user's messages. With no internet nothing changes.
    func refresh() async {
        let uid = myUID
        for meetup in meetups where meetup.hostUID == uid && unsent.ids.contains(meetup.id) {
            await send(meetup)
        }
        guard let online = try? await loadOnline(for: uid), uid == myUID else { return }
        // Keep anything still waiting to be sent, and the samples if they aren't in Firebase.
        let waiting = unsent.ids
        let hasStarterData = ActivityStore.shared.isOnline
        let kept = meetups.filter { waiting.contains($0.id) || (Self.isSample($0.hostUID) && !hasStarterData) }
        meetups = kept + online.filter { !waiting.contains($0.id) }
        repeatWeekly()

        if let messages = try? await AuthService.loadShared(MeetupNotice.self, in: Self.noticesCollection, where: "uid", is: uid),
           uid == myUID {
            notices = messages
        }
        syncWithAdmin()
    }

    private func loadOnline(for uid: String) async throws -> [Meetup] {
        if UserSession.shared.role == .admin {
            return try await AuthService.loadShared(Meetup.self, in: Self.collection)
        }
        let live = try await AuthService.loadShared(Meetup.self, in: Self.collection,
                                                    where: "status", is: Meetup.Status.live.rawValue)
        let mine = try await AuthService.loadShared(Meetup.self, in: Self.collection, where: "hostUID", is: uid)
        return mine + live.filter { $0.hostUID != uid }
    }

    // MARK: The admin's queue (Isa's F10)

    /// Copies the admin's decisions back to the meetups. Called after every
    /// decision and whenever a meetup screen opens. The queue is empty again
    /// after the app restarts, so meetups that are still waiting are sent again.
    func syncWithAdmin() {
        // Decided on another phone, or cancelled: it doesn't wait here any more.
        for id in queueItemIDs.keys where meetup(id)?.status != .pending { removeFromAdmin(id) }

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
                queueItemIDs[meetup.id] = nil
                shareDecision(on: meetups[index], message: "\(meetup.title) was approved and is now live.")
            case .rejected:
                meetups[index].status = .rejected
                meetups[index].rejectionReason = item.rejectionReason
                queueItemIDs[meetup.id] = nil
                shareDecision(on: meetups[index],
                              message: "\(meetup.title) wasn't approved. Open it to see why and send it again.")
            }
        }
        save()
    }

    /// Saves the admin's decision online and tells the host.
    private func shareDecision(on meetup: Meetup, message: String) {
        changeOnline(meetup, fields: ["status", "rejectionReason"], thenTell: message, to: meetup.hostUID) { online in
            guard online.status == .pending else { return false }
            online.status = meetup.status
            online.rejectionReason = meetup.rejectionReason
            return true
        }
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
        repeatWeekly()
    }

    /// The sample meetups happen every week, so there is always one to find.
    private func repeatWeekly() {
        for index in meetups.indices where StarterData.isMeetup(meetups[index].id) {
            while meetups[index].isPast {
                meetups[index].start = Calendar.current.date(byAdding: .day, value: 7, to: meetups[index].start)!
            }
        }
    }

    // MARK: Sample meetups

    static func samples() -> [Meetup] {
        func date(_ days: Int, _ hour: Int) -> Date {
            let day = Calendar.current.date(byAdding: .day, value: days, to: .now)!
            return Calendar.current.date(bySettingHour: hour, minute: 0, second: 0, of: day)!
        }
        func people(_ names: [String]) -> [MeetupMember] {
            names.map { MeetupMember(uid: "sample-" + $0, name: $0, state: .going) }
        }
        return [
            Meetup(id: StarterData.id(.meetup, 0), hostUID: "sample-mariam", hostName: "Mariam Hassan",
                   title: "Morning walk at Arad Fort", hobby: "Hiking",
                   about: "An easy 4 km walk around the bay, then karak nearby. All levels are welcome.",
                   start: date(3, 7), placeName: "Arad Fort car park",
                   latitude: 26.2527, longitude: 50.6270, maxPeople: 15, needsApproval: false,
                   status: .live, members: people(["Sara", "Ahmed", "Layla"])),
            Meetup(id: StarterData.id(.meetup, 1), hostUID: "sample-yusuf", hostName: "Yusuf Ebrahim",
                   title: "Sketching at Bab Al Bahrain", hobby: "Painting",
                   about: "Bring a sketchbook and draw the old souq together. A small group, so I approve people first.",
                   start: date(5, 16), placeName: "Bab Al Bahrain",
                   latitude: 26.2337, longitude: 50.5756, maxPeople: 8, needsApproval: true,
                   status: .live, members: people(["Noora", "Khalid"])),
            Meetup(id: StarterData.id(.meetup, 2), hostUID: "sample-fatima", hostName: "Fatima Ali",
                   title: "Friendly padel doubles", hobby: "Padel",
                   about: "A relaxed doubles game for beginners. Rackets can be borrowed at the club.",
                   start: date(4, 19), placeName: "Budaiya Padel Club",
                   latitude: 26.2170, longitude: 50.4480, maxPeople: 4, needsApproval: false,
                   status: .live, members: people(["Hasan", "Reem", "Omar", "Dana"]))
        ]
    }
}
