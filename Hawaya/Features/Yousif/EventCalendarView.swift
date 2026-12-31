//
//  EventCalendarView.swift
//  Hawaya · Owner: Yousif Aldoy (202404213) · Final app · Feature F11
//
//  The event calendar: activities, community meetups and the user's own
//  bookings in one place, by month or by day.
//  Tapping an event opens its own screen: activity details (F4),
//  the meetup (F6) or the booking (F5).
//

import SwiftUI

// MARK: - What the calendar shows

/// The three kinds of events. The user can turn each one on or off.
enum CalendarEventKind: String, CaseIterable, Identifiable {
    case activity = "Activities"
    case meetup = "Meetups"
    case booking = "My bookings"

    var id: String { rawValue }

    /// The label on one event in the list.
    var label: String {
        switch self {
        case .activity: "Activity"
        case .meetup: "Meetup"
        case .booking: "Booked"
        }
    }

    var color: Color {
        switch self {
        case .activity: .hawayaTeal
        case .meetup: .hawayaCoral
        case .booking: .hawayaInk
        }
    }
}

/// One line in the calendar.
struct CalendarEvent: Identifiable {
    let id: String
    let kind: CalendarEventKind
    let title: String
    let place: String
    let start: Date
    let symbol: String
    let destination: CalendarDestination
}

/// The screen an event opens.
enum CalendarDestination: Hashable {
    case activity(Activity)
    case meetup(UUID)
    case booking(UUID)
}

// MARK: - The screen

struct EventCalendarView: View {
    enum Mode: String, CaseIterable {
        case month = "Month"
        case day = "Day"
    }

    @Environment(BookingStore.self) private var bookingStore
    @State private var meetupStore = MeetupStore.shared

    @State private var mode: Mode = .month
    /// The day whose events are listed.
    @State private var selectedDay = Calendar.current.startOfDay(for: .now)
    /// Any date in the month on screen.
    @State private var shownMonth = Date.now
    @State private var shownKinds = Set(CalendarEventKind.allCases)
    /// The event the user tapped. Setting it opens its screen.
    @State private var opened: CalendarDestination?

