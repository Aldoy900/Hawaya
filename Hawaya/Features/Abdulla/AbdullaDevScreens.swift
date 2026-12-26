//
//  AbdullaDevScreens.swift
//  Hawaya · Owner: Abdulla Albuti (202401334)
//
//  Abdulla's buttons in the Developer menu. Only Abdulla edits this file.
//  One ReviewStore is shared by both review screens, so a review posted on
//  "Write a review" shows up in "My reviews".
//

import SwiftUI

struct AbdullaDevScreens: View {
    @State private var reviewStore = ReviewStore()
    @State private var hobbyLog = HobbyLog()

    var body: some View {
        NavigationLink("F7 · My Log") {
            MyLogView()
                .environment(hobbyLog)
        }
        NavigationLink("F8 · Write a review") {
            WriteReviewView(activity: SampleData.activities[0])
                .environment(reviewStore)
        }
        NavigationLink("F8 · My reviews") {
            MyReviewsView()
                .environment(reviewStore)
        }
        NavigationLink("F8 · Explorer reviews") {
            CommunityReviewsView()
        }
    }
}
