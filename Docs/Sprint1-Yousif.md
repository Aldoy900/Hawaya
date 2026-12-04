# Sprint 1 · Yousif Aldoy (202404213)

**Features I own:** F1 Sign-up and onboarding, F2 Discover and search  
**This sprint:** Starter kit: project, tab bar, shared data and Developer menu  
**Tested by:** Ali and Hussain

## What I built

I set up the GitHub repo and the Xcode project, and wrote the shared files the whole team builds on: the data types, sample data, colours, buttons, the tab bar and a Developer menu where everyone can open their own screens.

## Files

| File | Change | What it does |
| --- | --- | --- |
| `Hawaya/App/HawayaApp.swift` | New | Starts the app and shows the tab bar. |
| `Hawaya/App/RootTabView.swift` | New | The 5 tabs. Placeholders for now; Profile holds the Developer menu. |
| `Hawaya/App/ComingSoonView.swift` | New | Placeholder shown in tabs that aren't linked yet. |
| `Hawaya/App/DeveloperMenuView.swift` | New | One section per member so each person can demo alone. |
| `Hawaya/Shared/Models.swift` | New | Shared types: UserRole, TimeSlot, Activity. |
| `Hawaya/Shared/SampleData.swift` | New | 8 real-feeling Bahrain activities with time slots based on today's date. |
| `Hawaya/Shared/Theme.swift` | New | Figma colours, the 56 pt primary button and the secondary button. |
| `Hawaya/Shared/Components.swift` | New | Chip, FlowLayout (wraps chips) and TagPill. |
| `Hawaya/Features/<Name>/<Name>DevScreens.swift` | New (5 files) | One placeholder per member. After this, each member only edits their own. |
| `.gitignore, README.md` | New | Keeps Xcode junk out of Git and explains the project. |
| Target → Info tab | Changed | Both privacy texts the app needs later: location (Ali) and calendar (Hussain). Added now so nobody else has to edit the project file. |

## How it works

This is what I explain in the sprint session.

- **Why shared files:** everyone's screens use the same `Activity` type and `SampleData.activities`, so nobody waits for anyone else's code.
- **Activity** is a `struct` that is `Identifiable` (so SwiftUI lists can tell items apart) and `Hashable` (so it can be used for navigation). `coordinate` turns the latitude and longitude into a map position for Ali.
- **SampleData** builds slot dates from `Calendar.current` and today's date, so the slots are always in the future whenever the app runs.
- **Theme:** `Color(hex:)` reads a hex string like `0E6B66` and splits it into red, green and blue. `PrimaryButtonStyle` reads `isEnabled` from the environment so a disabled button turns grey automatically.
- **FlowLayout** uses SwiftUI's `Layout` protocol: it measures each chip and starts a new row when the next chip doesn't fit.
- **Developer menu:** it shows `YousifDevScreens()`, `AliDevScreens()` and so on. Each member edits only their own file, so there are no merge conflicts.

## How to demo it

1. Run the app on the iPhone simulator.
2. Show the 5 tabs and the placeholder message in each.
3. Open Profile to show the Developer menu with a section per member.
4. Show the repo on GitHub: folders, `.gitignore`, README and the other members added as collaborators.

## Commit and push

This sprint creates the repo, so it goes straight to `main` once; after that everyone uses branches.

```bash
git init
git add .
git commit -m "Sprint 1 (Yousif): project setup, shared models, sample data, theme, tab bar and Developer menu"
git branch -M main
git remote add origin https://github.com/<your-account>/Hawaya.git
git push -u origin main
```

## Moodle submission

Upload a short screen recording of the demo above, plus this text:

```text
Sprint 1 – Yousif Aldoy (202404213) – Hawaya, Section 04 Group 2
Work this sprint: Starter kit: project, tab bar, shared data and Developer menu.
I set up the GitHub repo and the Xcode project, and wrote the shared files the whole team builds on: the data types, sample data, colours, buttons, the tab bar and a Developer menu where everyone can open their own screens.
Code: <link to my pull request or commits on GitHub>
Documentation: Docs/Sprint1-Yousif.md in the repo
Next sprint: F1 Sign-up and interest onboarding.
```

## Questions the tutor may ask

**Why put the data types in one shared file?**  
So all five of us use the same Activity type. If each person made their own, the screens couldn't pass activities to each other in Sprint 4.

**Why sample data instead of a database?**  
It lets every feature run and be demoed on its own from week 1. The tutor confirmed no payments or server are needed; booking only reserves a place.

**What does `Identifiable` do?**  
It gives each item an `id`, so `ForEach` and `List` can track which row is which when the data changes.
