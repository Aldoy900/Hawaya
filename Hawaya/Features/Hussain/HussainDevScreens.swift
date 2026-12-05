//
//  HussainDevScreens.swift
//  Hawaya · Owner: Hussain Abbass (202402527)
//
//  Hussain's buttons in the Developer menu. Only Hussain edits this file.
//

import SwiftUI

struct HussainDevScreens: View {
    var body: some View {
        NavigationLink("F5 · Book an activity") {
            BookingView(activity: SampleData.activities[0])
        }
    }
}
