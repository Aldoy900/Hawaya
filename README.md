# Hawaya

Hawaya is an iOS app for discovering, booking and celebrating hobbies and life experiences in Bahrain.
IT8108 Mobile Programming · Section 04 · Group 2 · Brief 3 (Hobbies & Life Experiences).

Built with SwiftUI for iOS 26 or later, in Xcode 26.6 or 27. Accounts and profiles use Firebase (Authentication and Cloud Firestore); so do activities, bookings, providers' listings, meetups and reviews. The first time an admin logs in, the app fills an empty database with sample data. **Read [FIREBASE.md](FIREBASE.md) first.** AI assistants: see [AGENTS.md](AGENTS.md).

## Team and features

| Member | ID | Features | Folder |
| --- | --- | --- | --- |
| Yousif Aldoy | 202404213 | Starter kit, F1 Sign-up and onboarding, F2 Discover and search, F11 Event calendar, F12 Provider verification, Profile and linking | `Hawaya/App`, `Hawaya/Shared`, `Hawaya/Features/Yousif` |
| Ali Jeraish | 202300643 | F3 Map (advanced), F4 Activity details | `Hawaya/Features/Ali` |
| Hussain Abbass | 202402527 | F5 Booking, F6 Community meetups | `Hawaya/Features/Hussain` |
| Abdulla Albuti | 202401334 | F7 Hobby log and badges, F8 Reviews | `Hawaya/Features/Abdulla` |
| Isa Althawadi | 202300386 | F9 Provider listings, F10 Admin approval | `Hawaya/Features/Isa` |

## Run it

1. Open `Hawaya.xcodeproj` in Xcode and wait for it to download the Firebase packages (first time only).
2. Pick an iPhone or iPad simulator and press Cmd+R. Log in, or tap "Create an account".
3. For the map, set the simulator's location: 26.2285, 50.5860. It's in Features → Location → Custom Location (Xcode 26) or Device → Location → Custom Coordinates (Xcode 27).

## How the code is organised

- `Hawaya/Shared` holds the data types, sample data, colours and buttons that everyone uses. Only Yousif changes these files.
- `Hawaya/Features/<Name>` holds each member's own screens. Each member only edits their own folder.

## Photos

The activity photos in `Hawaya/Assets.xcassets/Activities` were made with Google Gemini (AI) for this project. They don't show real people or places.

## Team rules

- Work on your own branch, for example `sprint2-hussain-booking-logic`.
- Pull `main` before you start, and push small commits often.
- Never push straight to `main`. Open a pull request, and your tester reviews it first.
- Build with Cmd+B before you push. Never push code that doesn't build.
