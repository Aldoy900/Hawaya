# Instructions for AI coding assistants

This is **Hawaya**, a SwiftUI iOS app (iOS 26+, Xcode 26.6/27) for IT8108 Mobile Programming, Section 04, Group 2. Five students share this repo, and each one is marked on their own work.

Read `README.md` (team, features, folders) and `FIREBASE.md` (Firebase setup and rules) before you change anything.

## Who owns what

| Member | Folder | Features |
| --- | --- | --- |
| Yousif Aldoy | `Hawaya/App`, `Hawaya/Shared`, `Hawaya/Features/Yousif` | Starter kit, F1 Sign-up/onboarding, F2 Discover, Firebase, linking |
| Ali Jeraish | `Hawaya/Features/Ali` | F3 Map, F4 Activity details |
| Hussain Abbass | `Hawaya/Features/Hussain` | F5 Booking, F6 Meetups |
| Abdulla Albuti | `Hawaya/Features/Abdulla` | F7 My Log and badges, F8 Reviews |
| Isa Althawadi | `Hawaya/Features/Isa` | F9 Provider listings, F10 Admin |

- **Only edit the folder of the person you're working for.** `Hawaya/App` and `Hawaya/Shared` belong to Yousif. If another member needs a change there, say so instead of making it.
- **There is no Developer menu any more.** Every screen is reached from the tabs in `Hawaya/App/RootTabView.swift`.

## Firebase rules

- **Use the setup that's already there.** Firebase is set up: the project is `hawaya-52837`, `Hawaya/GoogleService-Info.plist` is in the repo, and the `FirebaseAuth` and `FirebaseFirestore` Swift packages are added.
- **Keep Firebase code in `Hawaya/Features/Yousif/AuthService.swift`**, the only file that talks to Firebase. Don't import Firebase in other files, and don't call `FirebaseApp.configure()` again.
- **Get the signed-in user from `UserSession.shared`**: `uid`, `name`, `email`, `role`, `interests`, `governorate`, and `vendor` for providers.
- **Firestore collections:**
  - `users/{uid}`: name, email, role, interests, governorate, and the user's own lists (`bookings`, `reviews`, `hobbyLog`, `following`)
  - `activities/{id}`: the activities everyone can book (`ActivityRecord`). `StarterData` uploads them, and the other sample data, once from an admin's app
  - `vendors/{uid}`: business details, plus a `status` of `pending`, `approved` or `rejected`
  - `bookings/{id}`: uid, userName, activityTitle, provider, start, people, status, cancelReason (only if the provider cancelled). Only the provider can set `checkedIn`
  - `places/{id}`: how many places a booking takes (`PlaceRecord`, no name), and `savedAt`, the server's time that decides who was first. Same id as the booking
  - `listings/{id}`: a provider's `Listing`, with `ownerUID`, `status` (`Live`, `Pending`, `Drafts`) and a pin on the map. The sample listings in the code are only used with no internet.
  - `friendFeeds/{code}`: what a user shares with friends (`FriendFeed`). The document's name is their secret friend code
  - `meetups/{id}`: a `Meetup` with its members. `notices/{id}`: a message for one user (`uid`, `text`, `date`)
  - `reviews/{id}`: a `PublicReview` everyone can read, with `status` (`shown`, `hidden`), the admin's `hiddenReason` and the provider's `reply`. `reports/{id}`: a `ReviewReport` for the admin
  - The rules are in `firestore.rules`. A new collection needs new rules, published by hand in the Firebase console.
- **Firestore's cache is in memory on purpose** (`MemoryCacheSettings`), because the on-disk cache crashed the app. Don't change it.
- **The app has to keep building without Firebase.** `AuthService` falls back to "local mode" when Firebase is missing, so keep the `#if canImport(...)` checks.

## Code style

- SwiftUI with `@Observable` stores, injected with `.environment(...)`. `SWIFT_DEFAULT_ACTOR_ISOLATION` is `MainActor`.
- Use the colours and button styles in `Hawaya/Shared/Theme.swift` (`Color.hawaya…`, `.hawayaPrimary`, `.hawayaSecondary`), not hard-coded hex values. They have a light and a dark version. Use `.hawayaTealFill` behind white text.
- Every file starts with a header comment naming the file, the owner, the sprint and the feature.
- Keep code simple and readable: students have to explain every line to their tutor.

## Git

- **Work on a branch** such as `sprint3-<name>-<feature>`, and open a pull request. Never push straight to `main`.
- **Build (Cmd+B) before pushing.** Never push code that doesn't build.
- **Don't commit sprint reports or Moodle documents.** Only code and project notes go in this repo.
