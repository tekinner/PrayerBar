# PrayerBar

A macOS menu bar app that shows the next prayer time, in Turkish or English. There is no account: choose a location
and it calculates the times on the Mac, closely following Diyanet's timetable. Settings also offers nine other calculation
methods, and a notification 5 to 60 minutes before the current prayer's time ends.

The menu bar text turns orange 45 minutes before the next prayer and red 15 minutes before it.

## Install

Needs only macOS 14 or later, not Xcode. Installing a newer version the same way updates the app and keeps your settings.

**With Terminal**, paste this line and enter your Mac password when asked:

```sh
curl -fL https://github.com/tekinner/PrayerBar/releases/latest/download/PrayerBar.pkg -o /tmp/PrayerBar.pkg && sudo installer -pkg /tmp/PrayerBar.pkg -target /
```

**Without Terminal**, download [PrayerBar.pkg](https://github.com/tekinner/PrayerBar/releases/latest/download/PrayerBar.pkg)
and open it. The package isn't signed with a paid Apple developer account, so macOS blocks it the first time. Open System
Settings > Privacy & Security, scroll down and click Open Anyway.

PrayerBar then appears in the menu bar. Click it, open Settings, and search for your city or choose "Use My Location".

To uninstall, quit PrayerBar and move it from Applications to the Trash.

## For developers: build it yourself

You don't need this to use the app. Building needs Xcode 16 or later. Open `PrayerBar.xcodeproj` and press Cmd-R. The first build downloads the Adhan library from
GitHub. There is no Dock icon; look for the moon in the menu bar.

`scripts/package.sh 1.2.3` builds the installer. To publish a release, create one on GitHub with a new
tag such as `v1.2.3`. GitHub Actions then tests and builds that version and adds the installer in about three minutes.

## Layout

- `PrayerBar/`: the app (SwiftUI, location search)
- `PrayerCore/`: calculation, language and tests, no UI. Run `swift test` in that folder.
- `scripts/`: builds the installer
- `docs/Calculation.md`: the rules used and how close they come to Diyanet

## Good to know

- Only choosing a location needs the internet, because Apple looks up the place. Everything else works offline.
- Reminders need notifications to be allowed. They are planned 7 days ahead, so they still come if the app has quit, but
  open it at least once a week. A sleeping Mac may show them late.
- Times are shown on the chosen location's clock.
- With the Diyanet method, north of about 44°, summer Fajr and Isha are approximate, and the menu says so when that applies.
- Both languages live in `PrayerCore/Sources/PrayerCore/Language.swift` and in `text("Türkçe", "English")` calls.

## Credits

Not an official Diyanet app, and not affiliated with Diyanet. Prayer times are calculated with
[Adhan](https://github.com/batoulapps/adhan-swift) by Batoul Apps (MIT license).

## License

MIT, see [LICENSE](LICENSE). The license doesn't cover `PrayerCore/Tests/PrayerCoreTests/official-times.json`, a small
sample of times published by Diyanet that is used only for testing.
