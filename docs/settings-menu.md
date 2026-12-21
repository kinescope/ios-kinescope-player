# Settings menu

The gear fades the settings card in above the control bar. Each next screen slides in from the right, the previous screen slides out to the left, and the card height eases to the new list. Back runs the same motion in reverse. Rows:

- Playback speed, unless `playerView.showsPlaybackRateSetting` is `false`
- Subtitles, including search
- Audio, the list of audio tracks, when the stream has more than one (not the **Audio** quality below)
- Quality
- Scale, with the current percent (`100%` and up)

Choosing a row pushes the next list. The current value is a checkmark.

## Quality

The list is **Auto**, the renditions, and **Audio** last.

- **Renditions** come from `quality_map` of the video. A video without it, as live, lists the renditions of the HLS master instead. A downloaded video lists the rendition it was saved in, with no **Auto**.
- **Auto** clears the cap and the gear badge follows the rendition that is actually playing. That badge is refreshed about once a second, and only while the control panel is on screen: reading the player access log is a synchronous call to the media server.
- **A rendition** (`720p` and similar) caps the stream: `preferredPeakBitRate` and `preferredMaximumResolution` for that rung. The badge shows HD from 720p and 4K from 2160p, by the rendition name.
- **Audio** hides the picture behind the poster:

| Video | Audio |
| --- | --- |
| VOD with a separate audio rendition (`EXT-X-MEDIA TYPE=AUDIO`) | The stream switches to the audio rendition, so no video is downloaded |
| Live | The broadcast keeps its stream and DRM session and drops to its lowest rendition. When the sound is inside the video, that rendition still downloads |
| Downloaded | The file keeps playing |

The **Audio** row is missing for a VOD stream whose sound is inside the video. Choosing any other quality brings the picture back.

From code: `player.availableQualities` lists the same choices (`auto`, rendition names, `audio`), `player.selectedQuality` is the one in use, and `player.selectQuality(named:)` takes `auto`, `audio`, a rendition name, or a height (`720`).

## Speed and scale

Speed values come from `KinescopePlayingRate`. From code: `player.setSpeed(_:)` sets the speed (`0` pauses) and `player.playbackSpeed` reads it. A speed that is not one of the rows shows as Normal in the menu.

The scale row's nested actions are **− 3%**, **+ 3%**, and **100%**. Pinch on the video goes from 1× to 5× and pans inside the player frame; the badge (for example `2x`) resets the scale. The percent on the disclosure row updates immediately.

The menu slides over the video. A horizontal scrub does not trigger the navigation back gesture: the player claims that pan, and the example disables the interactive pop while the video screen is visible.
