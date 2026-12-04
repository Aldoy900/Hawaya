//
//  RootTabView.swift
//  Hawaya · Owner: Yousif Aldoy (202404213) · Sprint 1
//
//  The five tabs an Explorer sees. In Sprint 1 every tab is a placeholder,
//  except Profile, which holds the Developer menu so each member can open
//  their own screens while the app is being built.
//

import SwiftUI

struct RootTabView: View {
    var body: some View {
        TabView {
            Tab("Discover", systemImage: "safari") {
                NavigationStack { ComingSoonView(title: "Discover", owner: "Yousif") }
            }
            Tab("Map", systemImage: "map") {
                NavigationStack { ComingSoonView(title: "Map", owner: "Ali") }
            }
            Tab("Bookings", systemImage: "calendar") {
                NavigationStack { ComingSoonView(title: "Bookings", owner: "Hussain") }
            }
            Tab("My Log", systemImage: "medal") {
                NavigationStack { ComingSoonView(title: "My Log", owner: "Abdulla") }
            }
            Tab("Profile", systemImage: "person.crop.circle") {
                DeveloperMenuView()
            }
        }
    }
}

#Preview {
    RootTabView()
}
