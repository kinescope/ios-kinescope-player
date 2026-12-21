# Fullscreen

Fullscreen starts when:

- the viewer taps the fullscreen button
- the phone turns to landscape and rotation is on (see below)
- the app calls `player.enterFullscreen()`

Opening a video in portrait does not enter fullscreen. `AppDelegate.supportedInterfaceOrientations` returns the top view controller's mask, so a portrait screen stays portrait through the push. The example video, playlist, download, and shorts screens are portrait.

## From code

```swift
player.enterFullscreen()   // does nothing if fullscreen is already open
player.exitFullscreen()    // does nothing if this player is not in fullscreen
player.isFullscreen
```

`KinescopeVideoPlayerDelegate` reports both ways in, button, rotation, or code:

```swift
func playerDidEnterFullscreen() { }
func playerDidExitFullscreen() { }
// The screen the player view came from was released while fullscreen was open:
// the view is out of the window, add it to the current screen. Comes before playerDidExitFullscreen.
func player(lostInlineContainerOf view: KinescopePlayerView) { }
```

Before 1.0.4 `enterFullscreen()` closed fullscreen on a second call. It no longer does.

## Rotation

```swift
playerView.setLayout(with: .builder()
    .setFullscreenOnRotate(true)
    .build())
```

| Value | Turning to landscape |
| --- | --- |
| not set | opens fullscreen only while the fullscreen button is shown (the behaviour before 1.0.4) |
| `true` | opens fullscreen, also without the button or the control panel |
| `false` | never opens fullscreen |

How rotation behaves:

- a portrait video stays inline
- after leaving fullscreen by the button with the phone still landscape, turning to landscape opens it again only after the phone has been upright
- turning back to portrait leaves fullscreen whatever the setting is, so a player without controls is never stuck there
- with the system rotation lock on nothing happens, because iOS does not rotate the interface

Fullscreen follows the interface, not the raw device sensor, so opening a video does not flash a landscape player. That means rotation opens fullscreen only on screens whose app and view controller allow landscape. A portrait-only app opens fullscreen by the button or from code.

## Screens presented full screen

The fullscreen controller of a landscape video supports landscape only. If the player screen sits in a view controller that is itself presented full screen (`modalPresentationStyle = .fullScreen`, for example a `UINavigationController`), that presented controller must not be portrait-only. Otherwise UIKit finds no orientation in common with it once the landscape player is on top, throws `UIApplicationInvalidInterfaceOrientation`, and the app freezes while the sound goes on.

Keep the screen portrait through the app mask instead (`application(_:supportedInterfaceOrientationsFor:)` returning the top controller's mask, as the example does) and let the navigation controller allow landscape:

```swift
func navigationControllerSupportedInterfaceOrientations(_ navigationController: UINavigationController) -> UIInterfaceOrientationMask {
    .allButUpsideDown
}
```

A screen shown as a sheet (`.pageSheet`, the default) is not affected.

## Presentation

The presented controller is `KinescopeFullscreenViewController`, shown with `.overFullScreen` from the top controller of the window the player view is in. The app's screens stay in the window under the player: a SwiftUI `NavigationStack` keeps its path and `onDisappear` is not called. Rotation, the status bar and the home indicator still follow the fullscreen controller. The same player view moves onto the fullscreen view, so the picture never goes black.

Without a turn (a portrait video, or a landscape video on a landscape screen) fullscreen animates: the video grows from its place on the page to the whole screen while the background fades in, and on the way out shrinks back to its place while the page shows through around it.

With a turn (a landscape video opened from a portrait screen) the video turns a quarter and grows from its place on the page to the whole screen while the page is still upright and the background fades in; then the window switches to landscape at once, with the picture already where landscape puts it. On the way back the window switches upright at once with the picture still turned, then the video turns back and shrinks to its place on the page while the page shows around it. The picture keeps its size during the turn, so it does not slide inside the player. This hand-made turn is for the button and code. When the viewer turns the phone itself, the window rotates the usual system way. Entering and leaving fullscreen (with or without a turn) only the picture shows: the controls come with a tap. A video that has ended keeps its replay button.

To switch at once, without growing, shrinking, the turn animation or the glide back, turn animation off in the layout:

```swift
playerView.setLayout(with: .builder()
    .setAnimatesFullscreen(false)
    .build())
```

A landscape video opened from a portrait screen also gets a black cover over the page while fullscreen comes up, so the page is never seen laid out for landscape during the turn.

Hide the button with `player.disableOptions([.fullscreen])`. Rotation then follows `setFullscreenOnRotate`; unset, it is off with the button.

The Custom Player "Playsinline" switch calls `enterFullscreen()` when it is off and the item becomes ready. That is the native stand-in for the web `playsinline` flag stored on the template.
