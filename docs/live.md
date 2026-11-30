# Live

Pass the live video id the same way as VOD:

```swift
let player = KinescopeVideoPlayer(config: .init(videoId: liveId))
player.attach(view: playerView)
player.play()
```

The example's **Live** screen plays any live id typed into its field.

## How live is detected

The player treats a video as live when the metadata has `type == "live"` **or** a `live` object (`live.starts_at`). A running broadcast can come with `type: "vod"`, so `live` is what counts. Use the same check in your code with `video.isLive`.

Live is played from `hls_link` only. `startTime` is ignored for live: a broadcast starts at the live edge.

Before the broadcast starts, the player shows a cover. Replace it with your own image through `setLiveAwaitingCover(_:)`, see [Customization](customization.md#poster).

## Controls

- The duration suffix stays hidden. Seek is limited to the seekable range `duration` reports (the end of that range is the live edge).
- The time slot shows the live indicator: **LIVE** and a dot.

| State | Dot |
| --- | --- |
| Playing on the live edge | steady red |
| Behind the live edge | grey |
| Dragging the timeline behind the live edge | blinking red |
| Dragging the timeline to the very end | steady red |

A tap on **LIVE** returns to the live edge, and the dot turns steady red. The colours come from `KinescopeLiveIndicatorConfiguration` (`onColor`, `offColor`).

- Chapters are not shown for live.
- Lock Screen and Control Center (`isNowPlayingEnabled`) show a live item: no duration, no ±10 seconds and no scrubbing.

## Quality

A broadcast has no `quality_map`, so the quality menu lists the renditions of the HLS master, named by the shorter side of the frame (`1080p`, `720p`, `480p`, `360p`). They show up a moment after the metadata: the player reads the master first.

None of the choices restarts the broadcast or its DRM session:

| Choice | What happens |
| --- | --- |
| A rendition (`720p`) | The stream that is playing is capped at that rendition |
| **Auto** | The cap is lifted |
| **Audio** | The stream drops to its lowest rendition and the poster replaces the picture. The sound of a broadcast is usually inside the video, so that lowest video rendition still downloads |

From code:

```swift
player.availableQualities             // ["auto", "1080p", "720p", "480p", "360p", "audio"]
player.selectQuality(named: "720p")
player.selectedQuality                // "720p"
```

## Protected live

| Protection | iOS |
| --- | --- |
| `commercial` | FairPlay. The metadata carries `drm.fairplay` (certificate and license URLs), the stream has an `skd://` key tag. The player gets the key through `AVContentKeySession` the same way as for VOD. Needs a physical device |
| `free` | The metadata has an empty `drm`, the stream has a `SAMPLE-AES` key tag with `KEYFORMAT="identity"`, and AVPlayer fetches the key itself. Not checked yet for fMP4 `cbcs` live |

Private live (token access) needs the token in the master playlist link; the player sends no token of its own.

The Simulator has no FairPlay: a protected video does not play there, and the log (level `drm`) says so. Check protected live and VOD on a physical device, and compare with the same stream in Safari.

`KinescopeConfig(userAgent:)` matters here: the server picks the DRM by the User-Agent, and a value that looks like Safari 18 on macOS turns `free` protection into `commercial`. Keep the app's own name in it.
