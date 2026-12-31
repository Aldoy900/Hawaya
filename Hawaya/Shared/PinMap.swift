//
//  PinMap.swift
//  Hawaya · Owner: Yousif Aldoy (202404213) · Final app · Shared
//
//  A small map where a tap drops a pin. The meetup form (F6) and the listing
//  form (F9) use it to pick a place.
//

import SwiftUI
import MapKit

struct PinMap: View {
    let label: String              // the pin's name, e.g. "Meeting point"
    @Binding var latitude: Double?
    @Binding var longitude: Double?
    @State private var camera: MapCameraPosition

    /// Opens on the saved pin, or on Manama if there isn't one.
    init(label: String, latitude: Binding<Double?>, longitude: Binding<Double?>) {
        self.label = label
        _latitude = latitude
        _longitude = longitude
        let center = CLLocationCoordinate2D(latitude: latitude.wrappedValue ?? 26.2285,
                                            longitude: longitude.wrappedValue ?? 50.5860)
        _camera = State(initialValue: .region(
            MKCoordinateRegion(center: center, latitudinalMeters: 8000, longitudinalMeters: 8000)
        ))
    }

    var body: some View {
        MapReader { proxy in
            Map(position: $camera) {
                if let latitude, let longitude {
                    Marker(label, coordinate: CLLocationCoordinate2D(latitude: latitude, longitude: longitude))
                        .tint(Color.hawayaTeal)
                }
            }
            .onTapGesture { point in
                if let coordinate = proxy.convert(point, from: .local) {
                    latitude = coordinate.latitude
                    longitude = coordinate.longitude
                }
            }
        }
        .frame(height: 220)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .accessibilityLabel("Map. Tap to set the \(label.lowercased()).")
    }
}

#Preview {
    @Previewable @State var latitude: Double? = 26.2125
    @Previewable @State var longitude: Double? = 50.5960
    PinMap(label: "Meeting point", latitude: $latitude, longitude: $longitude).padding()
}
