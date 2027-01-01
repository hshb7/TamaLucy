# TamaLucy for iPhone and Mac

The same app as the website, wrapped as real iPhone and Mac apps. One Xcode project,
two apps, and the same fox on both (her mailbox code signs her in on each).

## iPhone

The iPhone app can do things a website can't:

- **The fox in the Dynamic Island** (and on the lock screen) with a live countdown
  while she focuses. Needs an iPhone with a Dynamic Island (iPhone 14 Pro and later,
  every iPhone 15 and later); other iPhones show it on the lock screen.
- **Her fox on the home screen.** A small or medium widget: the fox in its outfit in front
  of her wallpaper (or a colour), with today's focus, a class's hours, days to her next
  exam, her streak or her acorns, plus a line she writes herself. She styles it in the app
  (Settings → *your widget*, or Decor), and the Dynamic Island uses the same style.
- **Her distracting apps locked during focus** (not in v1.0; see [Screen Time](#screen-time-v11)).
  She picks them once (Settings →
  *block distracting apps*). While the timer runs they open to a fox screen instead:
  *"Mochi is studying ✿ … back to studying"*. *"use it anyway"* unlocks the app and
  ends the session, and the fox is sad when she comes back. Other apps (her readings,
  notes) keep working.

The widget and the Dynamic Island need iOS 17 or later; the Mac app, macOS 14 (Sonoma) or later. Blocking apps uses Apple's Screen Time: she approves it with Face ID, and the app never sees
which apps she uses.

Everything else (the fox, acorns, letters, syncing) is the web app inside, so it's the
same fox as on her Mac.

## Mac

On a Mac she studies in other apps (Word, PDFs, Westlaw), so nothing gets locked.
Instead:

- **The fox at the notch.** During a focus session a little black island sits either
  side of the notch, like the iPhone's Dynamic Island: the fox in its outfit on the
  left, the countdown on the right. Hover it and it opens up: what she's working on, the
  progress, when it ends, and a button into the app; click it any time to open TamaLucy.
  When the time's up it opens on its own for a moment and says so. Between sessions it's
  invisible, and a hover over the notch peeks the fox with today's focus. A Mac without
  a notch gets the same pill at the top centre of the screen, during sessions only. It can
  be switched off from the menu bar fox (*Fox at the Notch*).
- **Her fox on the desktop.** The same widget as the iPhone's (small or medium), on the
  desktop or in Notification Center: the fox in her style with today's focus, a class,
  the next exam, her streak or acorns, and her own line. While a session runs it counts
  it down instead, and says *done!* when the timer's up.
- **The fox and a countdown in the menu bar** for the whole session, plus minutes left
  on the Dock icon. Click the fox for *Open TamaLucy*, *Keep Window on Top* (a little
  study buddy in the corner of her screen) and *Fox at the Notch*.
- **A fox over her distracting apps.** She picks them once (Settings → *distracting
  apps*). During focus, opening one brings up a floating fox: *back to studying* hides
  the app, *use it anyway* ends the session. Staying in the app for 20 seconds ends it
  too. The app only notices the apps she picked, and only during focus.
- **"Time's up!" notifications**, even with the window closed: TamaLucy keeps running in
  the menu bar.

## What's in here

```
project.yml        the Xcode project, described for XcodeGen (APP_ID + team are here)
screen-time.yml    the same project plus app blocking (Screen Time)
ExportOptions.plist  how the TestFlight workflow signs and uploads
App/               the iPhone app: a full-screen web view + FocusBridge (Dynamic Island, haptics) and ScreenTime (blocking)
Mac/               the Mac app: window, menu bar fox (FocusCenter), the island at the notch, the fox over distracting apps
Widget/            the home screen / desktop widget and the Live Activity (Dynamic Island + lock screen)
WidgetMac/         the Mac's widget bundle (the widget itself is shared with the iPhone's)
Shield/            the fox screen on a blocked app
ShieldAction/      its buttons ("back to studying" / "use it anyway")
Monitor/           unlocks her apps when time's up, even if TamaLucy was closed
Shared/            code and fox images shared between them
```

The web app talks to both native sides through `src/native.ts`.

## Build it and put it on her phone

You need a Mac with **Xcode 15 or later**, your **paid Apple Developer account**, and
**Node 20+**.

1. **Install the tools** (once):
   ```bash
   brew install xcodegen        # https://brew.sh if you don't have Homebrew
   ```
2. **Build the web app** from the repo folder (the iPhone app bundles it):
   ```bash
   npm install
   npm run build
   ```
   If you keep personal letters in `src/gift.local.ts`, this is the build that includes them.
3. **Set your ids** in `ios/project.yml` (they're filled in; change them to build under another account):
   - `APP_ID`: your own reverse-DNS id, e.g. `com.yourname.tamalucy`
   - `DEVELOPMENT_TEAM`: your Team ID (developer.apple.com → Account → Membership details)
4. **Generate and open the project:**
   ```bash
   cd ios
   xcodegen
   open TamaLucy.xcodeproj
   ```
   (`npm run ios` does steps 2 and 4 in one go.)
5. **Run it on her iPhone.** Plug her iPhone into the Mac, pick it as the run
   destination at the top of Xcode, and press ▶. Signing is automatic: Xcode registers
   the app, its widget and the App Group they share for you. The first time, her iPhone asks to turn on **Developer Mode** (Settings →
   Privacy & Security → Developer Mode) and restarts.
6. **On her phone:** open TamaLucy, sign in with her mailbox code (first screen →
   *"i already have my fox on another device"*). Start a focus session and the fox moves into the Dynamic Island.
7. **The widget:** touch and hold the home screen → **+** → search *TamaLucy* → small or
   medium → *Add Widget*. It updates whenever she opens the app.

An app installed from Xcode like this keeps working for a year (your development
profile's lifetime). Run it from Xcode again to renew it, or to update it after you
change the web app (`npm run build` first).

## The Mac app

Same project, same `APP_ID` and team (the Mac app's id is `APP_ID.mac`, its widget's
`APP_ID.mac.widget`; they share an App Group named after your Team ID, which Xcode
sets up with automatic signing). It needs macOS 14 (Sonoma) or later.

1. **Try it on your Mac:** at the top of Xcode pick the **TamaLucyMac** scheme and
   **My Mac**, then press ▶. Sign in with her code (or set up a test fox), pick a couple
   of distracting apps in Settings and start a focus session: the fox appears in the menu
   bar and at the notch, and opening one of those apps brings up the fox.
2. **Give it to her:** with the **TamaLucyMac** scheme selected, Product → **Archive**.
   In the window that opens: **Distribute App** → **Direct Distribution**. Xcode signs it
   with your Developer ID and has Apple notarize it (a few minutes), then **Export** saves
   `TamaLucy.app`. Zip it and AirDrop/send it to her Mac. She drags it into Applications
   and opens it like any app, with no warnings and no App Store needed.
3. **On her Mac:** open TamaLucy, sign in (first screen), Settings → **distracting
   apps** → choose apps, and allow notifications when asked.
4. **The widget:** right-click the desktop → **Edit Widgets…** → search *TamaLucy* →
   drag the small or medium one onto the desktop (or into Notification Center) → *Done*.
   It updates whenever she opens the app. (If it doesn't appear in the list, open
   TamaLucy once first, or log out and in: macOS lists a new app's widgets lazily.)

To update it later: `npm run build`, Archive and export again, send the new app.

## TestFlight and the App Store

[`.github/workflows/ios-testflight.yml`](../.github/workflows/ios-testflight.yml) builds the
iPhone app and uploads it to TestFlight on every push to the main line, or on demand
(Actions → *iOS TestFlight* → *Run workflow*). The build number is the workflow's run
number, so each upload gets its own.

**Set it up once:**

1. **The app record.** App Store Connect → Apps → **+** → New App: iOS, bundle id
   `com.hshb7.tamalucy`. If the bundle id isn't in the list, register it first at
   developer.apple.com → Identifiers.
2. **An API key.** App Store Connect → Users and Access → Integrations → App Store Connect
   API → Team Keys → **+**, with the **Admin** role (Apple lets only Admin keys sign for the
   App Store this way). Download the `.p8`; Apple offers it only once.
3. **Three repository secrets** (GitHub → Settings → Secrets and variables → Actions):

   | secret | what goes in it |
   |---|---|
   | `APP_STORE_CONNECT_KEY_ID` | the Key ID, from the key's row |
   | `APP_STORE_CONNECT_ISSUER_ID` | the Issuer ID, above the list of keys |
   | `APP_STORE_CONNECT_PRIVATE_KEY` | the whole `.p8` file, `BEGIN` and `END` lines included |
4. **A device on the team.** The archive step signs with a development profile, and Apple
   makes one only if the team has at least one iPhone registered (running the app from
   Xcode once does it).

Then add testers in App Store Connect → TestFlight. Builds last 90 days; upload a new one to
keep going. In the listing, both the privacy policy and support URL are
<https://hshb7.github.io/TamaLucy/privacy/> (the page is `public/privacy/index.html`). If you
change what the app collects, update that page, `App/PrivacyInfo.xcprivacy` and the App
Privacy answers in App Store Connect together.

**When something goes wrong:**

- *"Your team has no devices"* → step 4.
- *"Cloud signing permission error"* → the key isn't an Admin key.
- *"maximum number of certificates"* → each run starts on a clean Mac and makes a new
  development certificate. Revoke the old *Created via API* ones at developer.apple.com →
  Certificates.
- *"train version … is closed"* → that version is already on the App Store: raise
  `MARKETING_VERSION` in `project.yml`.

## Screen Time (v1.1)

Version 1.0 has no app blocking. Apple treats Screen Time as sensitive, and refuses TestFlight
and App Store uploads that use it until it approves the **Family Controls (Distribution)**
entitlement. The code is all here, behind the `SCREEN_TIME` flag: `screen-time.yml` adds
the flag, the entitlement and the three extensions on top of `project.yml`. In a build without
it, the app hides the *block distracting apps* setting.

- **On your own phone, from Xcode, any time:** `xcodegen --spec screen-time.yml` instead of
  `xcodegen` in step 4 above. Then Settings → **block distracting apps** → choose apps.
- **For the App Store:** request the entitlement at
  <https://developer.apple.com/contact/request/family-controls-distribution> for `APP_ID`,
  `APP_ID.shield`, `APP_ID.shield-action` and `APP_ID.monitor` (not `.widget`). Once it's
  approved, change `xcodegen` to `xcodegen --spec screen-time.yml` in the workflow.

## What the apps ask permission for

Each of these is asked for the first time she uses the matching setting, never
before, and the apps work without any of them.

| | iPhone | Mac |
|---|---|---|
| **Calendar** (settings → your calendar) | Calendars, full access (EventKit) | Calendars (EventKit) + the `calendars` sandbox entitlement |
| **Music** (settings → music with the timer) | Media & Apple Music (MediaPlayer, her library's playlists) | Automation: "TamaLucy wants to control Music / Spotify" (AppleScript; `automation.apple-events` + a temporary exception for those two apps in `Mac.entitlements`) |
| **Notifications** (settings → notifications) | Notifications | Notifications |
| **Camera** (*take photo* for the wall or the study buddy) | Camera | not used |

The usage descriptions live in `project.yml`, so after pulling a change to it
run `xcodegen` again before building. The Mac app is not on the App Store, so
the Apple-events exception is fine; an App Store build would need Music's
scripting access group instead.

## Troubleshooting

- **"the web app isn't built yet"** when building → run `npm run build` in the repo folder.
- **Signing errors about Family Controls or App Groups** → check `DEVELOPMENT_TEAM` is your
  paid team, then in Xcode select each target → *Signing & Capabilities* → *Try Again*.
- **The widget shows a plain fox** → open TamaLucy once (it sends the widget its style and
  pictures). Still plain? The app and the widget must share the App Group: select the
  FocusWidget target → *Signing & Capabilities* and check *App Groups* lists `group.<APP_ID>`.
- **No fox in the Dynamic Island** → Settings → TamaLucy → *Live Activities* on. On iPhones
  without a Dynamic Island it appears on the lock screen.
- **"choose apps" does nothing** (Screen Time builds) → Screen Time must be allowed: Settings → Screen Time →
  on; then try again and approve with Face ID.
- **A blocked app stays locked after "use it anyway"** (Screen Time builds) → open TamaLucy once; it ends the
  session and lifts every block. (A known Screen Time quirk in some builds:
  <https://developer.apple.com/forums/thread/807934>.)
- **Debugging the web part** → on the Mac, Safari → Settings → Advanced → *Show features for
  web developers*, then Develop → her iPhone (or this Mac) → TamaLucy.
- **Mac: no "time's up" notification** → System Settings → Notifications → TamaLucy → allow.
- **Mac: "TamaLucy can't be opened"** on her Mac → it wasn't notarized; export it with
  *Direct Distribution* (step 2 above), not *Custom* → *Copy App*.
