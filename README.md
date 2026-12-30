# Daybook

An iPhone day planner with an AI chat, built on [AI Connect](https://github.com/tensorpass/aiconnect).
The chat's tools are written in Swift and run on the phone, so there is no tool server.

**Status: early version.** All four tools answered real questions in the iOS simulator through a TensorPass account.
It has not run on a physical iPhone yet.

| The AI asks before it adds | It answers from the calendar | The day list, in dark mode |
|---|---|---|
| <img src="docs/screenshots/confirm.png" width="240" alt="A sheet titled Add event, with a walk tomorrow at 3 pm and the buttons Don't add and Add"> | <img src="docs/screenshots/answer.png" width="240" alt="The chat lists the free times tomorrow afternoon and says the walk was added"> | <img src="docs/screenshots/day.png" width="240" alt="The day list in dark mode, showing four events today"> |

Taken in the simulator with sample events.

The strip at the top shows what is next today. Tap it for today's and tomorrow's events.

| Tool | What it does | Asks first |
|---|---|---|
| `list_events` | Lists events for up to 31 days | No |
| `find_free_time` | Finds the gaps in one day | No |
| `add_event` | Adds a calendar event | Yes |
| `add_reminder` | Adds a reminder | Yes |

Every write waits for a native confirmation sheet, so the model can propose a change but cannot make one.

## How it works

1. A SwiftUI app shows the chat page in a `WKWebView`.
2. `PhoneToolSource` (`web/src/phoneTools.ts`) implements the SDK's `ToolSource` and passes each call to Swift.
3. `ToolBridge` accepts calls only from the chat page's own origin, and `CalendarTools` answers them with EventKit.
4. The sign-in window opens as a second web view in a sheet, so the chat page stays loaded behind it.

## Folders

```
web/                  The chat page (React, AI Connect)
ios/Daybook/
  App/                Entry point, main screen, settings
  Features/
    Chat/             The web view and the sign-in window
    Confirmation/     The sheet that asks before any write
    Day/              The today strip and the two-day list
  Tools/              The bridge and the four tools the AI can call
  Shared/             Colours and text scaling
  Debug/              Sample events, debug builds only
ios/DaybookTests/     Unit tests, in matching folders
docs/screenshots/     The pictures above
```

## Run it

Needs Xcode 26 and Node.js 22 or later.

```bash
cd web && npm install && npm run dev
```

Then open `ios/Daybook.xcodeproj` and run it on an iOS 18 or later simulator.
Add the launch argument `-seedSampleEvents YES` to create a calendar of sample events (debug builds only).
Add `-showToolChecks YES` for buttons that call each tool without an AI account.

To offer Sign in with TensorPass, copy `web/.env.example` to `web/.env.local` and add your site key.

## Accessibility

- Follows light and dark mode, in the native views and in the chat.
- Native text follows the phone's text size. The chat scales with it, up to 1.6 times.
- Each event reads as one sentence in VoiceOver, and the calendar's name backs up its colour.

## Test

```bash
cd ios && xcodebuild test -scheme Daybook -destination 'platform=iOS Simulator,name=iPhone 17'
```

## Privacy

Events the AI asks for are sent to the AI account you sign in with. TensorPass's free answers are turned off.

## License

Copyright 2026 Eyob Teklu. Licensed under the [Apache License 2.0](LICENSE).
