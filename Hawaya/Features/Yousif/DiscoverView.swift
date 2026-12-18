//
//  DiscoverView.swift
//  Hawaya · Owner: Yousif Aldoy (202404213) · Sprint 3 · Feature F2
//
//  The Discover tab: search, filter chips, activities picked from the user's
//  interests, and everything else below. Tapping a card opens Hussain's
//  booking screen (Ali's details screen replaces it in Sprint 4).
//

import SwiftUI

/// The filter chips under the search bar.
enum DiscoverFilter: String, CaseIterable, Identifiable {
    case thisWeekend = "Next 3 days"
    case indoor = "Indoor"
    case beginners = "Beginners"
    case underTen = "Under BD 10"

    var id: String { rawValue }

    func matches(_ activity: Activity) -> Bool {
        switch self {
        case .thisWeekend:
            let limit = Calendar.current.date(byAdding: .day, value: 3, to: .now)!
            return activity.slots.contains { !$0.isFull && $0.start <= limit }
        case .indoor: return activity.isIndoor
        case .beginners: return activity.isBeginnerFriendly
        case .underTen: return activity.price < 10
        }
    }
}

struct DiscoverView: View {
    @State private var session = UserSession.shared
    @State private var searchText = ""
    @State private var activeFilters: Set<DiscoverFilter> = []
    @State private var selected: Activity?

    /// Activities that pass the search text and every active filter.
    private var results: [Activity] {
        SampleData.activities.filter { activity in
            let text = searchText.trimmingCharacters(in: .whitespaces).lowercased()
            let matchesSearch = text.isEmpty
                || activity.title.lowercased().contains(text)
                || activity.hobby.lowercased().contains(text)
                || activity.area.lowercased().contains(text)
                || activity.provider.lowercased().contains(text)
            return matchesSearch && activeFilters.allSatisfy { $0.matches(activity) }
        }
    }

    /// Results that match the interests picked during onboarding.
    private var pickedForYou: [Activity] {
        results.filter { session.interests.contains($0.hobby) }
    }

    private var everythingElse: [Activity] {
        results.filter { !session.interests.contains($0.hobby) }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                filterRow

                if results.isEmpty {
                    ContentUnavailableView.search(text: searchText)
                        .padding(.top, 40)
                } else {
                    if !pickedForYou.isEmpty {
                        section("Picked for you", activities: pickedForYou)
                    }
                    section(pickedForYou.isEmpty ? "All activities" : "More to try", activities: everythingElse)
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .background(Color.hawayaBackground)
        .navigationTitle("Discover")
        .searchable(text: $searchText, prompt: "Search activities, places, hosts")
        .navigationDestination(item: $selected) { activity in
            BookingView(activity: activity)
        }
    }

    private var filterRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(DiscoverFilter.allCases) { filter in
                    Chip(title: filter.rawValue, isOn: activeFilters.contains(filter)) {
                        if activeFilters.contains(filter) {
                            activeFilters.remove(filter)
                        } else {
                            activeFilters.insert(filter)
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func section(_ title: String, activities: [Activity]) -> some View {
        if !activities.isEmpty {
            Text(title).font(.title2.bold())
            ForEach(activities) { activity in
                ActivityCard(
                    activity: activity,
                    isSaved: session.savedActivityIDs.contains(activity.id),
                    onToggleSave: { toggleSave(activity) }
                )
                .onTapGesture { selected = activity }
                .accessibilityAddTraits(.isButton)
                .accessibilityAction { selected = activity }
            }
        }
    }

    private func toggleSave(_ activity: Activity) {
        if session.savedActivityIDs.contains(activity.id) {
            session.savedActivityIDs.remove(activity.id)
        } else {
            session.savedActivityIDs.insert(activity.id)
        }
    }
}

#Preview {
    NavigationStack { DiscoverView() }
        .environment(BookingStore())
}
