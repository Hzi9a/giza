# Giza

A PS3/PSP XMB recreation that plays YouTube Music — a Limusic for jailbroken iPhone.

M0.5 today: the cross, the wave, the sounds, demo data. Real playback lands in M1.
See [PLAN.md](PLAN.md) for the full scope.

## Install (iPhone 8 Plus, iOS 16, palera1n rootless)

Grab the latest run's files from GitHub Actions (or the release):

- `Giza-rootless.deb` — install with Sileo/Filza, then `uicache -a`
- `Giza.ipa` — install with any unsigned loader (AppSync Unified, TrollStore where supported)

## Build

Needs macOS with Xcode 16.4+ and `xcodegen`:

```sh
brew install xcodegen
xcodegen generate
open Giza.xcodeproj
```

CI does the same on a `macos-15` runner and produces the IPA and both debs.

## Controls

- Swipe left/right: category
- Swipe up/down: items (past the end closes the list)
- Tap: open
- Hold: options pullout
- Swipe right: back out of a page

## License

MIT for now; GPL-3.0 once Limusic/SimpMusic code is ported.
