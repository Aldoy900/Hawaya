//
//  ActivityMapView.swift
//  Hawaya – Sprint 2 (F3 Map and location-based recommendations)
//
//  Interactive map: the team's shared activities, tappable pins with a card,
//  Map/List switch, distance filter, and empty / location-off messages.
//  Requires iOS 17+.
//

import SwiftUI
import MapKit

// MARK: - Adapter for the team's shared Activity model
// If your Activity uses different property names, change them HERE only.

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

    @State private var position: MapCameraPosition = .userLocation(
        fallback: .region(
            MKCoordinateRegion(
                center: LocationManager.manama.coordinate,
                span: MKCoordinateSpan(latitudeDelta: 0.12, longitudeDelta: 0.12)
            )
        )
    )
    @State private var mode: MapMode = .map
    @State private var distanceOption: DistanceOption = .km10
    @State private var selectedID: Activity.ID?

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
        .onAppear { location.requestPermission() }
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
                        selectedID = nil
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
            UserAnnotation()                               // blue dot

            ForEach(nearby, id: \.activity.id) { item in
                Annotation(item.activity.mapTitle, coordinate: item.activity.coordinate) {
                    ActivityPin(icon: item.activity.mapIcon,
                                isSelected: item.activity.id == selectedID)
                        .onTapGesture {
                            withAnimation(.spring(duration: 0.25)) {
                                selectedID = item.activity.id
                            }
                        }
                }
            }
        }
        .mapControls {
            MapUserLocationButton()                        // re-centre
            MapCompass()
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
                        Text(item.activity.mapTitle).font(.headline)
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
            if !location.isAuthorized {
                Text("Location is off, distances are measured from Manama.")
                    .font(.caption)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(.regularMaterial, in: Capsule())
            }

            if nearby.isEmpty {
                VStack(spacing: 6) {
                    Image(systemName: "mappin.slash")
                        .font(.title2)
                        .foregroundStyle(.secondary)
                    Text("No activities nearby").font(.headline)
                    Text("Try a bigger distance, like All Bahrain.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(20)
                .frame(maxWidth: .infinity)
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 24))
            } else if mode == .map, let selected {
                MapActivityCard(activity: selected.activity,
                                distance: selected.distance) {
                    withAnimation { selectedID = nil }
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 80)       // keeps the card above the tab bar
    }
}

// MARK: - Pin

private struct ActivityPin: View {
    let icon: String
    let isSelected: Bool

    var body: some View {
        Image(systemName: icon)
            .font(.system(size: 16, weight: .semibold))
            .foregroundStyle(isSelected ? Color.white : Color.hawayaTeal)
            .frame(width: 40, height: 40)
            .background(isSelected ? Color.hawayaTeal : Color.white, in: Circle())
            .overlay(Circle().stroke(Color.hawayaTeal, lineWidth: 2))
            .shadow(radius: 2, y: 1)
            .scaleEffect(isSelected ? 1.2 : 1.0)
    }
}

#Preview {
    ActivityMapView()
}
