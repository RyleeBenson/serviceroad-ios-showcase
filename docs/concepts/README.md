# Service Road app concepts

Figma file: [Service Road app concepts](https://www.figma.com/design/jPZSCw24QBVW5ILwSyJ38L) (Starter plan, Rylee's drafts).

## What's in the file (2026-11-30)

- **Cover**: still empty. `run-cover.js` builds it.
- **Concepts → iOS section**: 7 screens built and checked:
  - 01 crew day with the load card (Accept / Change);
  - 02 Lock Screen Live Activity;
  - 03 Dynamic Island states (compact, minimal, expanded, overdue);
  - 04 Board;
  - 05 facility listing (LSD, GPS spec grid, bearing strip);
  - 06 Channels;
  - 07 employee Dossier.
- **Renders**: the first test render. The new Gemini renders were placed on Cover. `run-finish-renders.js` moves them to Renders, deletes the two rejected takes and crops the Android one.
- **Still to run**: `run-macos.js`, `run-windows.js` and `run-android.js` build the command center (macOS Night, Windows Paper) and the Android crew day (Night) and Board (Paper).

## Starter plan limits (verified, not guessed)

- **3 pages per file.** That's why the file is Cover / Concepts / Renders, with one Section per platform.
- **1 variable mode.** Night Shift and Paper are `night/*` and `paper/*` variables in one `SR Tokens` collection.
- **20 Figma MCP tool calls per month** on a Starter / View seat. `use_figma` and `get_screenshot` count toward the limit. `generate_image` doesn't (it spends AI credits instead).
  - The limit ran out on 2026-11-30, partway through the build.
  - Figma's docs don't say when it resets.
- **Fonts.** Figma lists SF Pro, but its renderer flags it as missing, so it renders blank. The file uses these stand-ins:
  - Inter for SF Pro and Segoe UI;
  - JetBrains Mono for SF Mono;
  - Barlow Condensed for SF Compressed numerals;
  - Roboto for Android.

## Decision (2026-11-30)

- No upgrade: wait for the MCP quota to reset.
- Make new renders with Gemini in the browser, not with Figma AI credits.

## Resume (about 5 calls)

Each `figma-build/run-*.js` is self-contained. Paste its contents as the `code` of one `use_figma` call on file `jPZSCw24QBVW5ILwSyJ38L`, in this order:

1. `run-macos.js`
2. `run-windows.js`
3. `run-android.js`
4. `run-finish-renders.js`
5. `run-cover.js`

Each script ends with an inline `node.screenshot()`, so the build call is also the visual check. Skip separate `get_screenshot` calls to save quota.

All five pass a syntax check. Only the iOS helpers have actually run against the file. If a script fails, fix only the line it names: a failed `use_figma` call rolls back completely.

## Renders (`renders/`)

All four are Gemini 3.1 Flash Image, made through Figma `generate_image`. They are mood references: the screens in them are generated, so the real UI is the Concepts page.

| File | Notes |
| :--- | :--- |
| `ios-gloved-hand-cab-0400.png` | Small radio brand mark on the mic, and the generated buttons say "Start work / Pause". |
| `macos-dispatch-desk-0430.png` | Second take. The first had a Dell logo. Heavier copper than the 92% neutral rule. |
| `windows-field-office-midday.png` | Monitor rather than laptop. Paper mode reads well. |
| `android-lease-road-dusk.png` | Second take, cropped above the truck's hood badge. The first take's screen read "JOB #1488" and was rejected. |
