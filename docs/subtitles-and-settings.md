# Subtitles

Subtitles are a control-bar button and a settings row.

## On the video

Cues render in `SubtitleOverlayView`. Style (font, color, size percent, background color and opacity) is edited from the subtitle look screens in the same menu. Reset restores the default style.

The text size follows the player's size: 4.5 % of the player's shorter side inline and 5.5 % in fullscreen, times the size percent of the style, up to 18 pt inline and 28 pt in fullscreen. A player that grows or shrinks, for example under a sheet the user drags, scales its captions with it. Inline, a caption wraps into a narrow block; in fullscreen its lines run across the screen.

## Search

Search opens over the player's frame, not a small card: inline it covers the inline player only, in fullscreen the whole screen. A long list scrolls inside that frame. The list stays open after a line is chosen. The chosen line stays highlighted and the player seeks to that cue. The clock on each row is the cue start.

A host that draws its own buttons over the video (Back, a menu) can hide them while the search is open:

```swift
func playerDidOpenCaptionSearch() { }
func playerDidCloseCaptionSearch() { }   // also when the player is torn down with the search open
```

## Track names

The player names subtitle tracks after their language, in the language of the device: on a Russian iPhone "Английский" and "Русский", on an English one "English" and "Russian". The device language is the first one in Settings → General → Language & Region, even when the app itself has no such localization.

## From code

```swift
player.enableSubtitles()        // first track
player.enableSubtitles("en")    // track title from subtitleTitles, or a language code
player.disableSubtitles()
player.subtitleTitles           // empty until the video loads, names in the device language
player.selectedSubtitleTitle    // nil while subtitles are off
```

`enableSubtitles` can be called before the video loads, or while the video has no subtitles: the track is selected once the video loads or `reloadSubtitles` brings tracks. An unknown title falls back to the first track.

### Reload the list without restarting the video

Subtitles added or removed in Kinescope after the video was opened reach the player with `reloadSubtitles`. It requests the video settings again and updates only the subtitle list: the stream, its position and the DRM session are not touched, so picture and sound go on.

```swift
// Subtitles switch in the app
func subtitlesSwitchChanged(_ isOn: Bool) {
    if isOn {
        player.enableSubtitles()      // applied as soon as a track is there
        player.reloadSubtitles()      // fetches the current tracks
    } else {
        player.disableSubtitles()
    }
}

player.reloadSubtitles { result in
    if case .success(let titles) = result {
        print(titles)                 // the same as player.subtitleTitles
    }
}
```

After the reload the subtitles button and the settings row follow the new list. A track that is on stays on if it is still in the list (its cues are loaded again) and goes off if it was removed. Before the first load finishes `reloadSubtitles` returns `.failure(.notFound)` and does nothing: that load brings the current list itself.

## Hiding the button

```swift
player.disableOptions([.subtitles])
```

The settings row is still built from the video's subtitle list. Hiding the button is the switch for the control bar.
