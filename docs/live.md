# Live

Pass the live video id the same way as VOD:

```swift
let player = KinescopeVideoPlayer(config: .init(videoId: liveId))
player.attach(view: playerView)
player.play()
```

The example uses `aLJgR9TJfe2EUBejpH5Fuo`.

The player treats a video as live when the metadata has `type == "live"` **or** a `live` object (`live.starts_at`). A running broadcast can come with `type: "vod"`, so `live` is what counts. Live is played from `hls_link` only. Use the same check in your code with `video.isLive`.

When the video is live:

- the duration suffix stays hidden
- the live indicator is shown in the time slot

Seek on a live stream is limited to the seekable range `duration` reports (the end of that range). Chapters are not shown for live.

Lock Screen and Control Center (`isNowPlayingEnabled`) show a live item: no duration, no ±10 seconds and no scrubbing.

Before the broadcast starts, the player shows a cover. Replace it with your own image through `setLiveAwaitingCover(_:)`, see [Customization](customization.md#poster).

## Protected live

| Protection | iOS |
| --- | --- |
| `commercial` | FairPlay. The metadata carries `drm.fairplay` (certificate and license URLs), the stream has an `skd://` key tag. The player gets the key through `AVContentKeySession` the same way as for VOD. Needs a physical device: the simulator has no FairPlay |
| `free` | The metadata has an empty `drm`, the stream has a `SAMPLE-AES` key tag with `KEYFORMAT="identity"`, and AVPlayer fetches the key itself. Not checked yet for fMP4 `cbcs` live |

Private live (token access) needs the token in the master playlist link; the player sends no token of its own.

The Simulator has no FairPlay: a protected video does not play there, and the log (level `drm`) says so. Check protected live and VOD on a physical device, and compare with the same stream in Safari.
