//
//  AuthService.swift
//  Hawaya · Owner: Yousif Aldoy (202404213) · Sprint 3, updated Sprint 4 · Feature F1
//
//  The only file that talks to Firebase.
//  - Firebase Authentication: create account, log in, reset password,
//    send and check the email verification link.
//  - Cloud Firestore: each user in "users/{uid}", and each provider's business
//    details in "vendors/{uid}" with a status a supervisor changes:
//    pending → approved or rejected. Final app: each booking in "bookings/{id}",
//    so the provider sees who booked, and suspensions on the user's record.
//    Listings, meetups and meetup messages have their own collections too.
//
//  Until the Firebase package and GoogleService-Info.plist are added in Xcode,
//  `isFirebaseOn` is false and the app keeps working in local mode (data saved
//  on the phone), so nobody's build breaks.
//

import Foundation

#if canImport(FirebaseCore) && canImport(FirebaseAuth) && canImport(FirebaseFirestore)
import FirebaseCore
import FirebaseAuth
import FirebaseFirestore
#endif

/// The signed-in account.
struct AuthAccount {
    let uid: String
    let email: String
    let isEmailVerified: Bool
}

/// What is saved about a user in Firestore.
struct StoredProfile {
    var name: String
    var role: UserRole
    var interests: [String]
    var governorate: String
    var saved: [String] = []      // titles of the activities the user tapped the heart on
    // Set by an admin (F10). Loaded here, but never changed by `saveProfile`.
    var suspendedUntil: Date? = nil
    var suspendReason: String = ""
}

/// One account in the admin's Users tab (F10).
struct UserRecord: Identifiable {
    let uid: String
    let name: String
    let email: String
    let role: UserRole
    let suspendedUntil: Date?
    let suspendReason: String
    var id: String { uid }
    var isSuspended: Bool { (suspendedUntil ?? .distantPast) > .now }
}

/// The part of a booking the provider sees (F9): who is coming, and when.
struct BookingRecord: Identifiable, Codable {
    enum Status: String, Codable { case booked, checkedIn, cancelled }

    let id: String
    let uid: String
    let userName: String
    let activityTitle: String
    let provider: String
    let start: Date
    let people: Int
    let status: Status
    /// Set only when the provider cancelled the session, so the explorer can be told.
    var cancelReason: String? = nil
}

/// One provider waiting for (or already given) a supervisor's decision.
struct VendorRecord: Identifiable, Codable {
    let uid: String
    var email: String
    var emailVerified: Bool
    var details: VendorDetails
    var id: String { uid }
}

/// A message the screens can show directly in the form.
struct HawayaAuthError: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}

enum AuthService {
    /// True once FirebaseApp.configure() has run with a real GoogleService-Info.plist.
    private(set) static var isFirebaseOn = false

    /// Local mode only: logging in with this email opens the supervisor screens.
    static let localSupervisorEmail = "admin@hawaya.bh"

