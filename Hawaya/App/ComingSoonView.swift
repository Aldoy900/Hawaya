//
//  ComingSoonView.swift
//  Hawaya · Owner: Yousif Aldoy (202404213) · Sprint 1
//
//  A simple placeholder for tabs whose real screen is not linked yet.
//

import SwiftUI

struct ComingSoonView: View {
    let title: String
    let owner: String

    var body: some View {
        ContentUnavailableView(
            title,
            systemImage: "hammer",
            description: Text("Being built by \(owner). Open it from Profile → Developer menu.")
        )
        .navigationTitle(title)
    }
}
