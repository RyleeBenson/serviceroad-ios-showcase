# OSMOSIS for iPhone, by Service Road

A native SwiftUI app for the phone side of [OSMOSIS](https://serviceroad.ca), Service Road's AI workspace for any kind of business. This is a snapshot of an earlier version, so the pictures and code still use the old name, Service Road Ops. The app isn't released yet. Built with Xcode 27 and the iOS 27 SDK, targeting iOS 26 and later.

<p>
<img src="docs/style-board/A-night-1.png" width="32%" alt="Night theme: owner scoreboard and dispatch board">
<img src="docs/style-board/B-paper-1.png" width="32%" alt="Paper theme for high glare outdoors">
<img src="docs/concepts/screens/study-ios-crew-day-dark-glass.jpg" width="32%" alt="Crew day concept">
</p>

## What it does

- **Crew day.** The day's state at a glance (off shift, on shift, on site, driving, day done), a running shift clock, one large button for the next clock step, and each job as a card with the site, access warnings, Call and Directions.
- **Live Activity.** The shift on the Lock Screen and in the Dynamic Island, through a WidgetKit/ActivityKit extension (`ServiceRoadWidgets`) with a shared model in `Shared/`. It starts with the day, updates on each clock tap and ends at end of day.
- **Dispatch board.** A live scoreboard (trucks out, jobs needing a truck, trucks down), jobs still waiting for a truck, and every truck's run on a timeline with a "now" line.
- **Channels.** The team space (dispatch, shop, safety, office) with threads, replies, job references and unread counts.
- **Facilities map.** Every active facility in view on Apple Maps, each with a full page: contacts, Ask AI, add to a site-visit route, and who else has it planned. The Route tab plans the best driving order.
- **Ask.** Questions answered from the company's own records, limited to what the role may see, with sources.
- **Siri and Shortcuts** (App Intents): "What needs a truck?", "Open the board".
- **Tabs and data by role.** The server enforces every permission; the app only shapes what each role sees.

## Engineering notes

- SwiftUI with `@Observable` state, async/await networking against the shared REST API, and session cookies in the system cookie store.
- A design-token system (`Tokens.swift`, `Theme.swift`) shared with the website's CSS tokens: a Night theme by default, and a Paper theme for direct sun. Motion is critically damped springs with no bounce, plus haptics on actions.
- App Store groundwork: a privacy manifest (no tracking), permission prompts asked only when needed with a screen explaining each one, and export compliance.
- The read-only demo is supported throughout: when the server refuses a write, the app says so ("Demo · not saved").
- The Xcode project uses file-system synchronized groups, so source files don't need project-file edits.

## Build

```bash
xcodebuild -project ServiceRoad.xcodeproj -scheme ServiceRoad \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro' build
```

The sign-in screen offers a no-account demo against a live demo of a fictional company. Release history is in `docs/CHANGELOG.md`.

---

Built by [Service Road](https://serviceroad.ca). This is a cleaned public copy for portfolio review.

© 2026 Service Road. All rights reserved. The source is shared for review, not licensed for reuse.
