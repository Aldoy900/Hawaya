//
//  ActivityDetailsWithBooking.swift
//  Hawaya · Owner: Yousif Aldoy (202404213) · Sprint 4, simplified in the final app · Feature F2 (linking)
//
//  Opens Ali's Activity details (F4) from screens that don't know where the
//  user is: Discover, Saved, the calendar and My Log. The Book now button is
//  part of Ali's screen, so it is the same from the map too.
//

import SwiftUI
import CoreLocation

struct ActivityDetailsWithBooking: View {
    let activity: Activity

    /// Measured from central Manama (the same fallback point Ali's map uses),
    /// so these screens never need to ask for location permission.
    private var distance: CLLocationDistance {
        let place = CLLocation(latitude: activity.coordinate.latitude, longitude: activity.coordinate.longitude)
        return place.distance(from: LocationManager.manama)
    }

    var body: some View {
        ActivityDetailsView(activity: activity, distance: distance)
    }
}
