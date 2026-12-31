# KeepAwake ☕

🇫🇷 [Version française](README.fr.md)

A native **Control Center** toggle for macOS that keeps your Mac and display awake during long tasks (builds,
downloads, terminal scripts…), like `caffeinate -di`. No administrator rights, no network access.

<p align="center">
  <img src="docs/images/control-center.png" alt="Control Center with the “Stay Awake” control (cup icon)" width="296">
</p>

<p align="center">
  <img src="docs/images/welcome-en.png" alt="Welcome window" width="420">
  <img src="docs/images/settings-en.png" alt="Settings" width="380">
</p>

## Features

- **“Stay Awake” control** in Control Center, which you can pin to the menu bar. On: your Mac and display stay
  awake. Off: normal sleep resumes.
- **Menu bar icon** (shown while KeepAwake is on, with the time left next to it during a timed session; it can stay
  visible at all times in the settings) showing the state (“Normal sleep”, “Awake — indefinitely”, “Awake — 42
  minutes left”) with a menu: Turn On, Turn Off, **Turn On For** 15 min, 30 min, 1 h, 2 h or 4 h.
- **Safeguards**: stops automatically when the battery drops below a threshold (10 % by default, 5 to 50 %) and,
  if you enable it, when the session is locked.
- **Notification** when a session stops on its own (timer ended, safeguard).
- **Launch at login**, welcome window, English and French interface.

### What it does not do

- **No administrator rights**: no `sudo`, no `pmset`, only public IOKit assertions. Check with
  `pmset -g assertions | grep KeepAwake`.
- **No network access**: no analytics, no crash reporting, no update check.
- **No closed-lid mode**: it would require administrator rights. Manual sleep (Apple menu, closing the lid) still
  works during a session.
- If the app quits or crashes, the sleep block goes away with it: your Mac cannot stay awake by mistake.

## Requirements

macOS 26 Tahoe or later, Apple Silicon or Intel.

## Install with Homebrew

```sh
brew install --cask babeuloula/tap/keepawake
```

The cask removes the quarantine attribute, so there is no Gatekeeper prompt. Update with `brew upgrade --cask
keepawake` (the app is quit and restarted cleanly).

## Install from a release

1. Download `KeepAwake-X.Y.Z.zip` from the [releases](https://github.com/babeuloula/keep-awake/releases), unzip it
   and drag **KeepAwake.app** to **Applications**.
2. Optionally check the archive: `shasum -a 256 KeepAwake-X.Y.Z.zip` must match the checksum published with the
   release.

## First launch (Gatekeeper)

KeepAwake is *ad hoc* signed: it is not notarized by Apple (no paid developer account). On first launch, macOS
refuses to open it. To allow it, once:

1. Open KeepAwake (double-click), then dismiss the alert.
2. Open **System Settings → Privacy & Security**, scroll to the Security section, click **Open Anyway** and confirm.

Or, in Terminal:

```sh
xattr -dr com.apple.quarantine /Applications/KeepAwake.app
```

A **welcome window** then offers to launch the app at login and explains how to add the control. The app has no
Dock icon, and its menu bar cup only shows while KeepAwake is on (you can keep it visible in the settings). Opening
the app again (Finder, Spotlight) shows its settings.

## Add the control to Control Center

1. Open **Control Center** and choose **Edit Controls**.
2. Search for **KeepAwake** and add **Stay Awake**.
3. To keep it at hand, pin it to the menu bar (System Settings → Control Center).

**Control not listed?** This is a known macOS Tahoe issue: right-click the desktop, choose **Edit Widgets…**, close
the gallery, then try again.

Turning the control on starts a session (and launches the app if it was not running). Its duration is
**indefinite** by default: macOS asks for it when you add the control, and you can change it later by clicking the
control in **Edit Controls** (15 min, 30 min, 1 h, 2 h or 4 h). You can add several controls, one per duration.

## Settings

Menu bar menu → **Settings…**:

| Setting | Default |
| --- | --- |
| Hide the menu bar icon when KeepAwake is off | on |
| Launch at login | offered in the welcome window |
| Stop when the battery is low (on battery only) | on, 10 % threshold |
| Stop when the session is locked | off |
| Notify when a session stops on its own | on |

The battery safeguard is unavailable on Macs without a battery (iMac, Mac mini…). Notification permission is only
requested when first needed; if you decline, the app works normally.

## Build from source

Requires Xcode 26 or later and [Homebrew](https://brew.sh).

```sh
git clone https://github.com/babeuloula/keep-awake.git
cd keep-awake
make bootstrap        # installs XcodeGen and SwiftLint
make build            # generates the Xcode project and builds a universal Release
make install          # copies it to /Applications and opens it
```

An app built on your own Mac is not quarantined: no Gatekeeper step. `make release-zip VERSION=0.1.0` builds the
same archive as the releases. To work in Xcode: `make project && open KeepAwake.xcodeproj` (the Debug scheme adds a
“Developer” menu to test timers and safeguards without waiting).

## Uninstall

With Homebrew, remove the control from Control Center, then:

```sh
brew uninstall --zap --cask keepawake
```

Manually:

1. Quit KeepAwake from its menu.
2. Remove the control from Control Center (Edit Controls).
3. Delete `/Applications/KeepAwake.app`, then its settings:

   ```sh
   defaults delete fr.babeuloula.keepawake
   ```

Launch at login, if enabled, goes away with the app.

## Troubleshooting

- **My Mac went to sleep anyway**: check that the session was active (`pmset -g assertions | grep KeepAwake`) and
  that no safeguard stopped it (a notification tells you).
- **Logs**: `log stream --predicate 'subsystem BEGINSWITH "fr.babeuloula.keepawake"'`.

## Support

If KeepAwake is useful to you, you can [make a donation on PayPal](https://www.paypal.com/paypalme/jeremyreynaud).

## Contributing

Specification and design docs are written in French: [SPEC.md](SPEC.md) · [Architecture](docs/architecture.md) ·
[Decisions](docs/decisions) · [Testing](docs/testing.md) · [Releasing](docs/release.md) ·
[Changelog](CHANGELOG.md). Code and commits are in English.

## License

Copyright © 2026 Babeuloula. KeepAwake is free software under the [GNU General Public License v3.0](LICENSE): you can
use, modify and share it, provided that any version you distribute comes with its source code under the same license.
