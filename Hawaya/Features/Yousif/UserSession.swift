//
//  UserSession.swift
//  Hawaya · Owner: Yousif Aldoy (202404213) · Sprint 2 · Feature F1
//
//  Remembers who is signed in, their role and their interests.
//  Everything is saved in UserDefaults, so it is still there after the app restarts.
//

import Foundation
import Observation

@MainActor
@Observable
final class UserSession {
    static let shared = UserSession()

    private let defaults = UserDefaults.standard

    var name: String
    var email: String
    var role: UserRole
    var interests: [String]
    var governorate: String
    var isSignedIn: Bool
    var hasFinishedOnboarding: Bool
    /// Activities the user tapped the heart on (kept only while the app runs).
    var savedActivityIDs: Set<UUID> = []

    private init() {
        name = defaults.string(forKey: "name") ?? ""
        email = defaults.string(forKey: "email") ?? ""
        role = UserRole(rawValue: defaults.string(forKey: "role") ?? "") ?? .explorer
        interests = defaults.stringArray(forKey: "interests") ?? []
        governorate = defaults.string(forKey: "governorate") ?? "Capital"
        isSignedIn = defaults.bool(forKey: "isSignedIn")
        hasFinishedOnboarding = defaults.bool(forKey: "hasFinishedOnboarding")
    }

    /// Creates the account. Only Explorers go through interest onboarding.
    func signUp(name: String, email: String, role: UserRole) {
        self.name = name
        self.email = email
        self.role = role
        isSignedIn = true
        hasFinishedOnboarding = role != .explorer
        save()
    }

    func signIn(email: String) {
        self.email = email
        if name.isEmpty { name = email.components(separatedBy: "@").first ?? "Explorer" }
        isSignedIn = true
        hasFinishedOnboarding = true
        save()
    }

    func finishOnboarding(interests: [String], governorate: String) {
        self.interests = interests
        self.governorate = governorate
        hasFinishedOnboarding = true
        save()
    }

    func signOut() {
        isSignedIn = false
        hasFinishedOnboarding = false
        save()
    }

    func save() {
        defaults.set(name, forKey: "name")
        defaults.set(email, forKey: "email")
        defaults.set(role.rawValue, forKey: "role")
        defaults.set(interests, forKey: "interests")
        defaults.set(governorate, forKey: "governorate")
        defaults.set(isSignedIn, forKey: "isSignedIn")
        defaults.set(hasFinishedOnboarding, forKey: "hasFinishedOnboarding")
    }
}
