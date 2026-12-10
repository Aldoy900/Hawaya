//
//  LocationManager.swift
//  Hawaya – Sprint 1 (F3 Map and location-based recommendations)
//
//  Asks for location permission, keeps the user's latest position,
//  and works out the distance to an activity.
//

import Foundation
import CoreLocation
import Combine

final class LocationManager: NSObject, ObservableObject, CLLocationManagerDelegate {

    /// Used for distances when the user refuses location access.
    static let manama = CLLocation(latitude: 26.2285, longitude: 50.5860)

    @Published private(set) var authorizationStatus: CLAuthorizationStatus = .notDetermined
    @Published private(set) var userLocation: CLLocation?

    private let manager = CLLocationManager()

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
        manager.distanceFilter = 50
        authorizationStatus = manager.authorizationStatus
    }

    // MARK: - Permission

    var isAuthorized: Bool {
        authorizationStatus == .authorizedWhenInUse || authorizationStatus == .authorizedAlways
    }

    /// Shows the system "Allow location?" popup the first time it is called.
    func requestPermission() {
        switch manager.authorizationStatus {
        case .notDetermined:
            manager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse, .authorizedAlways:
            manager.startUpdatingLocation()
        default:
            break   // refused or restricted: the map falls back to Manama
        }
    }

    // MARK: - Distance

    /// The user's position, or Manama if location is refused or not available yet.
    var referenceLocation: CLLocation {
        userLocation ?? LocationManager.manama
    }

    /// Distance in metres from the user (or Manama) to an activity.
    func distance(to coordinate: CLLocationCoordinate2D) -> CLLocationDistance {
        let target = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
        return referenceLocation.distance(from: target)
    }

    /// "2.0 km" or "350 m".
    static func format(_ meters: CLLocationDistance) -> String {
        meters >= 1000
            ? String(format: "%.1f km", meters / 1000)
            : String(format: "%.0f m", meters)
    }

    // MARK: - CLLocationManagerDelegate

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        authorizationStatus = manager.authorizationStatus
        if isAuthorized {
            manager.startUpdatingLocation()
        } else {
            userLocation = nil
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        if let latest = locations.last {
            userLocation = latest
        }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        print("Location error: \(error.localizedDescription)")
    }
}
