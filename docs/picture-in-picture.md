# Picture in Picture

The PiP button is `KinescopePlayerOption.pip`. It is shown when the device supports `AVPictureInPictureController`.

## Background mode

iOS starts Picture in Picture only when the app has the `audio` background mode. Without it the button does nothing.

In Xcode: target → Signing & Capabilities → + Capability → Background Modes → Audio, AirPlay, and Picture in Picture. Or in Info.plist:

```xml
<key>UIBackgroundModes</key>
<array>
    <string>audio</string>
</array>
```

The audio session category must be `.playback`:

```swift
try AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback)
try AVAudioSession.sharedInstance().setActive(true)
```

## Hide the button

Hide it:

```swift
player.disableOptions([.pip])
```

The example keeps a single PiP session. Opening another video closes the previous PiP for that id (`PipManager`). Background audio follows the system PiP rules. To keep the sound without PiP, see [Background playback](player-options.md#background-playback).

The Custom Player switch "Picture in picture" writes `picture_in_picture` on the player template and hides the button when it is off.
