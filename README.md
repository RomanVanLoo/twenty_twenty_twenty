# 👁  20-20-20 Eye Strain

> Hey. Look up.

Your eyes are mostly muscle, and like all muscles they get tired when you stare at the same point for hours. The [20-20-20 rule](https://en.wikipedia.org/wiki/Computer_vision_syndrome#The_20-20-20_rule) is the cheapest fix anyone's invented: every 20 minutes, look at something 20+ feet away for 20+ seconds.

This is the tiniest possible Mac app that pings you to do that. It lives in your menu bar, costs you nothing, and pinkie-promises not to look back at you — no camera, no eye tracking, no analytics, no account, no cloud, no AI, no nothing. Just a little Swift binary that watches the clock and a `launchd` job that makes sure it's there when you log in.

If your screen is unlocked, it assumes you're looking at it. If it's locked or your Mac's asleep, it shuts up. If you need an actual break from the breaks, click the eye and hit Pause.

That's the whole pitch.

## Features

- Lives in the menu bar (eye icon, follows light/dark mode)
- Auto-pauses when your screen locks, display sleeps, or Mac sleeps
- Auto-resumes when you wake/unlock
- Manual pause/resume from the menu
- Auto-starts at every login
- Banner notification that auto-dismisses (configurable in System Settings → Notifications)

## Install

```bash
bash install.sh
```

That script:

1. Compiles the Swift binary
2. Generates the app icon
3. Assembles `TwentyTwentyTwenty.app`
4. Copies it to `~/Applications/TwentyTwentyTwenty.app`
5. Writes a LaunchAgent plist to `~/Library/LaunchAgents/com.romanvanloo.twentytwentytwenty.plist`
6. `launchctl load`s the agent so the eye icon appears immediately

The first time it runs, macOS will prompt for notification permission. **Click Allow.** If you accidentally dismiss the prompt, see Troubleshooting below.

## Uninstall

```bash
bash uninstall.sh
```

Removes the installed app, the LaunchAgent plist, and stops any running instance.

## Menu

Click the eye icon in the menu bar:

- **Next break in MM:SS** — countdown (or `Paused` / `Idle (screen locked)` / `Idle (display asleep)`)
- **Pause** / **Resume** — manually pause tracking
- **Reset Timer** — start the 20-minute countdown over (useful if you just took a break)
- **Send Test Notification** — emit a break notification right now (for testing)
- **Quit** — exit. Launchd will not respawn it; it'll come back on next login.

No keyboard shortcuts — interaction is click-only.

## How it works

| File | Purpose |
| --- | --- |
| `Sources/main.swift` | The entire app — about 180 lines of AppKit + UserNotifications |
| `Resources/Info.plist` | Bundle metadata; `LSUIElement=true` makes it menu-bar-only |
| `generate_icon.swift` | Renders the SF Symbol `eye` into a 10-size `.iconset` |
| `build.sh` | Compiles, runs the icon generator, runs `iconutil`, ad-hoc signs |
| `install.sh` | `build.sh` + install to `~/Applications` + write & load the LaunchAgent |
| `uninstall.sh` | Reverses install |

Key implementation notes:

- Screen lock is detected via `DistributedNotificationCenter` listening for `com.apple.screenIsLocked` / `com.apple.screenIsUnlocked`.
- Display sleep / system sleep are detected via `NSWorkspace.shared.notificationCenter` listening for `screensDidSleep` / `willSleep` (and their wake counterparts).
- A 1 Hz `Timer` ticks elapsed time only while none of those "idle" states are active.
- Notifications go through `UNUserNotificationCenter` with `.banner + .sound` presentation options.
- The LaunchAgent uses `RunAtLoad=true`, `KeepAlive=false` — so it starts at login but doesn't fight you if you Quit manually.

## Useful commands

| What | Command |
| --- | --- |
| Stop this session | `launchctl unload ~/Library/LaunchAgents/com.romanvanloo.twentytwentytwenty.plist` |
| Start again | `launchctl load ~/Library/LaunchAgents/com.romanvanloo.twentytwentytwenty.plist` |
| Check it's running | `launchctl list \| grep twentytwentytwenty` (PID column should be a number, not `-`) |
| View stderr | `cat /tmp/com.romanvanloo.twentytwentytwenty.err.log` |
| View stdout | `cat /tmp/com.romanvanloo.twentytwentytwenty.log` |

## Why a LaunchAgent and not `SMAppService` / a Login Item?

`SMAppService.loginItem` is the modern API but is fussier about code signing. For an unsigned local build, a plain `launchctl` LaunchAgent is the most reliable. If you sign and notarize the app properly, switching to `SMAppService` would be a one-line change.

## License

Personal project — do whatever you want with it.
