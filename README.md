# Kinescope iOS Swift player SDK

iOS SDK for [Kinescope](https://kinescope.io/) video: player, vertical Shorts feed, and offline downloads with DRM (FairPlay) in one Swift package.

## Key features

- **Player:** VOD and live, FairPlay DRM, quality choice with Audio only, speed, subtitles with search, chapters, server watermark, poster and colours, fullscreen on rotate, Picture-in-Picture, Now Playing, keyboard shortcuts
- **Live:** live indicator with return to the edge, quality from the stream, protected live, the awaiting cover before the start
- **Offline:** HLS downloads with persistent FairPlay keys, a chosen quality, playback without a network
- **Shorts:** vertical swipe feed from a project or folder, with its own look config
- **Analytics:** Kinescope events, your own delegate, `doNotTrack`

## Installation

```swift
.package(url: "https://github.com/kinescope/ios-kinescope-player.git", exact: "1.0.8")
```

| Product | What is inside | Import |
| --- | --- | --- |
| `KinescopeSDK` | Player, live, offline downloads with FairPlay, Kinescope API | `import KinescopeSDK` |
| `KinescopeShorts` | Everything in `KinescopeSDK` plus the vertical Shorts feed | `import KinescopeSDK` and `import KinescopeShorts` |

Add one of them to the app target, not both. For a library that links the SDK into itself, such as a React Native pod (`spm_dependency`), the same two come as static products: `KinescopeSDKStatic` and `KinescopeShortsStatic`. Deployment target is iOS 15. There is no tvOS target. See [docs/installation.md](docs/installation.md).

CocoaPods (`:git` and `:tag`) ships the player only; Shorts are Swift Package Manager only. CocoaPods Trunk stops accepting new versions on 2 December 2026, so `pod 'KinescopeSDK', '~> 1.0'` does not get later releases. Details, including the `post_install` block for iOS 15, are in [docs/installation.md](docs/installation.md).

For Picture in Picture, turn on the Background Modes capability with Audio, AirPlay, and Picture in Picture (`UIBackgroundModes` → `audio`). See [docs/picture-in-picture.md](docs/picture-in-picture.md).

---

## Documentation

### Getting started

| Topic | File |
|-------|------|
| Features | [docs/features.md](docs/features.md) |
| Installation | [docs/installation.md](docs/installation.md) |
| Quick start | [docs/quick-start.md](docs/quick-start.md) |
| Demo app | [docs/demo-app.md](docs/demo-app.md) |

### Player

| Topic | File |
|-------|------|
| Player options | [docs/player-options.md](docs/player-options.md) |
| Customization (poster, colours, custom button) | [docs/customization.md](docs/customization.md) |
| Live | [docs/live.md](docs/live.md) |
| Local / downloaded playback | [docs/local-playback.md](docs/local-playback.md) |
| Fullscreen | [docs/fullscreen.md](docs/fullscreen.md) |
| Picture-in-Picture | [docs/picture-in-picture.md](docs/picture-in-picture.md) |
| Player chrome (seek bar, zoom, gestures) | [docs/player-chrome.md](docs/player-chrome.md) |
| Settings menu (gear → Quality, Speed, Scale…) | [docs/settings-menu.md](docs/settings-menu.md) |
| Subtitles and captions search | [docs/subtitles-and-settings.md](docs/subtitles-and-settings.md) |
| Analytics | [docs/analytics.md](docs/analytics.md) |

### Kinescope API

| Topic | File |
|-------|------|
| Player templates REST API | [docs/kinescope-api.md](docs/kinescope-api.md) |

### Offline

| Topic | File |
|-------|------|
| HLS download, FairPlay keys, what stays online | [docs/offline-downloads.md](docs/offline-downloads.md) |

### Shorts (vertical feed)

| Topic | File |
|-------|------|
| Add and open the feed (`KinescopeShortsViewController`) | [docs/quick-start.md](docs/quick-start.md#shorts) |
| Look (`KinescopeShortsUIConfig`) | [docs/customization.md](docs/customization.md#shorts) |
| Download a video from the feed | [docs/offline-downloads.md](docs/offline-downloads.md#download-a-short) |

### Changelog

See [CHANGELOG.md](CHANGELOG.md).
