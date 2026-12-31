//
//  SavedActivitiesView.swift
//  Hawaya · Owner: Yousif Aldoy (202404213) · Sprint 4 · Feature F2
//
//  Every activity the user tapped the heart on. Opened from the heart button
//  in Discover and from Profile. The list is saved in Firestore, so it is
//  still there after logging in on another phone.
//  Final app: a reminder the day before the next session of each one.
//

import SwiftUI

struct SavedActivitiesView: View {
    @State private var session = UserSession.shared
    @State private var selected: Activity?
    @State private var remindersOn = SavedReminders.isOn
    @State private var showPermissionHelp = false

    /// Saved activities, in the order they were saved.
    private var saved: [Activity] {
        session.savedTitles.compactMap { title in
            ActivityCatalog.shared.all.first { $0.title == title }
        }
    }

    var body: some View {
        Group {
            if saved.isEmpty {
                ContentUnavailableView(
                    "Nothing saved yet",
                    systemImage: "heart",
                    description: Text("Tap the heart on an activity in Discover to keep it here.")
                )
            } else {
                ScrollView {
                    LazyVStack(spacing: 16) {
                        Text("\(saved.count) saved")
                            .font(.subheadline)
                            .foregroundStyle(Color.hawayaMuted)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        reminderSwitch
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 320), spacing: 16)], spacing: 16) {
                            ForEach(saved) { activity in
                                ActivityCard(
                                    activity: activity,
                                    isSaved: true,
                                    onToggleSave: { withAnimation { session.toggleSaved(activity) } }
                                )
                                .onTapGesture { selected = activity }
                                .accessibilityAddTraits(.isButton)
                                .accessibilityAction { selected = activity }
                            }
                        }
                    }
                    .padding(20)
                    .readableWidth(1100)
                }
            }
        }
        .background(Color.hawayaBackground)
        .navigationTitle("Saved")
        .navigationDestination(item: $selected) { activity in
            ActivityDetailsWithBooking(activity: activity)
        }
        .alert("Notifications are off", isPresented: $showPermissionHelp) {
            Button("OK") { }
        } message: {
            Text("Turn them on in Settings → Apps → Hawaya → Notifications, then try again.")
        }
    }

    private var reminderSwitch: some View {
        Toggle(isOn: $remindersOn) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Remind me").font(.headline).foregroundStyle(Color.hawayaInk)
                Text("The day before the next session of each saved activity")
                    .font(.caption)
                    .foregroundStyle(Color.hawayaMuted)
            }
        }
        .tint(Color.hawayaTeal)
        .hawayaCard()
        .onChange(of: remindersOn) { _, isOn in
            Task {
                if !isOn {
                    await SavedReminders.turnOff()
                } else if await SavedReminders.turnOn() == false {
                    remindersOn = false
                    showPermissionHelp = true
                }
            }
        }
    }
}

#Preview {
    NavigationStack { SavedActivitiesView() }
        .environment(BookingStore())
}
