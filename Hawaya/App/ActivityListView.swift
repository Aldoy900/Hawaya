//
//  ActivityListView.swift
//  Hawaya · Owner: Yousif Aldoy (202404213) · Sprint 2
//
//  The Discover tab for now: every activity in a simple list. Tapping one
//  opens Hussain's booking screen. In Sprint 3 this becomes the full
//  Discover screen (F2) with search and filters.
//

import SwiftUI

struct ActivityListView: View {
    var body: some View {
        List(SampleData.activities) { activity in
            NavigationLink {
                BookingView(activity: activity)
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: activity.symbol)
                        .font(.title3)
                        .frame(width: 52, height: 52)
                        .background(Color(hex: activity.colorHex), in: RoundedRectangle(cornerRadius: 14))
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(activity.title).font(.headline)
                        Text("\(activity.provider) · \(activity.area)")
                            .font(.footnote)
                            .foregroundStyle(Color.hawayaMuted)
                    }
                    Spacer()
                    Text(activity.priceText).font(.subheadline.weight(.semibold))
                }
                .padding(.vertical, 4)
            }
        }
        .navigationTitle("Discover")
    }
}

#Preview {
    NavigationStack { ActivityListView() }
        .environment(BookingStore())
}
