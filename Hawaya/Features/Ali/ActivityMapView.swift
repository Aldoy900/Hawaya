//
//  ActivityMapView.swift
//  Hawaya – Sprint 1 (F3 Map and location-based recommendations)
//
//  Apple Map with the user's position (blue dot), re-centre button,
//  compass, and a pin with its own icon for every activity.
//  Requires iOS 17+.
//

import SwiftUI
import MapKit

/// Minimal activity model for the map. Replace with the team's shared
/// Activity model once it is merged.
struct MapActivity: Identifiable {
    let id = UUID()
    let title: String
    let icon: String            // SF Symbol name
    let area: String
    let coordinate: CLLocationCoordinate2D
}

extension MapActivity {
    static let samples: [MapActivity] = [
        MapActivity(title: "Bouldering", icon: "figure.climbing", area: "Juffair",
                    coordinate: .init(latitude: 26.2150, longitude: 50.6050)),
        MapActivity(title: "Kayaking", icon: "figure.rowing", area: "Tubli Bay",
                    coordinate: .init(latitude: 26.1960, longitude: 50.5700)),
        MapActivity(title: "Pottery", icon: "cup.and.saucer.fill", area: "Adliya",
                    coordinate: .init(latitude: 26.2133, longitude: 50.5960)),
        MapActivity(title: "Cooking", icon: "fork.knife", area: "Seef",
                    coordinate: .init(latitude: 26.2370, longitude: 50.5390))
    ]
}

struct ActivityMapView: View {

    @StateObject private var location = LocationManager()

    @State private var position: MapCameraPosition = .userLocation(
        fallback: .region(
            MKCoordinateRegion(
                center: LocationManager.manama.coordinate,
                span: MKCoordinateSpan(latitudeDelta: 0.08, longitudeDelta: 0.08)
            )
        )
    )

    private let activities = MapActivity.samples

    /// Activities sorted by distance, ready for the distance filter next sprint.
    private var sortedActivities: [(activity: MapActivity, distance: CLLocationDistance)] {
        activities
            .map { ($0, location.distance(to: $0.coordinate)) }
            .sorted { $0.1 < $1.1 }
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            Map(position: $position) {
                UserAnnotation()                       // blue dot

                ForEach(activities) { activity in
                    Annotation(activity.title, coordinate: activity.coordinate) {
                        ActivityPin(icon: activity.icon)
                    }
                }
            }
            .mapControls {
                MapUserLocationButton()                // re-centre
                MapCompass()                           // compass
            }

            nearestCard
        }
        .onAppear { location.requestPermission() }
    }

    // MARK: - Bottom card

    private var nearestCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            if !location.isAuthorized {
                Text("Location is off, distances are measured from Manama.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            if let nearest = sortedActivities.first {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(nearest.activity.title)
                            .font(.headline)
                        Text("\(nearest.activity.area) · \(LocationManager.format(nearest.distance))")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Text("Nearest")
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Color.hawayaTeal.opacity(0.12), in: Capsule())
                        .foregroundStyle(Color.hawayaTeal)
                }
            }
        }
        .padding(16)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 24))
        .padding(.horizontal, 16)
        .padding(.bottom, 24)
    }
}

// MARK: - Pin

private struct ActivityPin: View {
    let icon: String

    var body: some View {
        Image(systemName: icon)
            .font(.system(size: 16, weight: .semibold))
            .foregroundStyle(Color.hawayaTeal)
            .frame(width: 40, height: 40)
            .background(.white, in: Circle())
            .overlay(Circle().stroke(Color.hawayaTeal, lineWidth: 2))
            .shadow(radius: 2, y: 1)
    }
}

private extension Color {
    /// Teal from the Figma design. Swap for the shared theme colour if the team has one.
    static let hawayaTeal = Color(red: 0.04, green: 0.42, blue: 0.40)
}

#Preview {
    ActivityMapView()
}
