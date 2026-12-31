//
//  FriendStore.swift
//  Hawaya · Owner: Yousif Aldoy (202404213) · Final app · Following friends
//
//  Friends follow each other with a code. Sharing is off until the user turns
//  it on. Then the app makes a secret code and saves what they booked or did
//  under it in Firebase ("friendFeeds/{code}"). Only someone who has the code
//  can open it. Turning sharing off deletes it, so the code stops working.
//

import Foundation
import Observation

/// What a user shares with friends. One document in Firebase per user.
struct FriendFeed: Codable {
    static let collection = "friendFeeds"

    /// One booked or completed activity.
    struct Item: Codable, Hashable, Identifiable {
        let id: UUID
        let title: String
        let start: Date
        let isDone: Bool
    }

    let code: String
    let uid: String
    let name: String       // first name and an initial, e.g. "Sara H."
    let items: [Item]      // soonest first
}

/// Someone the user follows.
struct Friend: Codable, Hashable, Identifiable {
    let code: String
    let name: String
    var id: String { code }
}

@Observable
final class FriendStore {
    static let shared = FriendStore()
    private init() {}

    /// The user's own code, or nil while sharing is off.
    private(set) var myCode: String?
    private(set) var following: [Friend] = []
    /// What each friend shares, by their code. A friend who stopped sharing has none.
    private(set) var feeds: [String: FriendFeed] = [:]

    /// The account the data above belongs to.
    private var loadedUID = ""

    // MARK: Loading

    func refresh() async {
        let uid = UserSession.shared.uid
        if uid != loadedUID {      // another account logged in
            myCode = nil
            following = []
            feeds = [:]
        }
        guard let mine = try? await AuthService.loadShared(FriendFeed.self, in: FriendFeed.collection, where: "uid", is: uid),
              let friends = try? await AuthService.loadList(Friend.self, field: "following", uid: uid),
              uid == UserSession.shared.uid else { return }
        loadedUID = uid
        myCode = mine.first?.code
        following = friends
        for friend in friends {
            do {
                // Nothing found means they stopped sharing, so their old feed is removed.
                feeds[friend.code] = try await AuthService.loadOne(FriendFeed.self, in: FriendFeed.collection, key: friend.code)
            } catch {
                print("Friend not updated: \(error.localizedDescription)")   // the old feed stays
            }
        }
    }

    /// Makes sure the saved list is here before changing it, so a change made
    /// with no internet can't replace it with a shorter one.
    private func checkLoaded() async throws {
        if loadedUID != UserSession.shared.uid { await refresh() }
        guard loadedUID == UserSession.shared.uid else {
            throw HawayaAuthError(message: "Check your internet connection and try again.")
        }
    }

    // MARK: Sharing my activities

    func startSharing(_ bookings: [Booking]) async throws {
        try await checkLoaded()
        guard myCode == nil else { return }
        let code = Self.makeCode()
        try await save(bookings, under: code)
        myCode = code
    }

    /// Deletes what was shared, so nobody can see it any more.
    func stopSharing() async throws {
        guard let myCode else { return }
        try await AuthService.deleteShared(in: FriendFeed.collection, key: myCode)
        self.myCode = nil
    }

    /// Updates what friends see after a booking changed. Does nothing if sharing is off.
    func update(_ bookings: [Booking]) async {
        guard let myCode, loadedUID == UserSession.shared.uid else { return }
        try? await save(bookings, under: myCode)
    }

    /// Only upcoming and completed bookings are shared, the newest 20.
    private func save(_ bookings: [Booking], under code: String) async throws {
        let items = bookings
            .filter { $0.status == .upcoming || $0.status == .completed }
            .sorted { $0.start > $1.start }
            .prefix(20)
            .map { FriendFeed.Item(id: $0.id, title: $0.activityTitle, start: $0.start, isDone: $0.status == .completed) }
        let feed = FriendFeed(code: code, uid: UserSession.shared.uid, name: ReviewOptions.myName, items: items.reversed())
        try await AuthService.saveShared(feed, in: FriendFeed.collection, key: code)
    }

    /// 8 characters, without the ones that look alike (0 and O, 1 and I).
    private static func makeCode() -> String {
        let characters = Array("ABCDEFGHJKLMNPQRSTUVWXYZ23456789")
        return String((0..<8).map { _ in characters.randomElement()! })
    }

    // MARK: Following

    func follow(code typed: String) async throws {
        try await checkLoaded()
        let code = typed.uppercased().filter { $0.isLetter || $0.isNumber }
        guard code.count == 8 else { throw HawayaAuthError(message: "A friend code has 8 letters and numbers.") }
        guard code != myCode else { throw HawayaAuthError(message: "That's your own code. Send it to a friend.") }
        guard !following.contains(where: { $0.code == code }) else {
            throw HawayaAuthError(message: "You already follow this friend.")
        }
        guard let feed = try await AuthService.loadOne(FriendFeed.self, in: FriendFeed.collection, key: code) else {
            throw HawayaAuthError(message: "No one has this code. Ask your friend to check it.")
        }
        let latest = following + [Friend(code: code, name: feed.name)]
        try await AuthService.saveList(latest, field: "following", uid: UserSession.shared.uid)
        following = latest
        feeds[code] = feed
    }

    func unfollow(_ friend: Friend) async throws {
        try await checkLoaded()
        let latest = following.filter { $0.code != friend.code }
        try await AuthService.saveList(latest, field: "following", uid: UserSession.shared.uid)
        following = latest
        feeds[friend.code] = nil
    }
}
