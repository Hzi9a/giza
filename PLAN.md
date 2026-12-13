# Giza — Limusic for jailbroken iPhone, in a PS3/PSP XMB skin

Status: shipped and playable (v0.16.0). The XMB shell, streaming, library, downloads,
lyrics, account, scrobbling, search filters, Home recommendations, Live Activity and the
PS3 player behaviours are in. What remains is listed at the end of this file.

## Goal

A native iOS YouTube Music client with Limusic's feature set and a faithful recreation of the PS3/PSP
Cross Media Bar as its only interface. No Material, no tabs, no desktop chrome: you navigate a cross.

First device: iPhone 8 Plus, iOS 16.x, palera1n rootless (A11 / arm64).
Then: every iPhone on iOS 15+, jailbroken or not (unsigned IPA).

## What "replicated" means

Recreate the XMB *grammar* exactly — layout, motion, wave, sounds, interaction — with our own art.
Sony's icons, fonts (SST) and navigation sounds are copyrighted, so those get redrawn/synthesised to
match, not copied. Everything else (spacing, timing, hierarchy, colour behaviour) is matched 1:1
against reference screenshots, which go in `docs/reference/` before M1.

Reference is PS3 (PSP is the cut-down version of the same grammar). Touch replaces the d-pad:
horizontal swipe = category, vertical swipe = item.

## The XMB spec

Portrait, 414×736 pt, no notch. Values are the target, tuned against screenshots in M1.

