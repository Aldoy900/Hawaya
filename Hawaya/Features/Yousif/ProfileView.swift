//
//  ProfileView.swift
//  Hawaya · Owner: Yousif Aldoy (202404213) · Sprint 2, updated Sprints 3 and 4
//
//  The Profile tab: the user's details, their interests (editable), their
//  reviews (Abdulla's screen), switching role for the demo, and sign out.
//  The Developer menu is still here for testing.
//  Sprint 3: Providers see their business details and approval status.
//  Sprint 4: Saved activities, and an Account section with change password
//  and delete account.
//

import SwiftUI

struct ProfileView: View {
    @State private var session = UserSession.shared
    @State private var editingInterests = false
    @State private var askSignOut = false

    private var initials: String {
        session.name.split(separator: " ").prefix(2).compactMap(\.first).map(String.init).joined().uppercased()
    }

    var body: some View {
        List {
            Section {
                HStack(spacing: 14) {
                    Text(initials.isEmpty ? "?" : initials)
                        .font(.title2.bold())
                        .frame(width: 60, height: 60)
                        .background(Color.hawayaTealLight, in: Circle())
                        .foregroundStyle(Color.hawayaTeal)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(session.name.isEmpty ? "Hawaya user" : session.name).font(.title3.bold())
                        Text(session.email).font(.subheadline).foregroundStyle(Color.hawayaMuted)
                        Text(session.role.title).font(.footnote.weight(.semibold)).foregroundStyle(Color.hawayaTeal)
                    }
                }
                .padding(.vertical, 6)
            }

            if session.role == .provider, let vendor = session.vendor {
                Section("My business") {
                    LabeledContent("Business", value: vendor.businessName)
                    LabeledContent("CR number", value: vendor.crNumber)
                    VendorStatusBadge(status: vendor.status)
                }
            }

            if session.role == .explorer {
                Section("My interests") {
                    Button {
                        editingInterests = true
                    } label: {
                        HStack {
                            Text(session.interests.isEmpty ? "Pick your interests" : session.interests.joined(separator: ", "))
                                .lineLimit(1)
                                .foregroundStyle(Color.hawayaInk)
                            Spacer()
                            Text("Edit")
                        }
                        .frame(minHeight: 44)
                    }
                    LabeledContent("Area", value: session.governorate)
                }

                Section("Activity") {
                    NavigationLink {
                        SavedActivitiesView()
                    } label: {
                        LabeledContent("Saved activities", value: "\(session.savedTitles.count)")
                    }
                    NavigationLink("My reviews") { MyReviewsView() }
                    NavigationLink("Payment methods") { PaymentMethodsView() }   // Hussain's saved cards (Sprint 4)
                }
            }

            if session.role != .admin {
                Section {
                    Picker("View the app as", selection: Binding(
                        get: { session.role },
                        set: { session.changeRole(to: $0) }
                    )) {
                        ForEach([UserRole.explorer, .provider]) { Text($0.title).tag($0) }
                    }
                } header: {
                    Text("Switch role")
                } footer: {
                    Text("For the demo: see the Explorer and Provider sides of Hawaya.")
                }
            }

            Section("Account") {
                NavigationLink("Change password") { ChangePasswordView() }
                NavigationLink("Delete account") { DeleteAccountView() }
                    .foregroundStyle(Color.hawayaError)
            }

            Section {
                NavigationLink("Developer menu") { DeveloperMenuView() }
                Button("Sign out", role: .destructive) { askSignOut = true }
            }
        }
        .navigationTitle("Profile")
        .sheet(isPresented: $editingInterests) {
            NavigationStack { OnboardingView(isEditing: true) }
        }
        .confirmationDialog("Sign out of Hawaya?", isPresented: $askSignOut, titleVisibility: .visible) {
            Button("Sign out", role: .destructive) { session.signOut() }
        }
    }
}

#Preview {
    NavigationStack { ProfileView() }
        .environment(ReviewStore())
}
