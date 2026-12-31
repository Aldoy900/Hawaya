//
//  StarterData.swift
//  Hawaya · Owner: Yousif Aldoy (202404213) · Final app · Linking
//
//  Fills an empty database once: the activities, sample reviews with one
//  report, meetups, the listings of Clay House Studio, and a few bookings.
//  It runs when an admin opens the app, because only an admin may add them
//  (firestore.rules). After that, every phone reads this data from Firebase.
//

import Foundation

enum StarterData {
    /// The owner of sample data that belongs to no real account.
    static let uid = "sample"

    enum Group: Int { case activity = 1, review, report, meetup, listing, booking }

    /// Always the same id for the same item, so uploading twice can't make copies.
    static func id(_ group: Group, _ number: Int) -> UUID {
        UUID(uuidString: String(format: "00000000-0000-4000-8000-%06d%06d", group.rawValue, number))!
    }

    static func isMeetup(_ id: UUID) -> Bool {
        (0..<3).contains { id == Self.id(.meetup, $0) }
    }

    /// Uploads everything if there are no activities in Firebase yet. The
    /// activities go last: if the internet stops halfway, it all runs again.
    static func uploadIfNeeded() async {
        guard UserSession.shared.role == .admin,
              let online = try? await AuthService.loadShared(ActivityRecord.self, in: ActivityRecord.collection),
              online.isEmpty else { return }
        do {
            let users = try await AuthService.allUsers()
            try await uploadReviews()
            try await uploadMeetups(host: users.first { $0.role == .host })
            try await uploadListings(owner: users.first { $0.role == .provider && $0.name == Listing.sampleProvider })
            try await uploadBookings()
            for (number, activity) in SampleData.starterActivities.enumerated() {
                let record = ActivityRecord(activity, id: id(.activity, number), order: number)
                try await AuthService.saveShared(record, in: ActivityRecord.collection, id: record.id)
            }
        } catch {
            print("Starter data not uploaded: \(error.localizedDescription)")
        }
    }

    private static func daysAgo(_ days: Int) -> Date {
        Calendar.current.date(byAdding: .day, value: -days, to: .now)!
    }

    // MARK: Reviews

    private static func uploadReviews() async throws {
        var number = 0
        func upload(_ author: String, _ title: String, _ stars: Int, _ text: String, _ date: Date) async throws {
            guard let activity = SampleData.starterActivities.first(where: { $0.title == title }) else { return }
            let review = PublicReview(id: id(.review, number), author: author, activity: activity,
                                      stars: stars, text: text, date: date)
            number += 1
            try await AuthService.saveShared(review, in: PublicReview.collection, id: review.id)
        }
        // Abdulla's samples first. The second one is an advert, so it has a report.
        for (index, sample) in CommunityReview.samples.enumerated() {
            try await upload(sample.author, sample.activityTitle, sample.stars, sample.text, daysAgo(7 + index * 3))
        }
        let advert = CommunityReview.samples[1]
        let report = ReviewReport(id: id(.report, 0), reviewID: id(.review, 1), reporterUID: uid, reporterName: "Sara H.",
                                  reason: CommunityReviewsView.reasons[0], activityTitle: advert.activityTitle,
                                  author: advert.author, text: advert.text, date: .now)
        try await AuthService.saveShared(report, in: ReviewReport.collection, id: report.id)
        // Then Ali's.
        for title in ActivityReview.samples.keys.sorted() {
            for sample in ActivityReview.samples[title] ?? [] {
                try await upload(sample.name, title, sample.stars, sample.text, sample.date ?? .now)
            }
        }
    }

    // MARK: Meetups

    /// The host account gets the first two, so its Meetups tab isn't empty. One
    /// of them has a request to answer.
    private static func uploadMeetups(host: UserRecord?) async throws {
        for (number, sample) in MeetupStore.samples().enumerated() {
            var meetup = sample
            if let host, number < 2 {
                meetup = Meetup(id: sample.id, hostUID: host.uid, hostName: host.name, title: sample.title,
                                hobby: sample.hobby, about: sample.about, start: sample.start,
                                placeName: sample.placeName, latitude: sample.latitude, longitude: sample.longitude,
                                maxPeople: sample.maxPeople, needsApproval: sample.needsApproval,
                                status: .live, members: sample.members)
            }
            if meetup.needsApproval {
                meetup.members.append(MeetupMember(uid: "sample-Dana", name: "Dana", state: .asked))
            }
            try await AuthService.saveShared(meetup, in: "meetups", id: meetup.id)
        }
    }

    // MARK: Listings and who booked them

    private static func uploadListings(owner: UserRecord?) async throws {
        for sample in Listing.samples {
            var listing = sample
            listing.ownerUID = owner?.uid ?? uid
            try await AuthService.saveShared(listing, in: "listings", id: listing.id)
        }
    }

    /// Bookings of the studio, so "Who booked" and the admin's stats have
    /// something to show. Each coming one also takes its places.
    private static func uploadBookings() async throws {
        guard let family = Listing.samples.first(where: { $0.title == "Family Pottery Morning" }),
              let pottery = SampleData.starterActivities.first else { return }
        let coming = family.slots.sorted()
        let bookings: [(String, String, Date, Int, BookingRecord.Status)] = [
            ("Fatima K.", family.title, coming[0], 3, .booked),
            ("Hasan B.", family.title, coming[0], 2, .booked),
            ("Laila H.", family.title, coming[1], 4, .booked),
            ("Khalid M.", pottery.title, daysAgo(12), 2, .checkedIn),
            ("Noor A.", pottery.title, daysAgo(4), 1, .checkedIn),
            ("Reem S.", pottery.title, daysAgo(4), 1, .checkedIn),
            ("Omar K.", pottery.title, daysAgo(4), 2, .cancelled)
        ]
        for (number, (name, title, start, people, status)) in bookings.enumerated() {
            let bookingID = id(.booking, number)
            try await AuthService.shareBooking(BookingRecord(id: bookingID.uuidString, uid: uid, userName: name, activityTitle: title,
                                                             provider: Listing.sampleProvider, start: start,
                                                             people: people, status: status))
            if status == .booked {
                let place = PlaceRecord(id: bookingID, activity: "\(title) | \(Listing.sampleProvider)", start: start, people: people)
                try await AuthService.saveShared(place, in: PlaceRecord.collection, id: bookingID)
            }
        }
    }
}
