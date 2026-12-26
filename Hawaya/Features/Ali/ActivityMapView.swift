//
//  ActivityMapView.swift
//  Hawaya – Sprint 2/3 (F3 Map and location-based recommendations)
//
//  Interactive map: opens on the user's location (blue dot), a circle for the
//  chosen distance, the nearest activity marked, tappable pins with a card,
//  Map/List switch, distance filter, and empty / location-off messages.
//  Requires iOS 17+.
//

import SwiftUI
import MapKit
import UIKit

// MARK: - Adapter for the team's shared Activity model

extension Activity {
    var mapTitle: String { title }
    var mapArea: String { area }
    var mapIcon: String { symbol }          // SF Symbol name
    var mapPrice: String { priceText }      // e.g. "BD 12"
    var mapRating: Double { rating }
}

// MARK: - Options

private enum MapMode: String, CaseIterable, Identifiable {
    case map = "Map"
    case list = "List"
    var id: String { rawValue }
}

private enum DistanceOption: CaseIterable, Identifiable {
    case km1, km5, km10, km25, all

    var id: Self { self }

    /// nil = all of Bahrain
    var km: Double? {
        switch self {
        case .km1: return 1
        case .km5: return 5
        case .km10: return 10
        case .km25: return 25
        case .all: return nil
        }
    }

    var label: String {
        switch self {
        case .km1: return "Within 1 km"
        case .km5: return "Within 5 km"
        case .km10: return "Within 10 km"
        case .km25: return "Within 25 km"
        case .all: return "All Bahrain"
        }
    }
}

// MARK: - Screen

struct ActivityMapView: View {

    @StateObject private var location = LocationManager()
    @Environment(\.openURL) private var openURL

    @State private var position: MapCameraPosition = .userLocation(
        fallback: .region(
            MKCoordinateRegion(
                center: LocationManager.manama.coordinate,
                span: MKCoordinateSpan(latitudeDelta: 0.2, longitudeDelta: 0.2)
            )
        )
    )
    @State private var mode: MapMode = .map
    @State private var distanceOption: DistanceOption = .km10
    @State private var selectedID: Activity.ID?
    @State private var detailActivity: Activity?
    @State private var didCenterOnUser = false

    /// Keeps only nearby activities and sorts them nearest first.
    private var nearby: [(activity: Activity, distance: CLLocationDistance)] {
        SampleData.activities
            .map { ($0, location.distance(to: $0.coordinate)) }   // pair each activity with its distance
            .filter { item in
                guard let maxKm = distanceOption.km else { return true }   // nil = all of Bahrain
                return item.1 <= maxKm * 1000                              // km to metres
            }
            .sorted { $0.1 < $1.1 }                                        // nearest first
    }

    private var nearest: (activity: Activity, distance: CLLocationDistance)? { nearby.first }

