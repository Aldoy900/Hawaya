//
//  DeveloperMenuView.swift
//  Hawaya · Owner: Yousif Aldoy (202404213) · Sprint 2
//
//  A temporary menu with one section per team member. Each member only edits
//  their own "<Name>DevScreens.swift" file to add buttons here, so nobody has
//  to touch anyone else's code to demo their work.
//  Since Sprint 2 the tabs show the real screens, and this menu is opened
//  from Profile for testing, so it no longer has its own NavigationStack.
//

import SwiftUI

struct DeveloperMenuView: View {
    var body: some View {
        List {
            Section("Yousif · F1 Sign-up, F2 Discover") { YousifDevScreens() }
            Section("Ali · F3 Map, F4 Activity details") { AliDevScreens() }
            Section("Hussain · F5 Booking, F6 Meetups") { HussainDevScreens() }
            Section("Abdulla · F7 My Log, F8 Reviews") { AbdullaDevScreens() }
            Section("Isa · F9 Listings, F10 Admin") { IsaDevScreens() }
        }
        .navigationTitle("Developer menu")
    }
}

#Preview {
    NavigationStack { DeveloperMenuView() }
}
