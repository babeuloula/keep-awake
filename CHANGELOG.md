# Changelog

All notable changes to KeepAwake. This file is generated from the commit history by the release workflow
(`scripts/generate-changelog.sh`): do not edit it by hand. Versions follow [SemVer](https://semver.org).

## [0.1.0](https://github.com/babeuloula/keep-awake/releases/tag/v0.1.0) - 2026-12-05

### Features

- configurable duration for the Control Center control (KA-36) ([#34](https://github.com/babeuloula/keep-awake/pull/34))
- PayPal donation link in the settings and READMEs ([#33](https://github.com/babeuloula/keep-awake/pull/33))
- hide the menu bar icon when inactive and show the time left next to it (KA-34, KA-35) ([#32](https://github.com/babeuloula/keep-awake/pull/32))
- app icon drawn in code, used by the Dock, Finder and controls gallery (KA-33) ([#31](https://github.com/babeuloula/keep-awake/pull/31))
- Homebrew cask generated and pushed to the tap on each release (KA-30, KA-31) ([#29](https://github.com/babeuloula/keep-awake/pull/29))
- debug-only developer menu, checked absent from release builds (KA-28) ([#26](https://github.com/babeuloula/keep-awake/pull/26))
- welcome window on first launch (KA-27) ([#25](https://github.com/babeuloula/keep-awake/pull/25))
- settings window for login item, safeguards and notifications (KA-25) ([#24](https://github.com/babeuloula/keep-awake/pull/24))
- launch at login through SMAppService (KA-26) ([#23](https://github.com/babeuloula/keep-awake/pull/23))
- notify when a timer or a guard stops the session (KA-24) ([#22](https://github.com/babeuloula/keep-awake/pull/22))
- session lock guard (KA-23) ([#21](https://github.com/babeuloula/keep-awake/pull/21))
- low battery guard and session guardian (KA-22) ([#20](https://github.com/babeuloula/keep-awake/pull/20))
- Stay Awake control toggle driven by the core intent handler (KA-18) ([#18](https://github.com/babeuloula/keep-awake/pull/18))
- launch the agent with the request when the control is used while it is not running (KA-20) ([#17](https://github.com/babeuloula/keep-awake/pull/17))
- app/extension protocol behind core ports, URL requests (KA-19) ([#16](https://github.com/babeuloula/keep-awake/pull/16))
- stay out of the Dock, open settings on relaunch, single instance (KA-17) ([#15](https://github.com/babeuloula/keep-awake/pull/15))
- menu bar app with status, on/off, timer presets and remaining time (KA-14, KA-15, KA-16) ([#14](https://github.com/babeuloula/keep-awake/pull/14))
- stop an expired timed session when the Mac wakes up (KA-13) ([#13](https://github.com/babeuloula/keep-awake/pull/13))
- session lock detection with fast user switching (KA-12) ([#12](https://github.com/babeuloula/keep-awake/pull/12))
- power source and battery level monitor (KA-11) ([#11](https://github.com/babeuloula/keep-awake/pull/11))
- localized reason on the IOKit assertions (KA-10) ([#10](https://github.com/babeuloula/keep-awake/pull/10))
- session timer driven by the injected clock (KA-8) ([#9](https://github.com/babeuloula/keep-awake/pull/9))
- session state machine (KA-7) ([#8](https://github.com/babeuloula/keep-awake/pull/8))
- core ports, TestClock and fakes (KA-9) ([#7](https://github.com/babeuloula/keep-awake/pull/7))
- session models (KA-6) ([#6](https://github.com/babeuloula/keep-awake/pull/6))
- release workflow publishing an ad hoc signed universal archive (KA-29) ([#5](https://github.com/babeuloula/keep-awake/pull/5))
- control center feasibility prototype with ad hoc signing (KA-1) ([#4](https://github.com/babeuloula/keep-awake/pull/4))
- architecture check ensuring KeepAwakeCore only imports Foundation (KA-5) ([#3](https://github.com/babeuloula/keep-awake/pull/3))
- FR/EN string catalogs and translation check in CI (KA-4) ([#2](https://github.com/babeuloula/keep-awake/pull/2))
- project structure, lint and CI (KA-2, KA-3) ([#1](https://github.com/babeuloula/keep-awake/pull/1))

### Bug fixes

- ask for the control duration when adding it; make install refreshes icon caches ([#35](https://github.com/babeuloula/keep-awake/pull/35))
- open app windows in front with a Dock icon while they are open (KA-37) ([#30](https://github.com/babeuloula/keep-awake/pull/30))

### Documentation

- English-first README with a link to the French version ([#28](https://github.com/babeuloula/keep-awake/pull/28))
- complete FR/EN README with screenshots (KA-32) ([#27](https://github.com/babeuloula/keep-awake/pull/27))

### Maintenance

- one-click release workflow with generated changelog ([#36](https://github.com/babeuloula/keep-awake/pull/36))
- control reload on every session transition and simultaneous activation (KA-21) ([#19](https://github.com/babeuloula/keep-awake/pull/19))
- initial commit

