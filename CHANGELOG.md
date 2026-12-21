## 1.0.8

### Added

- Turning the phone to landscape over a page that stays upright (its controller is portrait only, as in the example app or a Flutter host) opens fullscreen with the same turn animation as the fullscreen button, onto the side the phone is turned to. Before, such a page did not open fullscreen on rotation, and a page that rotated itself showed the plain system rotation

### Fixed

- Leaving fullscreen with the phone upright or turned back, the system turned the picture upright in the middle of the screen, and it then floated up to the page. It now turns, shrinks and moves to its place in one motion, as on the way in
- Captions stood apart from the picture, rewrapped and clipped, while it turned or grew into fullscreen and while it turned and shrank back: they are hidden for the transition and fade in once the player has landed
- The home indicator showed for a moment as fullscreen opened or turned: the fullscreen controller now asks for it hidden before its first frame and on every turn, and defers the bottom-edge gesture
- Leaving fullscreen in a host that lays out its page a few frames late (Flutter, React Native): the video glided to the player's old place, then jumped to the right one. It now waits until the place stops moving (a few frames, at most about 0.4 s) before gliding back

## 1.0.7

### Added

- `reloadSubtitles(completion:)`: updates the subtitle list without restarting the video
- `setShowsPoster(_:)` and `setShowsPosterOnVideoChange(_:)` in the player layout: turn the poster off, or show it while the next video loads
- `setAnimatesFullscreen(_:)` in the player layout: `false` switches fullscreen without animation
- `setOptionsCollapseTimeout(_:)` in the control panel: the buttons behind "…" fold back after 5 seconds without a tap, `nil` keeps them open
- `player(lostInlineContainerOf:)`, `playerDidOpenCaptionSearch()` and `playerDidCloseCaptionSearch()` delegate calls

### Changed

- Fullscreen animates: the video grows from its place on the page and shrinks back, turning a quarter for a landscape video. The controls stay hidden until a tap
- Fullscreen is presented over the app's screens: a SwiftUI `NavigationStack` keeps its path
- Subtitle track names are in the device language
- Caption text scales with the player's size; in fullscreen it is larger and its lines run across the screen
- The next video in the same view stays black until its first frame

### Fixed

- The buttons behind "…" no longer fold back on their own while you pick one, and stay open after a menu opened from them
- No black flash or crash on leaving fullscreen
- Turning the phone on a screen that rotates no longer breaks the fullscreen picture
- The replay button stays after fullscreen opens or closes at the end of a video
- The controls hide by themselves when playback starts from code
- No play/pause morph when switching videos
- Faster video start; the FairPlay certificate is fetched once per app run
- A malformed subtitle track no longer drops the whole list
- Control gradients, the "…" buttons and the watermark follow the player while it is resized

## 1.0.6

- Static products `KinescopeSDKStatic` and `KinescopeShortsStatic` in `Package.swift`, for hosts that link the SDK into a static library, such as a React Native pod with `spm_dependency`. The dynamic products are unchanged

## 1.0.5

- Live broadcasts with DRM: improved playback of protected live streams
- `KinescopeDashboard` is renamed to `KinescopeApiHelper` (and `KinescopeDashboardError` to `KinescopeApiHelperError`). The old names still compile, marked deprecated
- Example app: reworked

## 1.0.4

### Added

- Fullscreen on rotate as its own setting: `KinescopePlayerViewConfiguration.builder().setFullscreenOnRotate(_:)`. Unset, rotation follows the fullscreen button, as before. Portrait videos stay inline on rotation. Leaving fullscreen by the button while the phone is still landscape does not open it again until the phone has been upright
- Fullscreen from code: `exitFullscreen()`, `isFullscreen`, and `KinescopeVideoPlayerDelegate.playerDidEnterFullscreen()` / `playerDidExitFullscreen()`
- Viewer ID in analytics: `KinescopePlayerConfig(externalId:)` and `KinescopeVideoPlayer.externalId`, sent with every event as `Session.ExternalID`, like `externalid` in the web embed
- Turn analytics off: `KinescopePlayerConfig(doNotTrack:)` and `KinescopeVideoPlayer.doNotTrack`, like `dnt` in the web embed
- Autopause: `KinescopePlayerConfig(autopause:)` and `KinescopeVideoPlayer.autopause`. A player that starts pauses the others that have it on
- Background playback: `KinescopePlayerConfig(allowsBackgroundPlayback:)` and `KinescopeVideoPlayer.allowsBackgroundPlayback`. Needs the `playback` audio session category and the background audio mode in the app
- Subtitles from code: `enableSubtitles(_:)` (track title, language code, or the first track), `disableSubtitles()`, `subtitleTitles`, `selectedSubtitleTitle`. Can be called before the video loads
- Hide single controls: `setShowsPlayPauseButton(_:)` on the overlay builder, `setShowsTimeline(_:)` and `setShowsTimeIndicator(_:)` on the control panel builder
- `setShowsDefaultPoster(false)` on the layout builder leaves the view empty when the video has no poster or it fails to load
- Your own images in place of the built-in ones: `setDefaultPoster(_:)` and `setLiveAwaitingCover(_:)` on the layout builder
- Watermark from the server: the player reads `sdk.watermark` from the video metadata and draws it over the picture, in fullscreen and with pinch zoom too. Text, `mode` (`random` jumps around the frame, `stripes` fills it with diagonal rows), `scale`, `display_timeout` (blinking) and `color` (`#RRGGBBAA`). It is set up in the Kinescope dashboard, no code needed. `KinescopePlayerView.watermarkText` returns the current text
- Web embed parameters: `KinescopePlayerConfig(startTime:)` and `KinescopeVideoPlayer.startTime` (`t`), `KinescopePlayerConfig(background:)` (autoplay, muted, loop, no controls), `KinescopePlayerConfig(autofocus:)`, `KinescopeConfig(userAgent:)`, `setShowsHeader(_:)` on the overlay builder (`header`), `setTransparentBackground(_:)` on the layout builder (`transparent`). `baseUrl` is `KinescopeConfig(endpoint:)`
- Quality "Audio" in the settings menu, and `selectQuality(named: "audio")`: the stream switches to its audio rendition (no video is downloaded) and the poster replaces the picture. A downloaded video keeps playing and hides the picture. Shown when the stream has a separate audio rendition or the video is a downloaded file
- Hardware keyboard: space plays or pauses, arrows seek 10 seconds while the player view is first responder. `KinescopePlayerView.keyboardShortcutsEnabled` turns it off
- `Kinescope.sdkVersion`

