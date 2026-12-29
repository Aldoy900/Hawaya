//
//  MapRecommendations.swift
//  Hawaya · Owner: Ali Jeraish (202300643) · Final app · Feature F3 (Map, advanced feature)
//
//  The logic behind the map's recommendations:
//  - DayOption: the "When" filter
//  - MapMatch: how well an activity suits this user, and why
//  - RouteFinder: asks Apple Maps for driving times and the route
//

import Foundation
import MapKit
import Observation

/// The "When" filter: only activities with a free session in this time.
enum DayOption: String, CaseIterable, Identifiable {
    case any = "Any day"
    case today = "Today"
    case threeDays = "Next 3 days"
    case week = "Next 7 days"

    var id: Self { self }

    func matches(_ activity: Activity) -> Bool {
        let calendar = Calendar.current
        let days: Int
        switch self {
        case .any: return true
        case .today: days = 1
        case .threeDays: days = 3
        case .week: days = 7
        }
        // Midnight at the end of the last day.
        let end = calendar.date(byAdding: .day, value: days, to: calendar.startOfDay(for: .now))!
        return activity.slots.contains { !$0.isFull && $0.start > .now && $0.start < end }
    }
}

/// Points for how well an activity suits this user right now:
/// an interest they picked +4, suits the season +2, within 5 km +2 (10 km +1),
/// beginner-friendly +1.
struct MapMatch {
    let score: Int
    /// Shown under the recommendation, e.g. "You like Pottery · close to you".
    let reason: String

    init(activity: Activity, distance: CLLocationDistance, interests: [String]) {
        var points = 0
        var reasons: [String] = []

        if interests.contains(activity.hobby) {
            points += 4
            reasons.append("You like \(activity.hobby)")
        }
        // Same season rule as Discover (F2): indoor in summer, outdoor in winter.
        let seasonPoints = BahrainSeason.now.points(for: activity)
        if seasonPoints > 0 {
            points += seasonPoints
            reasons.append(activity.isIndoor ? "indoors, away from the heat" : "good weather for it")
        }
        if distance <= 5_000 {
            points += 2
            reasons.append("close to you")
        } else if distance <= 10_000 {
            points += 1
        }
        if activity.isBeginnerFriendly { points += 1 }

        score = points
        reason = reasons.isEmpty ? "Something new to try" : reasons.joined(separator: " · ")
    }
}

/// Gets driving times and routes from Apple Maps. If it can't answer
/// (no internet, or the user is outside Bahrain), the map just shows no time.
@Observable
final class RouteFinder {
    /// Driving minutes to each activity.
    private(set) var minutes: [UUID: Int] = [:]
    /// The line drawn on the map to the selected activity.
    private(set) var route: MKRoute?

    /// Where the saved times were measured from.
    private var origin: CLLocation?

    /// Finds the driving time to one activity, unless it is already known.
    func loadTime(to activity: Activity, from start: CLLocation) async {
        forgetOldTimes(movedTo: start)
        guard minutes[activity.id] == nil else { return }

        let directions = MKDirections(request: request(to: activity, from: start))
        if let answer = try? await directions.calculateETA() {
            minutes[activity.id] = Self.minutes(from: answer.expectedTravelTime)
        }
    }

    /// Finds the route to the selected activity, or removes it if there is none.
    func loadRoute(to activity: Activity?, from start: CLLocation) async {
        route = nil
        guard let activity else { return }
        forgetOldTimes(movedTo: start)
        let directions = MKDirections(request: request(to: activity, from: start))
        guard let answer = try? await directions.calculate(), !Task.isCancelled,
              let best = answer.routes.first else { return }
        route = best
        minutes[activity.id] = Self.minutes(from: best.expectedTravelTime)
    }

    /// After moving more than 500 m the saved times are wrong, so they are cleared.
    private func forgetOldTimes(movedTo start: CLLocation) {
        if let origin, origin.distance(from: start) <= 500 { return }
        minutes = [:]
        origin = start
    }

    private func request(to activity: Activity, from start: CLLocation) -> MKDirections.Request {
        let end = CLLocation(latitude: activity.latitude, longitude: activity.longitude)
        let request = MKDirections.Request()
        request.source = MKMapItem(location: start, address: nil)
        request.destination = MKMapItem(location: end, address: nil)
        request.transportType = .automobile
        return request
    }

    private static func minutes(from seconds: TimeInterval) -> Int {
        max(1, Int((seconds / 60).rounded()))
    }
}