**Screen anatomy**
- Full-bleed animated wave, hue drifting slowly (PS3's blue→teal→violet cycle), colour tinted by the
  playing cover once something plays.
- Clock + date, thin weight, top right. 15 s refresh. Nothing else in the chrome.
- Icon row centred at 0.38 H, five columns: `Music`, `Library`, `Downloads`, `Together`,
  `Settings`. 52 pt icons, selected scales to 1.12 with a soft glow, unselected at 0.55 opacity.
  No category caption — the icon *is* the label, as on PS3.
- Item list opens below the selected icon, left-aligned to it, full width to the right margin.
  46 pt rows with a small leading glyph, title, and trailing duration. Selected row = translucent
  gradient bar (white 10% → 0%) with a 2 pt accent edge.
- The cross stays visible: neighbouring category icons remain left and right while the list is open.

**Motion**
- Column change: the whole cross slides with a 220 ms accelerating ease (PS3's signature), neighbours
  blur/fade at the edges, list items restagger in at 25 ms.
- List open/close: items cascade from the icon, 30 ms stagger, 260 ms.
- Page push (album, artist, playlist): slide over the wave, 300 ms; back returns to the same row.
- Now Playing: full screen, cover with soft reflection, thin progress line, and a *vertical* control
  column beside the cover (Play/Pause, Prev, Next, Queue, Lyrics, Download) — the XMB list reused as
  the transport. Swipe down returns to the column.
- Cover art changes crossfade 300 ms. That's the entire motion budget; nothing else animates.

**Wave**
- Layered translucent ribbons drawn in `Canvas` + `TimelineView` (30 fps): five to seven polylines,
  each sum of three sines with drifting phase, additive blend, specular highlight band, soft radial
  vignette. Paused when idle/backgrounded, resumes on touch.
- If A11 can't hold 60 fps or it reads flat, replace the ribbon drawing with a Metal shader; the
  Canvas version is the fallback, not the final word.

**Sound**
- Four synthesised cues via `AVAudioEngine` (no bundled Sony audio): tick (move), confirm (enter),
  back (lower tone), error. 40–60 ms, band-limited noise + short sine, fast decay. Settings toggle.

**Interaction**
- Tap icon/row = enter. Horizontal swipe/tap at screen edge = category. Vertical swipe = list.
  Long-press = options pullout sliding from the right (Play now, Play next, Add to playlist, Download,
  Info) — PS3's triangle menu.
- Empty, offline, and error states are one line of copy inside the column, never modal.

## Feature parity with Limusic

The contract: everything Limusic has, unless marked desktop-only. Tiers set the build order; a tier
does not start until the one above plays on the device.

| Feature | iOS plan | Tier |
| --- | --- | --- |
| Search, browse, home feed | InnerTube `search`/`browse`, preview-as-you-type | 1 |
| Ad-free playback, queue, autoplay radio | `AVPlayer` + `next` endpoint | 1 |
| Playlists, likes, saved albums/artists (local) | JSON store | 1 |
| Synced lyrics, word-by-word, source picker | LRCLIB + Limusic Lyrics + Unison/LyricsPlus APIs, TTML/LRC parser, per-song override | 1 |
| Lock screen, Control Center, background, sleep timer | `MPNowPlayingInfoCenter` + `MPRemoteCommandCenter` | 1 |
| Sign-in, multi-account, library sync, uploads, history, stats | Google device-code flow + Keychain; `browse` mutations | 2 |
| Downloads / offline | URLSession + resume; cache policy | 2 |
| Music videos, live radio, podcasts | same player, video layer | 2 |
| EQ (10-band), crossfade, loudness norm, tempo/pitch/reverb, playback speed | `AVAudioEngine` + `MTAudioProcessingTap`; time-pitch likely download-then-play only | 2 |
| Themes, accent, adaptive colours, font/roundness, languages | XMB theme palette + hue slider; cover palettes | 2 |
| Local files | document picker + Files import | 2 |
| Listen Together rooms | existing relay protocol over WSS (self-host or Tailscale Funnel) | 3 |
| Last.fm, ListenBrainz | OAuth web approve + scrobble rules | 3 |
| Home widget, Live Activity | WidgetKit / ActivityKit, same as Otracker | 3 |
| Karaoke (vocal removal) | CoreML/ONNX UVR model on device; A11 will be slow, experimental | 3 |
| Play Anywhere (desktop pairing) | defer; protocol is internal to Limusic desktop | 3 |
| Discord presence, tray/mini-player | desktop-only, not portable | — |
| CarPlay | needs an Apple entitlement; unsigned apps can't get it — dead end | — |

## Architecture

```
Giza/
  App/          GizaApp.swift, AppState
  XMB/          CrossMediaBar.swift, WaveView.swift, IconRow.swift, ColumnList.swift,
                OptionsPullout.swift, NowPlayingScreen.swift, Sounds.swift, Theme.swift
  InnerTube/    Client.swift, Models.swift, Identities.json, PoToken.swift, Signature.swift
  Audio/        Player.swift, Queue.swift, DSP.swift, Loudness.swift, NowPlaying.swift
  Content/      Search.swift, Browse.swift, Lyrics.swift, Downloads.swift
  Store/        Library.swift, History.swift, Stats.swift
  Net/          Relay.swift, Scrobble.swift
```

- **InnerTube.** `WEB_REMIX` identity + `visitorData`. Two playback strategies behind one protocol:
  a no-attestation identity that returns a direct `audio/mp4` URL (`TVHTML5_SIMPLY`, `VISIONOS`,
  `ANDROID_VR` — whichever is alive), falling back to a hidden `WKWebView` for the BotGuard PO token
  plus the signature cipher and `n` solved in `JavaScriptCore` with the fetched `base.js`.
  AAC only: AVFoundation cannot play Opus/WebM. Re-resolve URLs on 403 (they expire).
- **Player.** `AVPlayer` + `.playback` session. Queue from `next`. Crossfade with two players.
  EQ/normalisation through an `MTAudioProcessingTap`; anything needing a rebuilt audio graph
  (timestretch, reverb) only on downloaded tracks, and that is stated in the UI.
- **Store.** JSON in Application Support; Keychain for tokens. No database until stats need queries.
- **Build.** Copy Otracker's pipeline: `project.yml`, `.github/workflows/build.yml`,
  `scripts/make-deb.py`, `scripts/check-deb.py`, `packaging/entitlements.plist`.
  Outputs: `Giza.ipa`, `Giza-rootless.deb`, `Giza-roothide.deb`, attached on tag.

## Milestones

**M0 — extraction spike.** One screen: search, pick, play, screen locked, on the 8 Plus.
Write `docs/streaming-notes.md` with what each identity returned. Everything hinges on this;
if strategy 1 is dead, the WKWebView + JSC port starts here, before any pixel work.

**M0.5 — XMB shell (parallel, no network).** The cross, the wave, the sounds, the transitions,
driven by bundled demo data. This is what makes or breaks "faithful", and it can be polished while
M0 churns. Test on device via TestFlight-less IPA install.

**M1 — playable.** Real search, playback, queue, autoplay, local playlists/favourites, lyrics,
lock screen, sleep timer, now-playing screen.

**M2 — account and library.** Device-code sign-in, sync, uploads, history, stats, downloads.

**M3 — audio engine.** EQ, normalisation, crossfade, tempo/pitch, playback speed; per-track source
override for lyrics; themes and hue control.

**M4 — everything else.** Video, podcasts, live radio, local files, Listen Together, scrobbling,
widget, karaoke.

**M5 — ship.** iOS 15 pass, arm64e for newer phones, icon/launch art, README, release notes.

## Risks

| Risk | Mitigation |
| --- | --- |
| PoToken requirement spreads to every identity | Strategy 2 designed for it; BotGuard in WKWebView is proven by SimpMusic |
| Signature algorithm churn | JSC runs the live `base.js`, so no hard-coded algorithm |
| Wave looks cheap or tanks fps on A11 | Canvas first, Metal fallback; 30 fps cap; pause when idle |
| XMB fidelity drifts into "inspired by" | Reference screenshots + fixed values in this doc; M0.5 judged side by side |
| Parity table quietly grows | The table is the contract; new rows need a tier and a reason |
| Account bans | Signed-out mode is complete in M1; sign-in optional |
| DSP intractability (streamed timestretch) | Scoped: tap-based gain/EQ/crossfade only, time-pitch on downloads |
| GPL-3.0 porting | App is GPL-3.0, credits SimpMusic/Limusic/NewPipe |

## Open decisions

- Name and bundle id (`app.giza.ios`?).
- Tick/confirm sounds: synthesised in-house (planned) or silent-by-default with a toggle later.
- Downloads as real offline files vs cache-only.
- Six columns: the names above, or leaner (`Music`, `Library`, `Together`, `Settings`).

## Remaining after v0.16.0

Deliberately left out or blocked, with reasons:

| Item | Why it is not in |
| --- | --- |
| Listen Together | Omitted at the owner's request. |
| Play Anywhere (desktop pairing) | Needs the Limusic desktop protocol; not worth reverse-engineering. |
| Equaliser, crossfade, loudness normalisation, tempo/pitch | Would replace the working AVPlayer pipeline with AVAudioEngine + an audio tap. High regression risk for little daily value; revisit only if playback is already stable on hardware for a while. |
| Karaoke (UVR vocal removal) | Needs an ONNX/CoreML model download and inference on an A11; a project of its own. |
| Podcasts / live radio / uploads | Content types that need extra browse endpoints and their own queue semantics. |
| Last.fm | OAuth with per-user API credentials; ListenBrainz already covers scrobbling with a token. |
| Home-screen widget | Needs an App Group to share playback state with the extension; Live Activity already covers the lock screen. |
| Translations | Single-user app; strings are English only. |
