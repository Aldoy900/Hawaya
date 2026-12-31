//
//  AdminUsersView.swift
//  Hawaya · Owner: Isa Althawadi (202300386) · Final app · Feature F10 (Admin)
//
//  The admin's Users tab: every account, with search. The admin can suspend
//  someone with a reason and a length, or lift it early. Admins can't be suspended.
//

import SwiftUI

struct AdminUsersView: View {
    @State private var users: [UserRecord] = []
    @State private var search = ""
    @State private var isLoading = true
    @State private var errorMessage: String?
    /// The user being suspended. Setting it opens the sheet.
    @State private var suspending: UserRecord?

    private var shownUsers: [UserRecord] {
        guard !search.isEmpty else { return users }
        return users.filter {
            $0.name.localizedCaseInsensitiveContains(search) || $0.email.localizedCaseInsensitiveContains(search)
        }
    }

    var body: some View {
        List {
            if let errorMessage {
                Label(errorMessage, systemImage: "exclamationmark.triangle.fill")
                    .foregroundStyle(Color.hawayaError)
            }
            ForEach(shownUsers) { row($0) }
        }
        .overlay {
            if isLoading && users.isEmpty {
                ProgressView()
            } else if shownUsers.isEmpty && errorMessage == nil {
                ContentUnavailableView("No users found", systemImage: "person.slash")
            }
        }
        .scrollContentBackground(.hidden)
        .background(Color.hawayaBackground)
        .navigationTitle("Users")
        .searchable(text: $search, prompt: "Name or email")
        .refreshable { await load() }
        .task { await load() }
        .sheet(item: $suspending) { user in
            SuspendUserSheet(user: user) { reason, days in
                let end = Calendar.current.date(byAdding: .day, value: days, to: .now)
                change(user, until: end, reason: reason)
            }
        }
    }

    private func row(_ user: UserRecord) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(user.name.isEmpty ? "No name" : user.name).font(.headline)
                Spacer()
                Text(user.role.title).font(.caption).foregroundStyle(Color.hawayaMuted)
            }
            Text(user.email).font(.subheadline).foregroundStyle(Color.hawayaMuted)
            if user.isSuspended, let end = user.suspendedUntil {
                Text("Suspended until \(end.formatted(date: .abbreviated, time: .omitted)): \(user.suspendReason)")
                    .font(.subheadline)
                    .foregroundStyle(Color.hawayaError)
                Button("Lift suspension") { change(user, until: nil, reason: "") }
                    .buttonStyle(.borderless)
            } else if user.role != .admin {
                Button("Suspend", role: .destructive) { suspending = user }
                    .buttonStyle(.borderless)
            }
        }
        .padding(.vertical, 4)
    }

    private func load() async {
        isLoading = true
        do {
            users = try await AuthService.allUsers()
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    /// Suspends the user, or lifts the suspension if `end` is nil.
    private func change(_ user: UserRecord, until end: Date?, reason: String) {
        Task {
            do {
                try await AuthService.setSuspension(uid: user.uid, until: end, reason: reason)
                await load()
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }
}

/// Asks for the reason and the length before suspending someone.
private struct SuspendUserSheet: View {
    let user: UserRecord
    let onSuspend: (_ reason: String, _ days: Int) -> Void

    private static let reasons = ["Spam or advertising", "Offensive language", "Fake bookings or reviews"]

    @Environment(\.dismiss) private var dismiss
    @State private var reason = SuspendUserSheet.reasons[0]
    @State private var days = 7

    var body: some View {
        NavigationStack {
            Form {
                Section("Why?") {
                    Picker("Reason", selection: $reason) {
                        ForEach(Self.reasons, id: \.self) { Text($0).tag($0) }
                    }
                }
                Section {
                    Picker("Length", selection: $days) {
                        Text("1 day").tag(1)
                        Text("7 days").tag(7)
                        Text("30 days").tag(30)
                    }
                } footer: {
                    Text("\(user.name) will see the reason and can't use the app until it ends.")
                }
                Button("Suspend \(user.name)", role: .destructive) {
                    onSuspend(reason, days)
                    dismiss()
                }
            }
            .navigationTitle("Suspend user")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}

#Preview {
    NavigationStack { AdminUsersView() }
}
