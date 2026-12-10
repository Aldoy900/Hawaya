//
//  AliDevScreens.swift
//  Hawaya – Sprint 1
//
//  Opens my map from the app's Developer menu so it can be demonstrated.
//

import SwiftUI

struct AliDevScreens: View {
    var body: some View {
        NavigationLink("F3 · Activity Map") {
            ActivityMapView()
                .ignoresSafeArea(edges: .bottom)
                .navigationTitle("Map")
                .navigationBarTitleDisplayMode(.inline)
        }
    }
}
