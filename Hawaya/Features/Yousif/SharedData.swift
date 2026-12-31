//
//  SharedData.swift
//  Hawaya · Owner: Yousif Aldoy (202404213) · Final app · Linking (F6, F9, F10)
//
//  Loads what everyone shares from Firebase: activities (F2), providers'
//  listings (F9), meetups (F6) and reviews (F8). It runs each time the app opens and on pull to refresh.
//  With no internet, the copies on the phone are used.
//

import Foundation

enum SharedData {
    static func refresh() async {
        await StarterData.uploadIfNeeded()      // only does something for the first admin
        await ActivityStore.shared.refresh()
        await ListingStore.shared.refresh()
        await SessionPlaces.shared.refresh()
        if UserSession.shared.role == .admin {
            AdminQueueStore.shared.matchListings()
            await AdminQueueStore.shared.matchReports()
        }
        await MeetupStore.shared.refresh()
        await SharedReviewStore.shared.refresh()
    }
}

/// Remembers which listings or meetups still have to be sent to Firebase, for
/// example ones made with no internet. Saved, so closing the app is fine.
struct UnsentChanges {
    let key: String

    var ids: Set<UUID> {
        get { Set((UserDefaults.standard.stringArray(forKey: key) ?? []).compactMap(UUID.init(uuidString:))) }
        nonmutating set { UserDefaults.standard.set(newValue.map(\.uuidString), forKey: key) }
    }
}