    /// Called once when the app starts (HawayaApp.init).
    static func configure() {
        #if canImport(FirebaseCore) && canImport(FirebaseAuth) && canImport(FirebaseFirestore)
        guard Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist") != nil else {
            print("Hawaya: GoogleService-Info.plist not found, running in local mode.")
            return
        }
        if FirebaseApp.app() == nil { FirebaseApp.configure() }
        // Keep Firestore's cache in memory: its on-disk database (LevelDB) crashed
        // the app on the Simulator when it could not be opened.
        let settings = FirestoreSettings()
        settings.cacheSettings = MemoryCacheSettings()
        Firestore.firestore().settings = settings
        isFirebaseOn = true
        #endif
    }

    // MARK: Accounts

    static func createAccount(email: String, password: String, name: String) async throws -> AuthAccount {
        #if canImport(FirebaseCore) && canImport(FirebaseAuth) && canImport(FirebaseFirestore)
        if isFirebaseOn {
            do {
                let result = try await Auth.auth().createUser(withEmail: email, password: password)
                let change = result.user.createProfileChangeRequest()
                change.displayName = name
                try await change.commitChanges()
                return account(from: result.user)
            } catch {
                throw friendly(error)
            }
        }
        #endif
        return localAccount(email: email)
    }

    static func logIn(email: String, password: String) async throws -> AuthAccount {
        #if canImport(FirebaseCore) && canImport(FirebaseAuth) && canImport(FirebaseFirestore)
        if isFirebaseOn {
            do {
                let result = try await Auth.auth().signIn(withEmail: email, password: password)
                return account(from: result.user)
            } catch {
                throw friendly(error)
            }
        }
        #endif
        return localAccount(email: email)
    }

    static func sendPasswordReset(email: String) async throws {
        #if canImport(FirebaseCore) && canImport(FirebaseAuth) && canImport(FirebaseFirestore)
        if isFirebaseOn {
            do { try await Auth.auth().sendPasswordReset(withEmail: email) } catch { throw friendly(error) }
            return
        }
        #endif
        throw HawayaAuthError(message: "Password reset needs Firebase, which is not set up yet.")
    }

    static func logOut() {
        #if canImport(FirebaseCore) && canImport(FirebaseAuth) && canImport(FirebaseFirestore)
        if isFirebaseOn { try? Auth.auth().signOut() }
        #endif
    }

    // MARK: Account settings (Sprint 4)

    /// Changes the password. Firebase asks for the current password first,
    /// so a stranger holding an unlocked phone can't change it.
    static func changePassword(email: String, current: String, new: String) async throws {
        #if canImport(FirebaseCore) && canImport(FirebaseAuth) && canImport(FirebaseFirestore)
        if isFirebaseOn {
            guard let user = Auth.auth().currentUser else { throw HawayaAuthError(message: "Please log in again.") }
            do {
                let credential = EmailAuthProvider.credential(withEmail: email, password: current)
                try await user.reauthenticate(with: credential)
                try await user.updatePassword(to: new)
            } catch {
                throw friendly(error)
            }
            return
        }
        #endif
        throw HawayaAuthError(message: "Changing the password needs Firebase, which is not set up yet.")
    }

    /// Deletes the account for good: the user's Firestore data first, then the login itself.
    static func deleteAccount(uid: String, email: String, password: String) async throws {
        #if canImport(FirebaseCore) && canImport(FirebaseAuth) && canImport(FirebaseFirestore)
        if isFirebaseOn {
            guard let user = Auth.auth().currentUser else { throw HawayaAuthError(message: "Please log in again.") }
            do {
                let credential = EmailAuthProvider.credential(withEmail: email, password: password)
                try await user.reauthenticate(with: credential)
                let db = Firestore.firestore()
                // What they shared with other people goes too.
                let shared = [("bookings", "uid"), ("listings", "ownerUID"), ("meetups", "hostUID"), ("notices", "uid"),
                              ("reviews", "uid"), ("reports", "reporterUID"), ("friendFeeds", "uid")]
                for (collection, field) in shared {
                    let mine = try? await db.collection(collection).whereField(field, isEqualTo: uid).getDocuments()
                    for document in mine?.documents ?? [] {
                        if collection == "bookings" {   // its places first, see firestore.rules
                            try? await db.collection("places").document(document.documentID).delete()
                        }
                        try? await document.reference.delete()
                    }
                }
                try await userDocument(uid, in: "users").delete()
                try await userDocument(uid, in: "vendors").delete()
                try await user.delete()
            } catch {
                throw friendly(error)
            }
            return
        }
        #endif
        LocalStore.remove(uid)
    }

    // MARK: Email verification (providers)

    /// Emails the verification link to the signed-in user.
    static func sendVerificationEmail() async throws {
        #if canImport(FirebaseCore) && canImport(FirebaseAuth) && canImport(FirebaseFirestore)
        if isFirebaseOn {
            guard let user = Auth.auth().currentUser else { throw HawayaAuthError(message: "Please log in again.") }
            do { try await user.sendEmailVerification() } catch { throw friendly(error) }
        }
        #endif
    }

    /// Asks Firebase again whether the link in the email has been tapped.
    /// The status stays "pending": only a supervisor can approve.
    static func checkEmailVerified(uid: String) async throws -> Bool {
        #if canImport(FirebaseCore) && canImport(FirebaseAuth) && canImport(FirebaseFirestore)
        if isFirebaseOn {
            guard let user = Auth.auth().currentUser else { throw HawayaAuthError(message: "Please log in again.") }
            do { try await user.reload() } catch { throw friendly(error) }
            let verified = Auth.auth().currentUser?.isEmailVerified ?? false
            if verified {
                try? await userDocument(uid, in: "vendors")
                    .setData(["emailVerified": true], merge: true)
            }
            return verified
        }
        #endif
        return LocalStore.vendors[uid]?.emailVerified ?? false
    }

    /// Local mode only: there is no real email to check, so mark it as verified.
    static func markEmailVerifiedLocally(uid: String) {
        LocalStore.update(uid) { $0.emailVerified = true }
    }

    // MARK: Users (Firestore)

    static func saveProfile(uid: String, email: String, profile: StoredProfile) async throws {
        #if canImport(FirebaseCore) && canImport(FirebaseAuth) && canImport(FirebaseFirestore)
        if isFirebaseOn {
            let data: [String: Any] = [
                "name": profile.name,
                "email": email,
                "role": profile.role.rawValue,
                "interests": profile.interests,
                "governorate": profile.governorate,
                "saved": profile.saved,
                "updatedAt": FieldValue.serverTimestamp()
            ]
            do {
                try await userDocument(uid, in: "users").setData(data, merge: true)
            } catch {
                throw friendly(error)
            }
        }
        #endif
    }

    /// The saved profile, or nil if there is none. If it can't be read (no
    /// internet) this throws, so nobody is mistaken for a new user.
    static func loadProfile(uid: String) async throws -> StoredProfile? {
        #if canImport(FirebaseCore) && canImport(FirebaseAuth) && canImport(FirebaseFirestore)
        if isFirebaseOn {
            let data: [String: Any]?
            do {
                data = try await userDocument(uid, in: "users").getDocument().data()
            } catch {
                throw friendly(error)
            }
            guard let data else { return nil }
            return StoredProfile(
                name: data["name"] as? String ?? "",
                role: UserRole(rawValue: data["role"] as? String ?? "") ?? .explorer,
                interests: data["interests"] as? [String] ?? [],
                governorate: data["governorate"] as? String ?? "Capital",
                saved: data["saved"] as? [String] ?? [],
                suspendedUntil: (data["suspendedUntil"] as? Timestamp)?.dateValue(),
                suspendReason: data["suspendReason"] as? String ?? ""
            )
        }
        #endif
        return nil
    }

    // MARK: Users tab (admin, F10)

    /// For the admin: every account, sorted by name.
    static func allUsers() async throws -> [UserRecord] {
        #if canImport(FirebaseCore) && canImport(FirebaseAuth) && canImport(FirebaseFirestore)
        if isFirebaseOn {
            do {
                let snapshot = try await Firestore.firestore().collection("users").getDocuments()
                return snapshot.documents.map { document in
                    let data = document.data()
                    return UserRecord(uid: document.documentID,
                                      name: data["name"] as? String ?? "",
                                      email: data["email"] as? String ?? "",
                                      role: UserRole(rawValue: data["role"] as? String ?? "") ?? .explorer,
                                      suspendedUntil: (data["suspendedUntil"] as? Timestamp)?.dateValue(),
                                      suspendReason: data["suspendReason"] as? String ?? "")
                }
                .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
            } catch {
                throw friendly(error)
            }
        }
        #endif
        throw HawayaAuthError(message: "The users list needs Firebase, which is not set up yet.")
    }

    /// For the admin: suspends a user until a date, or lifts it if `end` is nil.
    static func setSuspension(uid: String, until end: Date?, reason: String) async throws {
        #if canImport(FirebaseCore) && canImport(FirebaseAuth) && canImport(FirebaseFirestore)
        if isFirebaseOn {
            var data: [String: Any] = ["suspendedUntil": FieldValue.delete(), "suspendReason": FieldValue.delete()]
            if let end { data = ["suspendedUntil": Timestamp(date: end), "suspendReason": reason] }
            do {
                try await userDocument(uid, in: "users").updateData(data)
            } catch {
                throw friendly(error)
            }
            return
        }
        #endif
        throw HawayaAuthError(message: "Suspending a user needs Firebase, which is not set up yet.")
    }

    // MARK: Bookings providers can see (F5, F9)

    /// Saves a new, changed or cancelled booking for its provider.
    static func shareBooking(_ booking: BookingRecord) async throws {
        #if canImport(FirebaseCore) && canImport(FirebaseAuth) && canImport(FirebaseFirestore)
        if isFirebaseOn {
            let data: [String: Any] = [
                "uid": booking.uid,
                "userName": booking.userName,
                "activityTitle": booking.activityTitle,
                "provider": booking.provider,
                "start": Timestamp(date: booking.start),
                "people": booking.people,
                "status": booking.status.rawValue
            ]
            do {
                try await Firestore.firestore().collection("bookings").document(booking.id).setData(data)
            } catch {
                throw friendly(error)
            }
            return
        }
        #endif
        LocalStore.save(booking)
    }

    /// For a provider: every booking of their activities.
    static func bookings(forProvider provider: String) async throws -> [BookingRecord] {
        try await findBookings(where: "provider", is: provider) { $0.provider == provider }
    }

    /// For an explorer: the online copies of their own bookings.
    static func bookings(ofUser uid: String) async throws -> [BookingRecord] {
        try await findBookings(where: "uid", is: uid) { $0.uid == uid }
    }

    /// For the admin's Stats tab: every booking in the app.
    static func allBookings() async throws -> [BookingRecord] {
        try await findBookings(where: nil, is: "") { _ in true }
    }

    /// For a provider: cancels someone's booking because the session is off.
    static func cancelAsProvider(_ booking: BookingRecord, reason: String) async throws {
        #if canImport(FirebaseCore) && canImport(FirebaseAuth) && canImport(FirebaseFirestore)
        if isFirebaseOn {
            let data: [String: Any] = ["status": BookingRecord.Status.cancelled.rawValue, "cancelReason": reason]
            do {
                try await Firestore.firestore().collection("bookings").document(booking.id).updateData(data)
            } catch {
                throw friendly(error)
            }
            // Its places are free again. If this fails, the session is gone anyway.
            try? await Firestore.firestore().collection("places").document(booking.id).delete()
            return
        }
        #endif
        LocalStore.save(BookingRecord(id: booking.id, uid: booking.uid, userName: booking.userName,
                                      activityTitle: booking.activityTitle, provider: booking.provider,
                                      start: booking.start, people: booking.people,
                                      status: .cancelled, cancelReason: reason))
    }

    /// For a provider: this person came to the session.
    static func checkInAsProvider(_ booking: BookingRecord) async throws {
        #if canImport(FirebaseCore) && canImport(FirebaseAuth) && canImport(FirebaseFirestore)
        if isFirebaseOn {
            do {
                try await Firestore.firestore().collection("bookings").document(booking.id)
                    .updateData(["status": BookingRecord.Status.checkedIn.rawValue])
            } catch {
                throw friendly(error)
            }
            return
        }
        #endif
        LocalStore.save(BookingRecord(id: booking.id, uid: booking.uid, userName: booking.userName,
                                      activityTitle: booking.activityTitle, provider: booking.provider,
                                      start: booking.start, people: booking.people, status: .checkedIn))
    }

    /// Bookings where one field has this value, or all of them if `field` is nil.
    /// `matches` does the same check in local mode.
    private static func findBookings(where field: String?, is value: String,
                                     matches: (BookingRecord) -> Bool) async throws -> [BookingRecord] {
        #if canImport(FirebaseCore) && canImport(FirebaseAuth) && canImport(FirebaseFirestore)
        if isFirebaseOn {
            do {
                var query: Query = Firestore.firestore().collection("bookings")
                if let field { query = query.whereField(field, isEqualTo: value) }
                let snapshot = try await query.getDocuments()
                return snapshot.documents.compactMap { bookingRecord(id: $0.documentID, from: $0.data()) }
            } catch {
                throw friendly(error)
            }
        }
        #endif
        return LocalStore.bookings.values.filter(matches)
    }

    // MARK: Things everyone shares (listings F9, meetups and messages F6, reviews and reports F8, friends F2)

    /// Saves one item as a document, replacing the older copy.
    static func saveShared<Item: Encodable>(_ item: Item, in collection: String, id: UUID) async throws {
        try await saveShared(item, in: collection, key: id.uuidString)
    }

    /// The same, for a document whose name isn't a UUID, like a friend code.
    static func saveShared<Item: Encodable>(_ item: Item, in collection: String, key: String) async throws {
        #if canImport(FirebaseCore) && canImport(FirebaseAuth) && canImport(FirebaseFirestore)
        if isFirebaseOn {
            do {
                let data = try Firestore.Encoder().encode(item)
                try await Firestore.firestore().collection(collection).document(key).setData(data)
            } catch {
                throw friendly(error)
            }
            return
        }
        #endif
        throw HawayaAuthError(message: "Firebase is not set up yet.")
    }

    // MARK: Places in a session (F5)

    /// Saves the places a booking takes, with the time on Firebase's clock. That
    /// time decides who was first. The booking has to be saved before this.
    static func savePlaces(_ places: PlaceRecord) async throws {
        #if canImport(FirebaseCore) && canImport(FirebaseAuth) && canImport(FirebaseFirestore)
        if isFirebaseOn {
            do {
                var data = try Firestore.Encoder().encode(places)
                data["savedAt"] = FieldValue.serverTimestamp()
                try await Firestore.firestore().collection(PlaceRecord.collection)
                    .document(places.id.uuidString).setData(data)
            } catch {
                throw friendly(error)
            }
        }
        #endif
    }

    /// Every place booked in one activity, always from the server, never from an
    /// older copy on the phone. Empty in local mode, where nobody else can book.
    static func loadPlaces(of activityKey: String) async throws -> [PlaceRecord] {
        #if canImport(FirebaseCore) && canImport(FirebaseAuth) && canImport(FirebaseFirestore)
        if isFirebaseOn {
            do {
                let snapshot = try await Firestore.firestore().collection(PlaceRecord.collection)
                    .whereField("activity", isEqualTo: activityKey).getDocuments(source: .server)
                // `.estimate`: a save that is still on its way counts as saved now, not as first.
                return snapshot.documents.compactMap {
                    try? Firestore.Decoder().decode(PlaceRecord.self, from: $0.data(with: .estimate))
                }
            } catch {
                throw friendly(error)
            }
        }
        #endif
        return []
    }

    /// Loads the items where one field has this value, or all of them if `field` is nil.
    static func loadShared<Item: Decodable>(_ type: Item.Type, in collection: String,
                                            where field: String? = nil, is value: String = "") async throws -> [Item] {
        #if canImport(FirebaseCore) && canImport(FirebaseAuth) && canImport(FirebaseFirestore)
        if isFirebaseOn {
            do {
                var query: Query = Firestore.firestore().collection(collection)
                if let field { query = query.whereField(field, isEqualTo: value) }
                let snapshot = try await query.getDocuments()
                return snapshot.documents.compactMap { try? Firestore.Decoder().decode(Item.self, from: $0.data()) }
            } catch {
                throw friendly(error)
            }
        }
        #endif
        throw HawayaAuthError(message: "Firebase is not set up yet.")
    }

    /// Loads one document by its name. Nil if there isn't one.
    static func loadOne<Item: Decodable>(_ type: Item.Type, in collection: String, key: String) async throws -> Item? {
        #if canImport(FirebaseCore) && canImport(FirebaseAuth) && canImport(FirebaseFirestore)
        if isFirebaseOn {
            do {
                let document = try await Firestore.firestore().collection(collection).document(key).getDocument()
                guard let data = document.data() else { return nil }
                return try Firestore.Decoder().decode(Item.self, from: data)
            } catch {
                throw friendly(error)
            }
        }
        #endif
        throw HawayaAuthError(message: "Firebase is not set up yet.")
    }

    /// Reads the newest copy, changes it, and saves only the named fields, so
    /// two people's changes don't overwrite each other. `change` returns false
    /// if it isn't possible any more, for example because a meetup is full.
    static func changeShared<Item: Codable>(_ type: Item.Type, in collection: String, id: UUID, fields: [String],
                                            change: (inout Item) -> Bool) async throws {
        #if canImport(FirebaseCore) && canImport(FirebaseAuth) && canImport(FirebaseFirestore)
        if isFirebaseOn {
            var isPossible = false
            do {
                let document = Firestore.firestore().collection(collection).document(id.uuidString)
                if let saved = try await document.getDocument().data() {
                    var item = try Firestore.Decoder().decode(Item.self, from: saved)
                    isPossible = change(&item)
                    if isPossible {
                        let encoded = try Firestore.Encoder().encode(item)
                        var data: [String: Any] = [:]
                        // A field that became nil is removed.
                        for field in fields { data[field] = encoded[field] ?? FieldValue.delete() }
                        try await document.updateData(data)
                    }
                }
            } catch {
                throw friendly(error)
            }
            if !isPossible { throw HawayaAuthError(message: "This isn't possible any more.") }
            return
        }
        #endif
        throw HawayaAuthError(message: "Firebase is not set up yet.")
    }

    static func deleteShared(in collection: String, id: UUID) async throws {
        try await deleteShared(in: collection, key: id.uuidString)
    }

    static func deleteShared(in collection: String, key: String) async throws {
        #if canImport(FirebaseCore) && canImport(FirebaseAuth) && canImport(FirebaseFirestore)
        if isFirebaseOn {
            do {
                try await Firestore.firestore().collection(collection).document(key).delete()
            } catch {
                throw friendly(error)
            }
            return
        }
        #endif
        throw HawayaAuthError(message: "Firebase is not set up yet.")
    }

    // MARK: Lists kept with the user (hobby log and reviews, F7 and F8)

    /// Saves a list, such as the user's reviews, as one field of "users/{uid}".
    static func saveList<Item: Encodable>(_ items: [Item], field: String, uid: String) async throws {
        #if canImport(FirebaseCore) && canImport(FirebaseAuth) && canImport(FirebaseFirestore)
        guard isFirebaseOn, !uid.isEmpty else { return }
        let data = try Firestore.Encoder().encode([field: items])
        try await userDocument(uid, in: "users").setData(data, merge: true)
        #endif
    }

    /// Loads a list saved with `saveList`. Empty if nothing was saved yet;
    /// throws if Firebase can't be reached or isn't set up.
    static func loadList<Item: Decodable>(_ type: Item.Type, field: String, uid: String) async throws -> [Item] {
        #if canImport(FirebaseCore) && canImport(FirebaseAuth) && canImport(FirebaseFirestore)
        if isFirebaseOn, !uid.isEmpty {
            let document = try await userDocument(uid, in: "users").getDocument()
            guard let value = document.data()?[field] else { return [] }
            return try Firestore.Decoder().decode([String: [Item]].self, from: [field: value])[field] ?? []
        }
        #endif
        throw HawayaAuthError(message: "Firebase is not set up yet.")
    }

    // MARK: Vendors (Firestore)

    /// Saves (or re-sends) the business details. The status always goes back to "pending".
    static func saveVendor(uid: String, email: String, details: VendorDetails) async throws {
        var details = details
        details.status = .pending
        details.reviewNote = ""
        #if canImport(FirebaseCore) && canImport(FirebaseAuth) && canImport(FirebaseFirestore)
        if isFirebaseOn {
            var data = firestoreData(details)
            data["email"] = email
            data["submittedAt"] = FieldValue.serverTimestamp()
            do {
                try await userDocument(uid, in: "vendors").setData(data, merge: true)
            } catch {
                throw friendly(error)
            }
            return
        }
        #endif
        let verified = LocalStore.vendors[uid]?.emailVerified ?? false
        LocalStore.save(VendorRecord(uid: uid, email: email, emailVerified: verified, details: details))
    }

    static func loadVendor(uid: String) async throws -> VendorDetails? {
        #if canImport(FirebaseCore) && canImport(FirebaseAuth) && canImport(FirebaseFirestore)
        if isFirebaseOn {
            do {
                let data = try await userDocument(uid, in: "vendors").getDocument().data()
                return data.flatMap { vendorDetails(from: $0) }
            } catch {
                throw friendly(error)
            }
        }
        #endif
        return LocalStore.vendors[uid]?.details
    }

    /// For the supervisor: every provider still waiting for a decision, oldest first.
    static func pendingVendors() async throws -> [VendorRecord] {
        #if canImport(FirebaseCore) && canImport(FirebaseAuth) && canImport(FirebaseFirestore)
        if isFirebaseOn {
            do {
                let snapshot = try await Firestore.firestore().collection("vendors")
                    .whereField("status", isEqualTo: VendorStatus.pending.rawValue)
                    .getDocuments()
                return snapshot.documents.compactMap { document in
                    let data = document.data()
                    guard let details = vendorDetails(from: data) else { return nil }
                    return VendorRecord(uid: document.documentID,
                                        email: data["email"] as? String ?? "",
                                        emailVerified: data["emailVerified"] as? Bool ?? false,
                                        details: details)
                }
            } catch {
                throw friendly(error)
            }
        }
        #endif
        return LocalStore.vendors.values
            .filter { $0.details.status == .pending }
            .sorted { $0.details.businessName < $1.details.businessName }
    }

    /// For the supervisor: approve or reject a provider, with a note they will see.
    static func setVendorStatus(uid: String, status: VendorStatus, note: String) async throws {
        #if canImport(FirebaseCore) && canImport(FirebaseAuth) && canImport(FirebaseFirestore)
        if isFirebaseOn {
            let data: [String: Any] = [
                "status": status.rawValue,
                "reviewNote": note,
                "reviewedBy": Auth.auth().currentUser?.email ?? "",
                "reviewedAt": FieldValue.serverTimestamp()
            ]
            do {
                try await userDocument(uid, in: "vendors").setData(data, merge: true)
            } catch {
                throw friendly(error)
            }
            return
        }
        #endif
        LocalStore.update(uid) {
            $0.details.status = status
            $0.details.reviewNote = note
        }
    }

    // MARK: Helpers

    /// Local mode: any email and password work, like in Sprint 2.
    private static func localAccount(email: String) -> AuthAccount {
        AuthAccount(uid: "local-" + email.lowercased(), email: email, isEmailVerified: false)
    }

    private static func vendorDetails(from data: [String: Any]) -> VendorDetails? {
        guard let name = data["businessName"] as? String else { return nil }
        return VendorDetails(
            businessName: name,
            crNumber: data["crNumber"] as? String ?? "",
            phone: data["phone"] as? String ?? "",
            category: data["category"] as? String ?? "",
            governorate: data["governorate"] as? String ?? "Capital",
            about: data["about"] as? String ?? "",
            status: VendorStatus(rawValue: data["status"] as? String ?? "") ?? .pending,
            reviewNote: data["reviewNote"] as? String ?? ""
        )
    }

    private static func firestoreData(_ details: VendorDetails) -> [String: Any] {
        [
            "businessName": details.businessName,
            "crNumber": details.crNumber,
            "phone": details.phone,
            "category": details.category,
            "governorate": details.governorate,
            "about": details.about,
            "status": details.status.rawValue,
            "reviewNote": details.reviewNote
        ]
    }

    #if canImport(FirebaseCore) && canImport(FirebaseAuth) && canImport(FirebaseFirestore)
    /// One user's document. Firestore crashes the app if the id is empty (nobody
    /// is logged in), so this throws an error instead.
    private static func userDocument(_ uid: String, in collection: String) throws -> DocumentReference {
        guard !uid.isEmpty else { throw HawayaAuthError(message: "Please log in again.") }
        return Firestore.firestore().collection(collection).document(uid)
    }

    private static func account(from user: User) -> AuthAccount {
        AuthAccount(uid: user.uid, email: user.email ?? "", isEmailVerified: user.isEmailVerified)
    }

    private static func bookingRecord(id: String, from data: [String: Any]) -> BookingRecord? {
        guard let start = (data["start"] as? Timestamp)?.dateValue() else { return nil }
        return BookingRecord(id: id,
                             uid: data["uid"] as? String ?? "",
                             userName: data["userName"] as? String ?? "Explorer",
                             activityTitle: data["activityTitle"] as? String ?? "",
                             provider: data["provider"] as? String ?? "",
                             start: start,
                             people: data["people"] as? Int ?? 1,
                             status: BookingRecord.Status(rawValue: data["status"] as? String ?? "") ?? .booked,
                             cancelReason: data["cancelReason"] as? String)
    }

    /// Turns Firebase's error codes into short messages a user understands.
    private static func friendly(_ error: Error) -> HawayaAuthError {
        let nsError = error as NSError
        if nsError.domain == FirestoreErrorDomain && nsError.code == FirestoreErrorCode.unavailable.rawValue {
            return HawayaAuthError(message: "No internet connection. Check it and try again.")
        }
        guard nsError.domain == "FIRAuthErrorDomain", let code = AuthErrorCode(rawValue: nsError.code) else {
            return HawayaAuthError(message: "Something went wrong. Please try again.")
        }
        switch code {
        case .emailAlreadyInUse: return HawayaAuthError(message: "An account with this email already exists. Log in instead.")
        case .invalidEmail: return HawayaAuthError(message: "That email doesn't look right.")
        case .weakPassword: return HawayaAuthError(message: "Choose a stronger password (at least 8 characters).")
        case .wrongPassword, .invalidCredential, .userNotFound:
            return HawayaAuthError(message: "Email or password is incorrect.")
        case .networkError: return HawayaAuthError(message: "No internet connection. Check it and try again.")
        case .tooManyRequests: return HawayaAuthError(message: "Too many tries. Wait a minute and try again.")
        case .requiresRecentLogin: return HawayaAuthError(message: "For your safety, log out and log in again, then try once more.")
        default: return HawayaAuthError(message: "Something went wrong. Please try again.")
        }
    }
    #endif
}