### Changed

- Shorts moved to their own library, `KinescopeShorts`, in the same Swift package. `KinescopeSDK` is the player, offline downloads, and the dashboard catalog. An app that shows Shorts adds the `KinescopeShorts` product instead of `KinescopeSDK` (the player comes with it) and `import KinescopeShorts` where it opens the feed. The Shorts API is the same. A player-only app needs no change and no longer ships the Shorts code and images. CocoaPods gets the player only. The example app takes the SDK as a local Swift package
- Seek by taps: a double tap on the right or left half seeks 10 seconds, double taps within 1.5 seconds add up. A single tap shows or hides the controls after the double tap timeout. In 1.0.3 a single tap on an outer third seeked at once
- `enterFullscreen()` only opens fullscreen. Before, a second call closed it. Use `exitFullscreen()` to close
- Without the fullscreen button and without the control panel the player in fullscreen still leaves it when the phone turns back to portrait. Before, there was no way out
- Analytics sends `Kinescope.sdkVersion` as the player version. A Swift package build sent `unknown`
- Built-in images are about 10 times smaller: the live cover and the Shorts stub are JPEG, the default poster is a palette PNG. The three images went from 2.45 MB to 217 KB. Resolution and look are the same ([#20](https://github.com/kinescope/ios-kinescope-player/issues/20))

### Fixed

- A downloaded video lists only the rendition picked for the download in the quality menu, without "Auto". Before, it listed every quality of the video, and choosing one switched playback to the network
- The settings badge shows HD only for HD qualities. A portrait video lists 480p with `height` 854 in `quality_map`, and choosing 480p showed HD
- The subtitles button shows the right state after the player view is attached again
- The side menu does not reassign its frames on every player layout

## 1.0.3

### Fixed

- Embedded HLS captions no longer show while subtitles are off. The SDK draws captions itself, and they move down when the seek bar hides.
- Seeking no longer sticks on the loading indicator. Playback lands on the nearest keyframe instead of waiting for an exact sample.
- A tap on either outer third of the video seeks immediately. The center tap still shows and hides the controls.

## 1.0.2

### Fixed

- Swift Package Manager resolution: `M3U8Parser` is pinned to the 1.1.x line. Version 1.2.0 renamed the package to `M3U8Kit`, so `1.0.0` cannot be resolved through SPM. Use `1.0.2` for SPM.

## 1.0.0

### Added

- Playlists (`KinescopePlaylistItem`)
- Chapters for videos, with chapter title shown while scrubbing
- Subtitle styling (`SubtitleStyle`) and captions search
- Now Playing integration (lock screen and Control Center controls)
- Fast seek and double tap seek with accumulated seconds
- Scrub hint header with animated rewind and forward chevrons while seeking via the timeline
- Playback stall watchdog that recovers stalled playback
- Shorts feed in the SDK (`KinescopeShortsViewController`), loaded from the dashboard by `projectId`, `folderId`, and `perPage`
- Shorts UI configuration (`KinescopeShortsUIConfig`, also `KinescopeUiConfig`): hide or replace the side buttons, play mark, seek bar, and stub image, and set button sizes and seek bar colors
- Swift Package Manager distribution (`Package.swift`) with fonts, images, and strings bundled in the package

### Changed

- Icons moved from PNG/PDF to SVG assets
- Licensed under MIT OR Apache-2.0, at the user's option (`LICENSE`, `LICENSE-APACHE`)
- Distributed as git tags. CocoaPods Trunk stops accepting new versions on 2 December 2026

### Fixed

- Playback of downloaded videos (DRM is no longer bound for downloaded `movpkg`)
- Offline DRM fallback by `video.id`
- Seek position fix
- Duplicate playback when leaving the player
- Navigation bar constraints and delete button in the downloads list

## 0.2.2

### Added

- Additional parameter for `KinescopePlayerConfig` to set up repeating attempts count for video loading

### Changed

- Indication of any pauses during playing of video with loading indicator

### Fixed

- Observation of preview/loading/playing status for player config with `looped` enabled
- Restoration of playback after network or stream lost

## 0.2.1

### Fixed bugs

- always default player style in fullscreen mode (now it equal to style of mini-player)

### Removed

- hardcoded endpoint for analytics
- hardcoded endpoint constructor for fairplay

Now ths enpoints provided from server.

## 0.2

### Introduced
- Installation via SPM

### Removed
- APIkey requirement
- API calls including `videoList`
- old example with many videos and scrolling

### Added
- implementation of FairPlayStreaming (DRM)
- animating indicator for live streams
- automatic retry mechanism for video loading
- error state with refresh button
- live stream announce view
- collecting of analytic events with playback data for Kinescope dashboard
- textField in example project to allow user to input videoId
- ability to manage options menu on player view
- ability to listen analytic events in `KinescopeAnalyticsDelegate`
