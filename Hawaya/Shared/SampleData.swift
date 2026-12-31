//
//  SampleData.swift
//  Hawaya · Owner: Yousif Aldoy (202404213) · Sprint 1
//
//  The activities explorers can book. They come from Firebase (ActivityStore in
//  Yousif's folder). The list below is the starter data an admin's app uploads
//  the first time, and what the app shows until Firebase answers.
//  Slot dates are worked out from today, so they are always in the future.
//

import Foundation

enum SampleData {

    static let interests = [
        "Diving", "Pottery", "Hiking", "Cooking", "Photography", "Padel",
        "Kayaking", "Painting", "Bouldering", "Stargazing", "Music", "Volunteering"
    ]

    static let governorates = ["Capital", "Muharraq", "Northern", "Southern"]

    /// A day counted from today, at `hour`:00.
    static func date(inDays days: Int, hour: Int) -> Date {
        let calendar = Calendar.current
        let day = calendar.date(byAdding: .day, value: days, to: calendar.startOfDay(for: .now))!
        return calendar.date(bySettingHour: hour, minute: 0, second: 0, of: day)!
    }

    private static func slot(_ daysFromToday: Int, _ hour: Int, spots: Int) -> TimeSlot {
        TimeSlot(id: UUID(), start: date(inDays: daysFromToday, hour: hour), spotsLeft: spots)
    }

    /// Every activity, from Firebase once it has loaded.
    static var activities: [Activity] { ActivityStore.shared.activities }

    static let starterActivities: [Activity] = [
        Activity(
            id: UUID(), title: "Intro to Pottery", provider: "Clay House Studio", hobby: "Pottery",
            area: "Adliya", governorate: "Capital", latitude: 26.2125, longitude: 50.5960,
            price: 12, durationHours: 2, maxGroupSize: 8, level: "Beginner",
            isIndoor: true, isBeginnerFriendly: true,
            about: "Shape your first bowl on the wheel with a patient instructor. Clay, tools and aprons are included, and your piece is glazed and ready a week later.",
            rating: 4.8, reviewCount: 126, symbol: "hands.sparkles.fill", colorHex: "E8B89A",
            // The one today is for trying "Mark as arrived", which opens on the day.
            slots: [slot(2, 10, spots: 1), slot(2, 13, spots: 0), slot(2, 16, spots: 5),
                    slot(3, 10, spots: 4), slot(0, 20, spots: 8)]
        ),
        Activity(
            id: UUID(), title: "Sunset Kayaking", provider: "Tubli Bay Paddlers", hobby: "Kayaking",
            area: "Tubli Bay", governorate: "Capital", latitude: 26.1880, longitude: 50.5570,
            price: 15, durationHours: 2, maxGroupSize: 10, level: "Beginner",
            isIndoor: false, isBeginnerFriendly: true,
            about: "Paddle through the mangroves of Tubli Bay as the sun goes down. Life jackets and a short safety lesson are included.",
            rating: 4.9, reviewCount: 88, symbol: "sailboat.fill", colorHex: "A9D4CF",
            slots: [slot(1, 16, spots: 6), slot(4, 16, spots: 10)]
        ),
        Activity(
            id: UUID(), title: "Indoor Bouldering", provider: "Rock Box Seef", hobby: "Bouldering",
            area: "Seef", governorate: "Capital", latitude: 26.2330, longitude: 50.5390,
            price: 9, durationHours: 1.5, maxGroupSize: 12, level: "All levels",
            isIndoor: true, isBeginnerFriendly: true,
            about: "Climb short walls over soft mats with no ropes. Shoes are included and a coach shows you the basics.",
            rating: 4.6, reviewCount: 64, symbol: "figure.climbing", colorHex: "C3CAE3",
            slots: [slot(1, 18, spots: 8), slot(3, 18, spots: 12)]
        ),
        Activity(
            id: UUID(), title: "Bahraini Cooking Class", provider: "Muharraq Kitchen", hobby: "Cooking",
            area: "Muharraq", governorate: "Muharraq", latitude: 26.2570, longitude: 50.6110,
            price: 14, durationHours: 3, maxGroupSize: 12, level: "Beginner",
            isIndoor: true, isBeginnerFriendly: true,
            about: "Cook machboos and balaleet with a local chef, then sit down together and eat what you made.",
            rating: 4.7, reviewCount: 52, symbol: "fork.knife", colorHex: "F1D7A8",
            slots: [slot(3, 17, spots: 7), slot(5, 17, spots: 12)]
        ),
        Activity(
            id: UUID(), title: "Desert Stargazing", provider: "Sakhir Adventures", hobby: "Stargazing",
            area: "Sakhir", governorate: "Southern", latitude: 26.0330, longitude: 50.5180,
            price: 18, durationHours: 3, maxGroupSize: 20, level: "All levels",
            isIndoor: false, isBeginnerFriendly: true,
            about: "Look at planets and stars through a telescope, far from the city lights. Hot tea and blankets are included.",
            rating: 4.8, reviewCount: 41, symbol: "moon.stars.fill", colorHex: "C9B6E4",
            slots: [slot(1, 20, spots: 14), slot(6, 20, spots: 20)]
        ),
        Activity(
            id: UUID(), title: "Padel for Beginners", provider: "Budaiya Padel Club", hobby: "Padel",
            area: "Budaiya", governorate: "Northern", latitude: 26.2170, longitude: 50.4480,
            price: 10, durationHours: 1, maxGroupSize: 4, level: "Beginner",
            isIndoor: true, isBeginnerFriendly: true,
            about: "Learn the rules and basic shots of padel in a small group. Rackets and balls are provided.",
            rating: 4.5, reviewCount: 33, symbol: "figure.tennis", colorHex: "B8E0C2",
            slots: [slot(2, 19, spots: 2), slot(4, 19, spots: 4)]
        ),
        Activity(
            id: UUID(), title: "Souq Photography Walk", provider: "Manama Lens Club", hobby: "Photography",
            area: "Manama Souq", governorate: "Capital", latitude: 26.2350, longitude: 50.5760,
            price: 8, durationHours: 2, maxGroupSize: 15, level: "All levels",
            isIndoor: false, isBeginnerFriendly: true,
            about: "Walk through Bab Al Bahrain and the old souq with a photographer who shares tips for any camera, even a phone.",
            rating: 4.7, reviewCount: 29, symbol: "camera.fill", colorHex: "F3DCCB",
            slots: [slot(2, 8, spots: 9), slot(5, 8, spots: 15)]
        ),
        Activity(
            id: UUID(), title: "Pearl Diving Taster", provider: "Pearl Divers BH", hobby: "Diving",
            area: "Muharraq", governorate: "Muharraq", latitude: 26.2470, longitude: 50.6200,
            price: 35, durationHours: 4, maxGroupSize: 6, level: "Intermediate",
            isIndoor: false, isBeginnerFriendly: false,
            about: "Learn about Bahrain's pearling history, then snorkel the oyster beds with a licensed guide. You must be able to swim.",
            rating: 4.9, reviewCount: 18, symbol: "water.waves", colorHex: "9FD0E8",
            slots: [slot(3, 7, spots: 3), slot(7, 7, spots: 6)]
        )
    ]
}
