//
//  UserSession.swift
//  Hawaya · Owner: Yousif Aldoy (202404213) · Sprint 2, updated Sprints 3 and 4 · Features F1, F2
//
//  Remembers who is signed in, their role, their interests and (for providers)
//  their business details and approval status. Sprint 3: accounts go through
//  Firebase (AuthService); a copy is kept in UserDefaults so the app opens fast.
//

import Foundation
import Observation

/// A supervisor's decision on a provider.
enum VendorStatus: String, Codable {
    case pending, approved, rejected
}

/// A provider's business details, filled in before they can list activities.
struct VendorDetails: Codable, Equatable {
    var businessName: String
    var crNumber: String       // Bahrain commercial registration number
    var phone: String
    var category: String       // main hobby, e.g. "Pottery"
    var governorate: String
    var about: String
    var status: VendorStatus = .pending
    var reviewNote: String = ""   // the supervisor's reason, shown if rejected
}

/// Which screen the app should show right now (used by AppRootView).
enum SessionStage {
    case logIn, suspended, onboarding, vendorDetails, verifyEmail, awaitingApproval, ready
}

@MainActor
@Observable
final class UserSession {
    static let shared = UserSession()

    private let defaults = UserDefaults.standard

    var uid: String
    var name: String
    var email: String
    var role: UserRole
    var interests: [String]
    var governorate: String
    var isSignedIn: Bool
    var hasFinishedOnboarding: Bool
    var vendor: VendorDetails?
    var isEmailVerified: Bool
    /// True while a rejected provider is fixing their details.
    var isEditingVendor = false
    /// Titles of the activities the user tapped the heart on (Sprint 4: saved
    /// on the phone and in Firestore). Titles are used, not ids, because the
    /// sample activities get new ids every time the app starts.
    var savedTitles: [String]
    /// Set while an admin has suspended this account (F10).
    var suspendedUntil: Date?
    var suspendReason: String

    private init() {
        uid = defaults.string(forKey: "uid") ?? ""
        name = defaults.string(forKey: "name") ?? ""
        email = defaults.string(forKey: "email") ?? ""
        role = UserRole(rawValue: defaults.string(forKey: "role") ?? "") ?? .explorer
        interests = defaults.stringArray(forKey: "interests") ?? []
        governorate = defaults.string(forKey: "governorate") ?? "Capital"
        isSignedIn = defaults.bool(forKey: "isSignedIn")
        hasFinishedOnboarding = defaults.bool(forKey: "hasFinishedOnboarding")
        isEmailVerified = defaults.bool(forKey: "isEmailVerified")
        savedTitles = defaults.stringArray(forKey: "savedTitles") ?? []
        suspendedUntil = defaults.object(forKey: "suspendedUntil") as? Date
        suspendReason = defaults.string(forKey: "suspendReason") ?? ""
        if let data = defaults.data(forKey: "vendor") {
            vendor = try? JSONDecoder().decode(VendorDetails.self, from: data)
        }
        // Signed in with an old version of the app, before accounts were in
        // Firebase: there is no real account behind it, so ask to log in again.
        if uid.isEmpty || (AuthService.isFirebaseOn && uid.hasPrefix("local-")) {
            isSignedIn = false
        }
    }

    /// The screen to show. Providers need three things before Listings opens:
    /// business details → verified email → a supervisor's approval.
    var stage: SessionStage {
        guard isSignedIn else { return .logIn }
        if let suspendedUntil, suspendedUntil > .now, role != .admin { return .suspended }
        switch role {
        case .explorer:
            return hasFinishedOnboarding ? .ready : .onboarding
        case .provider:
            guard let vendor, !isEditingVendor else { return .vendorDetails }
            // An admin already checked an approved provider, so they aren't asked again.
            guard isEmailVerified || vendor.status == .approved else { return .verifyEmail }
            return vendor.status == .approved ? .ready : .awaitingApproval
        case .host, .admin:
            return .ready
        }
    }

    // MARK: Sign up and log in

    /// Creates the account, then saves the profile in Firestore.
    /// Interests always start empty, so the onboarding screen has nothing ticked.
    func signUp(name: String, email: String, password: String, role: UserRole) async throws {
        let account = try await AuthService.createAccount(email: email, password: password, name: name)
        uid = account.uid
        self.name = name
        self.email = account.email
        self.role = role
        interests = []
        governorate = "Capital"
        savedTitles = []
        vendor = nil
        isEditingVendor = false
        isEmailVerified = account.isEmailVerified
        suspendedUntil = nil
        suspendReason = ""
        hasFinishedOnboarding = false
        isSignedIn = true
        save()
        try? await AuthService.saveProfile(uid: uid, email: email, profile: storedProfile)
    }

    /// Logs in and loads the saved profile (and business details) from Firestore.
    func logIn(email: String, password: String) async throws {
        let account = try await AuthService.logIn(email: email, password: password)
        // If the profile can't be read, stop here. Guessing a role would show the
        // wrong screens, and could save over the real profile.
        let profile: StoredProfile?
        let details: VendorDetails?
        do {
            profile = try await AuthService.loadProfile(uid: account.uid)
            details = try await AuthService.loadVendor(uid: account.uid)
        } catch {
            AuthService.logOut()
            throw error
        }
        uid = account.uid
        self.email = account.email
        isEmailVerified = account.isEmailVerified
        isEditingVendor = false

        if let profile {
            name = profile.name
            role = profile.role
            interests = profile.interests
            governorate = profile.governorate
            savedTitles = profile.saved
            suspendedUntil = profile.suspendedUntil
            suspendReason = profile.suspendReason
        } else {
            name = email.components(separatedBy: "@").first?.capitalized ?? "Explorer"
            role = .explorer
            interests = []
            savedTitles = []
            suspendedUntil = nil
            suspendReason = ""
        }

        // Local mode: providers and the supervisor are found from the data on this phone.
        if !AuthService.isFirebaseOn {
            if email.lowercased() == AuthService.localSupervisorEmail {
                role = .admin
                name = "Hawaya Supervisor"
            } else if details != nil {
                role = .provider
            }
        }

        hasFinishedOnboarding = !interests.isEmpty
        vendor = role == .provider ? details : nil
        // Checking also saves "verified" on the provider's request, so the admin
        // sees it even if the provider tapped the link and then logged in again.
        if role == .provider, let verified = try? await AuthService.checkEmailVerified(uid: uid) {
            isEmailVerified = verified
        }
        isSignedIn = true
        save()
    }

