//
//  ActivityDetailsWithBooking.swift
//  Hawaya · Owner: Yousif Aldoy (202404213) · Sprint 4 · Feature F2 (linking)
//
//  Opens Ali's Activity details (F4) with a "Book now" button at the bottom
//  that goes to Hussain's booking screen (F5). Used by Discover and by the
//  Saved list, so both open an activity the same way.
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
            .safeAreaInset(edge: .bottom) {
                NavigationLink {
                    BookingView(activity: activity)
                } label: {
                    Text("Book now · \(activity.priceText)")
                }
                .buttonStyle(.hawayaPrimary)
                .padding(.horizontal, 20)
                .padding(.vertical, 8)
                .background(.bar)
            }
    }
}
