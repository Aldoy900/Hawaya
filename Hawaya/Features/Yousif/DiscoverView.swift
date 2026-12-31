//
//  DiscoverView.swift
//  Hawaya · Owner: Yousif Aldoy (202404213) · Sprint 3, updated Sprint 4 and final app · Feature F2
//
//  The Discover tab: search, filter chips, activities picked from the user's
//  interests, and everything else below.
//  Sprint 4:
//  - tapping a card opens Ali's Activity details (F4) with "Book now" (F5)
//  - the heart button at the top opens the Saved list
//  - climate-aware order: in Bahrain's hot months indoor activities come
//    first, in the cooler months outdoor ones do, and a banner says why
//  Final app: buttons to the event calendar (F11) and Hussain's meetups (F6),
//  and providers' approved listings (F9) appear with the other activities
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
            return activity.slots.contains { !$0.isFull && $0.start > .now && $0.start <= limit }
        case .indoor: return activity.isIndoor
        case .beginners: return activity.isBeginnerFriendly
        case .underTen: return activity.price < 10
        }
    }
}

/// Bahrain's two seasons for activities: hot from May to September,
/// pleasant from October to April.
enum BahrainSeason {
    case hot, pleasant

    static var now: BahrainSeason {
        let month = Calendar.current.component(.month, from: .now)
        return (5...9).contains(month) ? .hot : .pleasant
    }

    var message: String {
        switch self {
        case .hot: "It's hot outside, so indoor activities are shown first."
        case .pleasant: "The weather is great right now, so outdoor activities are shown first."
        }
    }

    var icon: String {
        switch self {
        case .hot: "sun.max.fill"
        case .pleasant: "leaf.fill"
        }
    }

    /// Points for an activity that suits the season.
    func points(for activity: Activity) -> Int {
        switch self {
        case .hot: activity.isIndoor ? 2 : 0
        case .pleasant: activity.isIndoor ? 0 : 2
        }
    }
}

struct DiscoverView: View {
    @State private var session = UserSession.shared
    @State private var searchText = ""
    @State private var activeFilters: Set<DiscoverFilter> = []
    @State private var selected: Activity?

    private let season = BahrainSeason.now

    /// Activities that pass the search text and every active filter,
    /// best match first.
    private var results: [Activity] {
        let text = searchText.trimmingCharacters(in: .whitespaces).lowercased()
        return ActivityCatalog.shared.all
            .filter { activity in
                let matchesSearch = text.isEmpty
                    || activity.title.lowercased().contains(text)
                    || activity.hobby.lowercased().contains(text)
                    || activity.area.lowercased().contains(text)
                    || activity.provider.lowercased().contains(text)
                return matchesSearch && activeFilters.allSatisfy { $0.matches(activity) }
            }
            .sorted(by: isBetter)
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
                shortcuts
                filterRow

                if results.isEmpty {
                    ContentUnavailableView.search(text: searchText)
                        .padding(.top, 40)
                } else {
                    seasonBanner
                    if !pickedForYou.isEmpty {
                        section("Picked for you", activities: pickedForYou)
                    }
                    section(pickedForYou.isEmpty ? "All activities" : "More to try", activities: everythingElse)
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
            .readableWidth(1100)
        }
        .background(Color.hawayaBackground)
        .navigationTitle("Discover")
        .refreshable { await SharedData.refresh() }
        .searchable(text: $searchText, prompt: "Search activities, places, hosts")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                NavigationLink {
                    SavedActivitiesView()
                } label: {
                    Image(systemName: session.savedTitles.isEmpty ? "heart" : "heart.fill")
                        .foregroundStyle(Color.hawayaCoral)
                }
                .accessibilityLabel("Saved activities, \(session.savedTitles.count)")
            }
        }
        .navigationDestination(item: $selected) { activity in
            ActivityDetailsWithBooking(activity: activity)
        }
    }

    // MARK: Pieces

    /// Opens the event calendar and the community meetups.
    private var shortcuts: some View {
        HStack(spacing: 12) {
            NavigationLink {
                EventCalendarView()
            } label: {
                Label("Calendar", systemImage: "calendar")
            }
            NavigationLink {
                MeetupsView()
            } label: {
                Label("Meetups", systemImage: "person.3")
            }
        }
        .buttonStyle(.hawayaSecondary)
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

    private var seasonBanner: some View {
        Label(season.message, systemImage: season.icon)
            .font(.subheadline)
            .foregroundStyle(Color.hawayaTeal)
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.hawayaTealLight, in: RoundedRectangle(cornerRadius: 14))
    }

    @ViewBuilder
    private func section(_ title: String, activities: [Activity]) -> some View {
        if !activities.isEmpty {
            Text(title).font(.title2.bold())
            // One column on an iPhone, two or three on an iPad.
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 320), spacing: 20)], spacing: 20) {
                ForEach(activities) { activity in
                    ActivityCard(
                        activity: activity,
                        isSaved: session.isSaved(activity),
                        onToggleSave: { session.toggleSaved(activity) }
                    )
                    .onTapGesture { selected = activity }
                    .accessibilityAddTraits(.isButton)
                    .accessibilityAction { selected = activity }
                }
            }
        }
    }

    // MARK: Ranking

    /// Points for how well an activity suits this user right now:
    /// suits the season +2, beginner-friendly +1.
    /// (Matching an interest already puts it in "Picked for you".)
    private func score(_ activity: Activity) -> Int {
        season.points(for: activity) + (activity.isBeginnerFriendly ? 1 : 0)
    }

    /// Higher score first; if equal, the one with the sooner free slot.
    private func isBetter(_ a: Activity, _ b: Activity) -> Bool {
        if score(a) != score(b) { return score(a) > score(b) }
        let aStart = a.nextOpenSlot?.start ?? .distantFuture
        let bStart = b.nextOpenSlot?.start ?? .distantFuture
        return aStart < bStart
    }
}

#Preview {
    NavigationStack { DiscoverView() }
        .environment(BookingStore())
}