    func finishOnboarding(interests: [String], governorate: String) {
        self.interests = interests
        self.governorate = governorate
        hasFinishedOnboarding = true
        save()
        Task { try? await AuthService.saveProfile(uid: uid, email: email, profile: storedProfile) }
    }

    // MARK: Saved activities (F2, Sprint 4)

    func isSaved(_ activity: Activity) -> Bool {
        savedTitles.contains(activity.title)
    }

    /// Adds or removes the heart, then saves the list on the phone and in Firestore.
    func toggleSaved(_ activity: Activity) {
        if let index = savedTitles.firstIndex(of: activity.title) {
            savedTitles.remove(at: index)
        } else {
            savedTitles.append(activity.title)
        }
        save()
        Task { await SavedReminders.update() }
        Task { try? await AuthService.saveProfile(uid: uid, email: email, profile: storedProfile) }
    }

    // MARK: Suspension (F10)

    /// Asks Firebase if an admin suspended this account or lifted it. With no
    /// internet nothing changes, so nobody is locked out by mistake.
    func refreshSuspension() async {
        let askedFor = uid
        guard isSignedIn, let profile = try? await AuthService.loadProfile(uid: askedFor), uid == askedFor else { return }
        suspendedUntil = profile.suspendedUntil
        suspendReason = profile.suspendReason
        save()
    }

    // MARK: Account settings (F1, Sprint 4)

    func changePassword(current: String, new: String) async throws {
        try await AuthService.changePassword(email: email, current: current, new: new)
    }

    /// Deletes the account in Firebase, then clears this phone like signing out.
    func deleteAccount(password: String) async throws {
        try await AuthService.deleteAccount(uid: uid, email: email, password: password)
        signOut()
    }

    // MARK: Providers

    /// Saves the business details as "pending". The first time, it also emails
    /// the verification link.
    func submitVendor(_ details: VendorDetails) async throws {
        try await AuthService.saveVendor(uid: uid, email: email, details: details)
        if isEmailVerified {
            _ = try await AuthService.checkEmailVerified(uid: uid)   // marks the new request as verified
        } else {
            try await AuthService.sendVerificationEmail()
        }
        var saved = details
        saved.status = .pending
        saved.reviewNote = ""
        vendor = saved
        isEditingVendor = false
        save()
    }

    /// Returns true once the provider has tapped the link in the email.
    func refreshVerification() async throws -> Bool {
        isEmailVerified = try await AuthService.checkEmailVerified(uid: uid)
        save()
        return isEmailVerified
    }

    /// Local mode only: Firebase is not set up, so the email cannot be checked.
    func skipVerificationForDemo() {
        guard !AuthService.isFirebaseOn else { return }
        AuthService.markEmailVerifiedLocally(uid: uid)
        isEmailVerified = true
        save()
    }

    /// Loads the supervisor's latest decision. AppRootView opens Listings once approved.
    func refreshApproval() async {
        // Still waiting: make sure the admin can see that the email is verified.
        if vendor?.status == .pending { _ = try? await AuthService.checkEmailVerified(uid: uid) }
        if let latest = try? await AuthService.loadVendor(uid: uid) {
            vendor = latest
            save()
        }
    }

    func changeRole(to newRole: UserRole) {
        role = newRole
        save()
        Task { try? await AuthService.saveProfile(uid: uid, email: email, profile: storedProfile) }
    }

    // MARK: Sign out

    /// Clears the account from this phone, so the next person starts fresh.
    func signOut() {
        AuthService.logOut()
        uid = ""
        name = ""
        email = ""
        role = .explorer
        interests = []
        governorate = "Capital"
        vendor = nil
        isEditingVendor = false
        isEmailVerified = false
        hasFinishedOnboarding = false
        isSignedIn = false
        savedTitles = []
        suspendedUntil = nil
        suspendReason = ""
        save()
        Task { await SavedReminders.turnOff() }
    }

    // MARK: Saving

    private var storedProfile: StoredProfile {
        StoredProfile(name: name, role: role, interests: interests, governorate: governorate, saved: savedTitles)
    }

    func save() {
        defaults.set(uid, forKey: "uid")
        defaults.set(name, forKey: "name")
        defaults.set(email, forKey: "email")
        defaults.set(role.rawValue, forKey: "role")
        defaults.set(interests, forKey: "interests")
        defaults.set(governorate, forKey: "governorate")
        defaults.set(isSignedIn, forKey: "isSignedIn")
        defaults.set(hasFinishedOnboarding, forKey: "hasFinishedOnboarding")
        defaults.set(isEmailVerified, forKey: "isEmailVerified")
        defaults.set(savedTitles, forKey: "savedTitles")
        defaults.set(suspendedUntil, forKey: "suspendedUntil")
        defaults.set(suspendReason, forKey: "suspendReason")
        defaults.set(try? JSONEncoder().encode(vendor), forKey: "vendor")
    }
}
