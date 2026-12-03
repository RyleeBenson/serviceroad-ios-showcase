# Service Road for iPhone

The crew's day on the phone they already carry. A native SwiftUI app built with Xcode 27 and the iOS 27 SDK (required for App Store uploads from April 2027). It targets iOS 26 or later and talks to the same Service Road Ops API as the web app, with role rules enforced on the server.

## What's in v0.4 (crew side + Live Activity)
- **Crew Today** rebuilt: the day's state big (Off shift, On shift, On site, Driving, Day done), a running shift clock, one big copper button for the next clock step, and each job as a card (time, unit, customer, site, access warnings, Call, Directions).
- **Live Activity** (new `ServiceRoadWidgets` extension, shared model in `Shared/ShiftActivity.swift`): the shift on the lock screen and in the Dynamic Island, with a ticking shift clock, the step (on shift, on site, driving), unit, job, customer and site. It starts on Start day, updates on each tap, and ends on End day.
- **Read-only demo:** the server refuses clock writes for guests, so taps run on the phone only and the app and lock screen say "Demo · not saved". Real accounts use the server's clock taps.

## What's in v0.3 (dispatch: Sleeper x Slack x FieldCap)
- **Look:** black canvas, copper accent, heavy compressed numerals for scoreboards, mono labels, haptics on taps (`Theme.swift`).
- **Board** (owner, dispatcher, office): live scoreboard (trucks out, jobs needing a truck, trucks down), a swipeable strip of jobs still on the wire, and every truck as a card with today's run on a 5am-9pm timeline and a now line. Tap a truck for its run, a job for its details. Data: `/api/ops/board`.
- **Channels:** the Ops team space (#dispatch, #shop, #safety, #office, #announcements) with unread counts, posts with avatars and role tags, job chips, threads and replies. The server refuses writes in the read-only demo and the app shows its message.
- **Today** (office roles) rebuilt as a scoreboard from `/api/ops/home` (fixes raw arrays printing on screen).
- **App Store groundwork:** privacy manifest (`PrivacyInfo.xcprivacy`: no tracking; name, email, precise location, photos and posts for app functionality; UserDefaults CA92.1), NFC usage string, Live Activities flag, export-compliance key, and a Phone access screen that explains each permission and asks only when tapped.
- **Siri and Shortcuts** (App Intents): "What needs a truck?" answers from the live board; "Open the board"; "Open dispatch".

## What's in v0.2
- **Sign-in redesign:** look around the demo as Crew, Sales, Owner, Dispatcher, Office or Customer, or sign in by email code.
- **Tabs by role:** crews get Today and Tickets. Sales, owner, dispatcher and office get Map and Route; non-crew Today is the owner/office brief with key numbers and jobs needing a truck.
- **Map:** every active facility in view on Apple Maps (satellite). Tap one for its whole page: satellite photo, status, operator, Directions, Ask AI, add to route for any day, who else has it planned, contacts (Call, Email) when we work there, our jobs, drilling within 15 km, nearby facilities.
- **Route:** stops for a day, best order by truck routing from a yard, swipe to remove, open the route in Maps.

## v0.1
- **Sign in:** with an emailed code, or "Look around as a crew member" (the read-only Northbound demo, no account).
- **Today:** one big clock button for the next step (Start day, Arrived, Leaving, End day), then each job as a card with Call and Directions (Apple Maps).
- **Tickets:** the crew member's field tickets and where each one stands.
- **Ask:** questions answered from the company's records, within the role, with sources.
- **Me:** who you are, which company, sign out.

## Next (route forward, Phase 4)
- Clock taps with a location point after the location policy is accepted. Today taps go in without location.
- A Live Activity and a widget for shift time and the next check-in, with "I'm OK" from the lock screen (App Intents).
- Writing and signing field tickets offline (SwiftData store plus an outbox), photos with background upload, QR and NFC scans.
- Push for the crew sheet and missed check-ins (APNs).
- Bearer-token sign-in and passkeys instead of the web cookie.
- An app icon.
- Owner v1.1: "Needs a decision" and Home Screen widgets.

## Build and run
```bash
xcodebuild -project ServiceRoad.xcodeproj -scheme ServiceRoad -destination 'platform=iOS Simulator,name=iPhone 18 Pro' -derivedDataPath build CODE_SIGNING_ALLOWED=NO build
```
Debug builds can connect to "This Mac (testing)" (`http://localhost:8794`), which needs the Ops app running locally. Release builds offer the demo and the company workspace only. The no-sign-up demo needs `/api/try`, which is in the Ops app but not deployed yet.

TestFlight and the App Store need an Apple Developer Program account for Service Road (organisation, D-U-N-S number). Rylee's decision; not set up.
