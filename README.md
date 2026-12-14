# Giza

A PS3/PSP XMB recreation that plays YouTube Music — a Limusic for jailbroken iPhone.

Search, radio, queue and favourites work signed out. Signing in unlocks Liked on YouTube.
Audio is fetched to disk (googlevideo only answers closed byte ranges) and played locally,
so playback, downloads and offline listening share one path. Everything works in portrait
and landscape.

## Install (iPhone 8 Plus, iOS 16, palera1n rootless)

Grab the latest release:

- `Giza-rootless.deb` — install with Sileo/Filza, then `uicache -a`
- `Giza.ipa` — install with any unsigned loader (AppSync Unified, TrollStore where supported)

## Screenshots

Landscape:

| XMB | Now Playing |
| --- | --- |
| ![Giza XMB in landscape](docs/screenshots/landscape-xmb.png) | ![Giza Now Playing in landscape](docs/screenshots/landscape-nowplaying.png) |

## Use

- Swipe left/right: category
- Swipe up/down: items (past the end closes the list)
- Tap: open
- Hold: options pullout (download, remove download)
- Swipe right: back out of a page

Player: big prev / play / next, with queue, radio, download and favourite beneath.
The queue opens as a bottom drawer over the player.

## Build

Needs macOS with Xcode 16.4+ and `xcodegen`:

```sh
brew install xcodegen
xcodegen generate
open Giza.xcodeproj
```

CI does the same on a `macos-15` runner and produces the IPA and both debs.

## Notes

- This uses YouTube's private API, is not affiliated with YouTube, and can break at any time.
- Downloads are copies for personal offline use; you are responsible for what you keep.
- Like Limusic, it strips ads by never requesting them.

## License

MIT for now; GPL-3.0 once Limusic/SimpMusic code is ported.