/// Local mode only: vendors saved on this phone, so the approval flow can be
/// shown without Firebase (sign up a provider, then log in as admin@hawaya.bh).
private enum LocalStore {
    private static let key = "localVendors"

    static var vendors: [String: VendorRecord] {
        guard let data = UserDefaults.standard.data(forKey: key),
              let saved = try? JSONDecoder().decode([String: VendorRecord].self, from: data)
        else { return [:] }
        return saved
    }

    static func save(_ record: VendorRecord) {
        var all = vendors
        all[record.uid] = record
        UserDefaults.standard.set(try? JSONEncoder().encode(all), forKey: key)
    }

    // Bookings a provider on this phone can see.
    private static let bookingsKey = "localBookings"

    static var bookings: [String: BookingRecord] {
        guard let data = UserDefaults.standard.data(forKey: bookingsKey),
              let saved = try? JSONDecoder().decode([String: BookingRecord].self, from: data)
        else { return [:] }
        return saved
    }

    static func save(_ booking: BookingRecord) {
        var all = bookings
        all[booking.id] = booking
        UserDefaults.standard.set(try? JSONEncoder().encode(all), forKey: bookingsKey)
    }

    static func remove(_ uid: String) {
        var all = vendors
        all[uid] = nil
        UserDefaults.standard.set(try? JSONEncoder().encode(all), forKey: key)
    }

    static func update(_ uid: String, change: (inout VendorRecord) -> Void) {
        guard var record = vendors[uid] else { return }
        change(&record)
        save(record)
    }
}