    private let calendar = Calendar.current
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 4), count: 7)

    var body: some View {
        // Grouped once per redraw, so each day in the grid is a quick lookup.
        let eventsByDay = Dictionary(grouping: events) { calendar.startOfDay(for: $0.start) }

        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Picker("View", selection: $mode) {
                    ForEach(Mode.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)

                kindFilter

                if mode == .month {
                    monthCard(eventsByDay)
                    Text(dayTitle).font(.title3.bold()).foregroundStyle(Color.hawayaInk)
                } else {
                    header(dayTitle, unit: "day", move: moveDay)
                }

                dayList(eventsByDay[selectedDay] ?? [])
            }
            .padding(20)
            .readableWidth()
        }
        .background(Color.hawayaBackground)
        .navigationTitle("Calendar")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Today") { show(.now) }
            }
        }
        .navigationDestination(item: $opened) { destination in
            switch destination {
            case .activity(let activity): ActivityDetailsWithBooking(activity: activity)
            case .meetup(let id): meetupScreen(id)
            case .booking(let id): BookingReceiptView(bookingID: id)
            }
        }
        .onAppear { meetupStore.syncWithAdmin() }
        .task { await SessionPlaces.shared.refresh() }      // so full sessions are left out
    }

    // MARK: Collecting the events

    /// Every event of the chosen kinds, earliest first.
    private var events: [CalendarEvent] {
        var list: [CalendarEvent] = []
        if shownKinds.contains(.activity) { list += activityEvents }
        if shownKinds.contains(.meetup) { list += meetupEvents }
        if shownKinds.contains(.booking) { list += bookingEvents }
        return list.sorted { $0.start < $1.start }
    }

    /// Upcoming sessions that still have places. A session the user already
    /// booked is left out, because it shows as their booking.
    private var activityEvents: [CalendarEvent] {
        ActivityCatalog.shared.all.flatMap { activity in
            activity.openSlots
                .filter { !isBooked(activity, at: $0.start) }
                .map { slot in
                    CalendarEvent(id: "activity-\(slot.id)", kind: .activity, title: activity.title,
                                  place: "\(activity.area) · \(activity.priceText)", start: slot.start,
                                  symbol: activity.symbol, destination: .activity(activity))
                }
        }
    }

    /// Meetups anyone can join, plus the ones this user hosts.
    private var meetupEvents: [CalendarEvent] {
        let hosted = meetupStore.hostedByMe.filter { $0.status == .live }
        let others = meetupStore.upcoming.filter { $0.hostUID != meetupStore.myUID }
        return (hosted + others).map { meetup in
            CalendarEvent(id: "meetup-\(meetup.id)", kind: .meetup, title: meetup.title,
                          place: "\(meetup.placeName) · Free", start: meetup.start,
                          symbol: meetup.symbol, destination: .meetup(meetup.id))
        }
    }

    /// The user's bookings, past ones too. Cancelled bookings are left out.
    private var bookingEvents: [CalendarEvent] {
        bookingStore.bookings.filter { $0.status != .cancelled }.map { booking in
            CalendarEvent(id: "booking-\(booking.id)", kind: .booking, title: booking.activityTitle,
                          place: booking.people == 1 ? "1 person" : "\(booking.people) people",
                          start: booking.start, symbol: booking.symbol, destination: .booking(booking.id))
        }
    }

    private func isBooked(_ activity: Activity, at start: Date) -> Bool {
        bookingStore.upcoming.contains { $0.activityTitle == activity.title && $0.start.isSameSession(as: start) }
    }

    /// Hosts manage their own meetup, everyone else sees its details.
    @ViewBuilder
    private func meetupScreen(_ id: UUID) -> some View {
        if meetupStore.meetup(id)?.hostUID == meetupStore.myUID {
            ManageMeetupView(meetupID: id)
        } else {
            MeetupDetailView(meetupID: id)
        }
    }

    // MARK: Filter

    private var kindFilter: some View {
        FlowLayout {
            ForEach(CalendarEventKind.allCases) { kind in
                Chip(title: kind.rawValue, isOn: shownKinds.contains(kind)) {
                    if shownKinds.contains(kind) {
                        shownKinds.remove(kind)
                    } else {
                        shownKinds.insert(kind)
                    }
                }
            }
        }
    }

    // MARK: Month

    private func monthCard(_ eventsByDay: [Date: [CalendarEvent]]) -> some View {
        VStack(spacing: 12) {
            header(shownMonth.formatted(.dateTime.month(.wide).year()), unit: "month", move: moveMonth)

            // The names have their own row, so their ids can't clash with the days' ids.
            HStack(spacing: 4) {
                ForEach(weekdayNames, id: \.self) { name in
                    Text(name)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color.hawayaMuted)
                        .frame(maxWidth: .infinity)
                }
            }

            LazyVGrid(columns: columns, spacing: 4) {
                ForEach(Array(daysInGrid.enumerated()), id: \.offset) { _, day in
                    if let day {
                        dayCell(day, events: eventsByDay[day] ?? [])
                    } else {
                        Color.clear.frame(height: 48)   // before the 1st of the month
                    }
                }
            }
        }
        .hawayaCard()
    }

    private func dayCell(_ day: Date, events: [CalendarEvent]) -> some View {
        let isSelected = day == selectedDay
        let isToday = calendar.isDateInToday(day)
        // One dot for each kind of event on that day.
        let kinds = CalendarEventKind.allCases.filter { kind in events.contains { $0.kind == kind } }

        return Button {
            selectedDay = day
        } label: {
            VStack(spacing: 4) {
                Text(day, format: .dateTime.day())
                    .font(.body.weight(isToday || isSelected ? .bold : .regular))
                    .foregroundStyle(isSelected ? Color.white : (isToday ? Color.hawayaTeal : Color.hawayaInk))
                HStack(spacing: 3) {
                    ForEach(kinds) { kind in
                        Circle()
                            .fill(isSelected ? Color.white : kind.color)
                            .frame(width: 6, height: 6)
                    }
                }
                .frame(height: 6)
            }
            .frame(maxWidth: .infinity, minHeight: 48)
            .background(isSelected ? Color.hawayaTealFill : Color.clear, in: RoundedRectangle(cornerRadius: 12))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(day.formatted(date: .complete, time: .omitted))
        .accessibilityValue(events.isEmpty ? "No events" : "\(events.count) events")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    /// The days of the shown month, with empty places before the 1st so every
    /// day sits under the right weekday.
    private var daysInGrid: [Date?] {
        guard let month = calendar.dateInterval(of: .month, for: shownMonth),
              let count = calendar.range(of: .day, in: .month, for: shownMonth)?.count else { return [] }
        let weekday = calendar.component(.weekday, from: month.start)
        let emptyPlaces = (weekday - calendar.firstWeekday + 7) % 7
        let days = (0..<count).map { calendar.date(byAdding: .day, value: $0, to: month.start) }
        return Array(repeating: nil, count: emptyPlaces) + days
    }

    /// "Sun", "Mon"… starting on the first day of the week in the phone's region.
    private var weekdayNames: [String] {
        let names = calendar.shortWeekdaySymbols
        let first = calendar.firstWeekday - 1
        return Array(names[first...]) + Array(names[..<first])
    }

    // MARK: Day

    private var dayTitle: String {
        selectedDay.formatted(.dateTime.weekday(.wide).day().month(.wide))
    }

    @ViewBuilder
    private func dayList(_ events: [CalendarEvent]) -> some View {
        if events.isEmpty {
            ContentUnavailableView(
                shownKinds.isEmpty ? "Nothing selected" : "Nothing on this day",
                systemImage: "calendar",
                description: Text(shownKinds.isEmpty ? "Turn on Activities, Meetups or My bookings above."
                                                     : "Pick another day to see what's on.")
            )
        } else {
            ForEach(events) { event in
                Button { opened = event.destination } label: { EventRow(event: event) }
                    .buttonStyle(.plain)
            }
        }
    }

    // MARK: Moving around

    /// A title with a back and a forward arrow, used for both month and day.
    private func header(_ title: String, unit: String, move: @escaping (Int) -> Void) -> some View {
        HStack {
            Button { move(-1) } label: {
                Image(systemName: "chevron.left").frame(width: 44, height: 44)
            }
            .accessibilityLabel("Previous \(unit)")
            Spacer()
            Text(title).font(.headline).foregroundStyle(Color.hawayaInk)
            Spacer()
            Button { move(1) } label: {
                Image(systemName: "chevron.right").frame(width: 44, height: 44)
            }
            .accessibilityLabel("Next \(unit)")
        }
        .tint(Color.hawayaTeal)
    }

    /// Opens the next or previous month on its 1st day (or on today).
    private func moveMonth(by months: Int) {
        guard let date = calendar.date(byAdding: .month, value: months, to: shownMonth),
              let month = calendar.dateInterval(of: .month, for: date) else { return }
        show(calendar.isDate(date, equalTo: .now, toGranularity: .month) ? .now : month.start)
    }

    private func moveDay(by days: Int) {
        guard let date = calendar.date(byAdding: .day, value: days, to: selectedDay) else { return }
        show(date)
    }

    /// Selects a day and shows its month.
    private func show(_ date: Date) {
        selectedDay = calendar.startOfDay(for: date)
        shownMonth = date
    }
}

// MARK: - One event in the list

private struct EventRow: View {
    let event: CalendarEvent

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: event.symbol)
                .foregroundStyle(event.kind.color)
                .frame(width: 48, height: 48)
                .background(Color.hawayaBackground, in: RoundedRectangle(cornerRadius: 12))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(event.title).font(.headline).foregroundStyle(Color.hawayaInk)
                Text(event.start, format: .dateTime.hour().minute())
                    .font(.subheadline)
                    .foregroundStyle(Color.hawayaMuted)
                Text(event.place).font(.caption).foregroundStyle(Color.hawayaMuted)
            }
            Spacer()
            Text(event.kind.label)
                .font(.caption.weight(.semibold))
                .foregroundStyle(event.kind.color)
        }
        .hawayaCard()
        .contentShape(Rectangle())   // the whole card can be tapped
    }
}

#Preview {
    NavigationStack { EventCalendarView() }
        .environment(BookingStore())
}
