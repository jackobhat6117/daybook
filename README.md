# Daybook

An iPhone day planner with an AI chat, built on [AI Connect](https://github.com/tensorpass/aiconnect).
The chat's tools are written in Swift and run on the phone, so there is no tool server.

**Status: early version.** The tools work; a full conversation with an AI account is still to be tested.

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

## Run it

Needs Xcode 26 and Node.js 22 or later.

```bash
cd web && npm install && npm run dev
```

Then open `ios/Daybook.xcodeproj` and run it on an iOS 18 or later simulator.
Add the launch argument `-seedSampleEvents YES` to create a calendar of sample events (debug builds only).
Add `-showToolChecks YES` for buttons that call each tool without an AI account.

## Test

```bash
cd ios && xcodebuild test -scheme Daybook -destination 'platform=iOS Simulator,name=iPhone 17'
```

## Privacy

Events the AI asks for are sent to the AI account you sign in with. TensorPass's free answers are turned off.