    private var selected: (activity: Activity, distance: CLLocationDistance)? {
        nearby.first { $0.activity.id == selectedID }
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            if mode == .map {
                mapLayer
            } else {
                listLayer
            }
            overlays
        }
        .safeAreaInset(edge: .top) { controls }
        .onAppear {
            location.requestPermission()
            if location.userLocation != nil {
                didCenterOnUser = true
                recenter(animated: false)
            }
        }
        // First real location fix: move the map to the user.
        .onChange(of: location.userLocation) { _, newValue in
            if newValue != nil && !didCenterOnUser {
                didCenterOnUser = true
                recenter()
            }
        }
        // New distance: zoom the map to fit that distance around the user.
        .onChange(of: distanceOption) {
            selectedID = nil
            recenter()
        }
        .navigationDestination(item: $detailActivity) { activity in
            ActivityDetailsView(activity: activity,
                                distance: location.distance(to: activity.coordinate))
        }
    }

    /// Centres the map on the user (or Manama if location is off),
    /// zoomed so the chosen distance fits on screen.
    private func recenter(animated: Bool = true) {
        let center = location.referenceLocation.coordinate
        let delta: Double
        if let km = distanceOption.km {
            delta = max(km * 2.6 / 111.0, 0.02)       // about 111 km per degree
        } else {
            delta = 0.5                               // all of Bahrain
        }
        let region = MKCoordinateRegion(
            center: center,
            span: MKCoordinateSpan(latitudeDelta: delta, longitudeDelta: delta)
        )
        if animated {
            withAnimation(.easeInOut(duration: 0.6)) { position = .region(region) }
        } else {
            position = .region(region)
        }
    }

    // MARK: Top controls

    private var controls: some View {
        HStack(spacing: 12) {
            Picker("View", selection: $mode) {
                ForEach(MapMode.allCases) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)
            .frame(width: 150)

            Menu {
                ForEach(DistanceOption.allCases) { option in
                    Button {
                        distanceOption = option
                    } label: {
                        if option == distanceOption {
                            Label(option.label, systemImage: "checkmark")
                        } else {
                            Text(option.label)
                        }
                    }
                }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "chevron.down").font(.caption.weight(.bold))
                    Text(distanceOption.label).font(.subheadline.weight(.semibold))
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(.regularMaterial, in: Capsule())
                .foregroundStyle(Color.hawayaTeal)
            }

            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(.ultraThinMaterial)
    }

    // MARK: Map

    private var mapLayer: some View {
        Map(position: $position) {
            UserAnnotation()                               // blue dot = my location

            // Circle showing the chosen distance around me.
            if let km = distanceOption.km {
                MapCircle(center: location.referenceLocation.coordinate, radius: km * 1000)
                    .foregroundStyle(Color.hawayaTeal.opacity(0.08))
                    .stroke(Color.hawayaTeal.opacity(0.5), lineWidth: 1.5)
            }

            ForEach(nearby, id: \.activity.id) { item in
                Annotation(item.activity.mapTitle, coordinate: item.activity.coordinate) {
                    ActivityPin(icon: item.activity.mapIcon,
                                isSelected: item.activity.id == selectedID,
                                isNearest: item.activity.id == nearest?.activity.id)
                        .onTapGesture {
                            withAnimation(.spring(duration: 0.25)) {
                                selectedID = item.activity.id
                            }
                        }
                }
            }
        }
        .mapControls {
            MapUserLocationButton()                        // re-centre on me
            MapCompass()
            MapScaleView()
        }
    }

    // MARK: List

    private var listLayer: some View {
        List {
            ForEach(nearby, id: \.activity.id) { item in
                HStack(spacing: 12) {
                    Image(systemName: item.activity.mapIcon)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(Color.hawayaTeal)
                        .frame(width: 40, height: 40)
                        .background(Color.hawayaTeal.opacity(0.10), in: Circle())

                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 6) {
                            Text(item.activity.mapTitle).font(.headline)
                            if item.activity.id == nearest?.activity.id {
                                Text("Nearest")
                                    .font(.caption2.weight(.bold))
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(Color.hawayaTeal.opacity(0.12), in: Capsule())
                                    .foregroundStyle(Color.hawayaTeal)
                            }
                        }
                        Text("\(item.activity.mapArea) · \(LocationManager.format(item.distance))")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Text(item.activity.mapPrice).font(.subheadline.weight(.semibold))
                }
                .padding(.vertical, 4)
            }
        }
        .listStyle(.plain)
    }

    // MARK: Bottom overlays

    private var overlays: some View {
        VStack(spacing: 10) {
            if location.authorizationStatus == .denied || location.authorizationStatus == .restricted {
                locationOffBanner
            } else if location.isAuthorized && location.userLocation == nil {
                note("Finding your location…")
            }

            if nearby.isEmpty {
                VStack(spacing: 6) {
                    Image(systemName: "mappin.slash")
                        .font(.title2)
                        .foregroundStyle(.secondary)
                    Text("No activities nearby").font(.headline)
                    Text(distanceOption == .all
                         ? "There are no activities to show yet."
                         : "Nothing found \(distanceOption.label.lowercased()). Try a bigger distance.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                    if distanceOption != .all {
                        Button("Show all Bahrain") { distanceOption = .all }
                            .font(.subheadline.weight(.semibold))
                            .buttonStyle(.borderedProminent)
                            .tint(Color.hawayaTeal)
                            .padding(.top, 4)
                    }
                }
                .padding(20)
                .frame(maxWidth: .infinity)
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 24))
            } else if mode == .map, let selected {
                MapActivityCard(activity: selected.activity,
                                distance: selected.distance,
                                onDetails: { detailActivity = selected.activity },
                                onClose: { withAnimation { selectedID = nil } })
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            } else if mode == .map, let nearest {
                nearestChip(nearest)
            }
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 80)       // keeps the cards above the tab bar
    }

    /// Shown when the user has refused location access.
    private var locationOffBanner: some View {
        HStack(spacing: 10) {
            Image(systemName: "location.slash.fill")
                .foregroundStyle(.orange)
            Text("Location is off. Distances are measured from Manama.")
                .font(.caption)
            Spacer(minLength: 0)
            Button("Turn on") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    openURL(url)
                }
            }
            .font(.caption.weight(.bold))
            .foregroundStyle(Color.hawayaTeal)
        }
        .padding(12)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
    }

    private func note(_ text: String) -> some View {
        Text(text)
            .font(.caption)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(.regularMaterial, in: Capsule())
    }

    /// Shown when no pin is selected: the nearest activity to me.
    private func nearestChip(_ item: (activity: Activity, distance: CLLocationDistance)) -> some View {
        Button {
            withAnimation(.spring(duration: 0.25)) { selectedID = item.activity.id }
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "location.fill")
                    .foregroundStyle(Color.hawayaTeal)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Nearest to you: \(item.activity.mapTitle)")
                        .font(.subheadline.weight(.semibold))
                    Text("\(LocationManager.format(item.distance)) away · \(nearby.count) \(nearby.count == 1 ? "activity" : "activities") \(distanceOption == .all ? "in Bahrain" : distanceOption.label.lowercased())")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.up")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
            }
            .padding(14)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 20))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Pin

private struct ActivityPin: View {
    let icon: String
    let isSelected: Bool
    let isNearest: Bool

    var body: some View {
        Image(systemName: icon)
            .font(.system(size: 16, weight: .semibold))
            .foregroundStyle(isSelected ? Color.white : Color.hawayaTeal)
            .frame(width: 40, height: 40)
            .background(isSelected ? Color.hawayaTeal : Color.white, in: Circle())
            .overlay(Circle().stroke(Color.hawayaTeal, lineWidth: 2))
            .overlay(alignment: .topTrailing) {
                if isNearest {
                    Image(systemName: "star.fill")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(4)
                        .background(Color.orange, in: Circle())
                        .offset(x: 6, y: -6)
                }
            }
            .shadow(radius: 2, y: 1)
            .scaleEffect(isSelected ? 1.2 : 1.0)
    }
}

#Preview {
    ActivityMapView()
}
