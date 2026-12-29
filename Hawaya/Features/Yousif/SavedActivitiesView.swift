//
//  SavedActivitiesView.swift
//  Hawaya · Owner: Yousif Aldoy (202404213) · Sprint 4 · Feature F2
//
//  Every activity the user tapped the heart on. Opened from the heart button
//  in Discover and from Profile. The list is saved in Firestore, so it is
//  still there after logging in on another phone.
//

import SwiftUI

struct SavedActivitiesView: View {
    @State private var session = UserSession.shared
    @State private var selected: Activity?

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
                    .padding(20)
                }
            }
        }
        .background(Color.hawayaBackground)
        .navigationTitle("Saved")
        .navigationDestination(item: $selected) { activity in
            ActivityDetailsWithBooking(activity: activity)
        }
    }
}

#Preview {
    NavigationStack { SavedActivitiesView() }
        .environment(BookingStore())
}
