# Firebase notes for the team

From Sprint 3, Hawaya uses Firebase for real accounts and data. This page explains what changed and what each of you needs to do.

## What changed

- **Log in is now the first screen.** New users tap "Create an account". Accounts are created with **Firebase Authentication** (email and password).
- **User profiles are saved in Cloud Firestore** in the `users` collection: name, email, role, interests and governorate.
- **Providers need approval.** A provider:
  1. fills in their business details, which are saved in `vendors` with status `pending`
  2. verifies their email from the link Firebase sends
  3. waits for a supervisor (role `admin`) to approve them in the **Vendors** tab

  The Listings tab only opens once they're approved.
- **Firebase project:** `hawaya-52837`, on Abdulla's Google account. The app connects through `Hawaya/GoogleService-Info.plist`, which is already in the repo.
- **Swift packages:** `FirebaseAuth` and `FirebaseFirestore`, from `firebase-ios-sdk`.
- **All Firebase code is in one file:** `Hawaya/Features/Yousif/AuthService.swift`. Screens never call Firebase directly.

## What everyone needs to do (once)

1. **Pull `main`** before you start new work.
2. **Open `Hawaya.xcodeproj` and wait** while Xcode downloads Firebase. This takes a few minutes the first time; watch the progress bar at the top. If you see a package error, use **File → Packages → Reset Package Caches**, then **Resolve Package Versions**.
3. **Remove the old app from the simulator.** Long-press the Hawaya icon and choose Remove App. Old Sprint 2 data keeps you signed in with a fake account that isn't in Firebase.
4. **Build and run (Cmd+R).** On the Log in screen, the grey "Local mode…" note at the bottom should be **gone**. That means Firebase is connected.
5. **Create your own test account** in the app with "Create an account". Use a real email you can open if you want to test providers.
6. **Ask Abdulla for console access**, so you can see the database at console.firebase.google.com. He adds you under Project settings → Users and permissions.

## Rules

- **Don't change `GoogleService-Info.plist`, the Firebase packages or `AuthService.swift`.** Ask Yousif if you need something from Firebase.
- **Don't call `FirebaseApp.configure()` anywhere else.** It already runs once in `HawayaApp`.
- **Get the signed-in user from `UserSession.shared`**: `uid`, `name`, `email`, `role`, `interests`, `governorate`. Don't keep your own copy of the user.
- **The first launch is slower** because Firebase starts up. That's normal.
- If you see a crash that mentions **Firestore**, send Yousif the crash text from Xcode's debug area.

## Testing different roles

| Role | How to get it |
| --- | --- |
| Explorer | Create an account and pick "Find things to do". |
| Provider | Create an account and pick "List my activities", fill in the business form, tap the link in the email, then ask a supervisor to approve you. |
| Supervisor (admin) | In the Firestore console, open `users` → your user and change `role` to `admin`. Log out and back in to get the **Vendors** tab. |

If Firebase isn't connected (no plist or packages), the app runs in **local mode**. Any email and password work, `admin@hawaya.bh` opens the supervisor screens, and providers can tap "Skip for now" on the email step.

## Notes for each member

- **Ali (F3 Map, F4 Details):** your screens get activities from `ActivityCatalog`, which has the `activities` in Firestore and providers' approved listings. The ones in `SampleData` only show with no internet.
- **Hussain (F5 Booking, F6 Meetups):** `MeetupStore` shares meetups and messages through `AuthService` (`saveShared`, `loadShared`, `changeShared`). The sample meetups are in Firebase too. `BookingStore` sends each booking to its provider with `shareBooking`, saves the places it takes in `places`, and keeps the user's own list in their `users` document, so it follows the account.
- **Abdulla (F7 My Log, F8 Reviews):** the Firebase project is on your Google account, so please add the team in Project settings → Users and permissions. Your screens don't need changes.
- **Isa (F9 Listings):** `ListingStore` saves each provider's own listings online, and the admin's decision with them. The sample listings belong to the Clay House Studio account.
- **Isa (F9 Listings, F10 Admin):** providers now reach `ProviderListings()` only after a supervisor approves them. To test Listings, sign up as a provider and have the admin account approve you in the **Vendors** tab. The supervisor screen is `VendorApprovalsView` in Yousif's folder. For F10 you can show it inside your admin dashboard, so you don't need to build a second approval list.

## Important dates

- **The rules in [firestore.rules](firestore.rules) were published on 31 December 2026**, so test mode is no longer used. If you change the file, paste it into Firestore → Rules and press Publish again. Any new collection needs its own rules there.
