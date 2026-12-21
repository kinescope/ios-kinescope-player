# Features

| Feature | What you use |
| --- | --- |
| Player | `KinescopeVideoPlayer` and `KinescopePlayerView`. HLS, live, FairPlay, local file playback |
| Quality | Menu and `selectQuality(named:)`: Auto, renditions from `quality_map` or, for live, from the HLS master, and Audio |
| Chrome | Seek bar with chapter gaps, time with a duration suffix, settings slide, captions search, playlist sheet, pinch zoom 1×–5× clipped to the frame |
| Chapters | Menu rows `1. Title` and a clock on the right (`0:45` or `1:02:03`) |
| Subtitles | In-player cues sized to the player, style (font, color, size, background), track names in the device language, search that stays open and highlights the chosen line, `reloadSubtitles` without restarting the video |
| Picture in Picture | `KinescopePlayerOption.pip` and `AVPictureInPictureController` |
| Fullscreen | Button, rotation (`setFullscreenOnRotate`), or code (`enterFullscreen`, `exitFullscreen`). Over the app's screens, which stay as they are (SwiftUI too). The video grows from its place on the page into fullscreen and shrinks back (`setAnimatesFullscreen`) |
| Gestures | Double tap on a half seeks 10 seconds, taps add up; single tap shows the controls |
| Kinescope API | `KinescopeApiHelper.videos` — `GET /v1/videos` |
| Player templates | Example Custom Player saves the settings JSON (`autoplay`, `preload`, `quality`, `color`, …) |
| Shorts | `KinescopeShortsViewController` in the `KinescopeShorts` library. Look set by `KinescopeShortsUIConfig`. Poster until playback, or the prepared frame when that player is already on the page. Neighbours buffer after the page stops |
| Offline | `Kinescope.shared.videoDownloader`, one HLS rendition, FairPlay persistent key, saved metadata, poster and watermark. The quality menu shows the saved rendition. Subtitles stay online |
| Analytics | `KinescopeAnalyticsDelegate`, viewer id (`externalId`), `doNotTrack` |
| Watermark | From Kinescope API (`sdk.watermark`): `random` or `stripes`, scale, blinking, colour |
| Playback | Speed (`setSpeed`, `playbackSpeed`), `autopause`, background playback, subtitles from code, controls hiding on a timer |
| Demo | `Example/` — playlist, subtitles, chapters, DRM, custom player, live, shorts, saved videos |

There is no tvOS player.
