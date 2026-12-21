# Demo app

`KinescopeExample.xcodeproj` and the workspace are not in git. Generate them once after cloning, see [Project setup](#project-setup), then open `Example/KinescopeExample.xcworkspace`. The scheme is `KinescopeExample`.

## API key

The example has no API key in its code. The home screen is a grouped list: an **API token** card on top, the demo screens in sections, and the SDK version at the bottom. **Enter** (or **Change** once a key is set) asks for the key. It is kept on the device (`UserDefaults`) and passed to `Kinescope.shared.setConfig`; **Clear** removes it.

Instead of typing, set `KINESCOPE_API_KEY` in the scheme (Edit Scheme → Run → Environment Variables). A key typed on the device wins over the scheme. To narrow the catalog to one project or folder, set `KINESCOPE_PROJECT_ID` and `KINESCOPE_FOLDER_ID` there too; the app does not ask for them.

The key is needed for the catalog: **Playlist**, **Shorts**, the catalog on the download screen, and player templates in **Custom Player**. Rows that use it carry an **API** badge; Playlist and Shorts ask for a key when tapped without one. The other screens play public sample videos without a key.

## Screens

| Section | Screen | What it shows |
| --- | --- | --- |
| Playback | Playlist (API) | Player on top without a poster (`setShowsPoster(false)`, black until the picture), a light list of the project below, copy link, "N of M videos". The first video starts when the screen opens |
| Playback | Shorts (API) | `KinescopeShortsViewController` from the `KinescopeShorts` library with the catalog project. Its look is set by `KinescopeShortsUIConfig`; see [customization.md](customization.md#shorts). The poster stays until that page is playing. If the next page was already prepared on its own cell, its first frame shows as the swipe lands. The previous page and the next three are prepared one at a time after the feed has stopped |
| Playback | Live | The default poster until a live id is entered, then the stream: live indicator, qualities, protected live |
| Player features | Subtitles | Subtitle cues, their style, search by text. Subtitles are on from the start (`enableSubtitles()`) |
| Player features | Chapters | Chapters on the timeline (rows show the start time), server watermark, **Audio** quality |
| Player features | Custom Player (API) | Template save / use / update / delete (needs the key), and the playback switches (work without it) |
| Protected content | DRM | FairPlay VOD, physical device only |
| Protected content | Saved videos | Downloads, the download screen (by id with a status line, or from the catalog), offline playback |

The sample ids are stand videos in `EnterViewController.Sample`. Posters: Playlist has none (`setShowsPoster(false)`), the other screens show the poster on the first video and on the next one in the same player (`setShowsPosterOnVideoChange(true)`).

While the home screen is idle it builds the Playlist and Shorts view trees, so the first push does not assemble that chrome. Playback still starts only after the screen is on display. The example logger prints DRM events only. Set the scheme environment variable `KINESCOPE_VERBOSE` to `1` to print every player and analytics line. Those lines go through the Xcode debugger on the main thread, so leave them off while judging scroll and first open.

Build for a device:

```bash
cd Example
xcodebuild -workspace KinescopeExample.xcworkspace \
  -scheme KinescopeExample \
  -destination 'generic/platform=iOS' \
  CODE_SIGNING_ALLOWED=NO build
```

## Project setup

The project is generated from `Example/project.yml` with XcodeGen:

```bash
cd Example
make project   # xcodegen generate, then pod install, which only creates the workspace
```

`make init` does the same on a fresh machine and installs bundler and XcodeGen first.

The example takes the SDK as a local Swift package from the repository root, product `KinescopeShorts` (player and Shorts). There are no pods. New SDK sources under `Sources/KinescopeSDK` or `Sources/KinescopeShorts` are picked up by the package without any extra step.

New example screens go into `Example/KinescopeExample`. `project.yml` takes that whole folder, so the next `make project` adds them; until then add the file to the project in Xcode.

## Signing

The team and bundle id come from `Example/Signing.xcconfig`: the Kinescope team and `io.kinescope.example`. That id is registered to the Kinescope team, so on another team Xcode reports "Failed Registering Bundle Identifier" and "No profiles … were found".

To run on your iPhone, create `Example/Signing.local.xcconfig` (it is in `.gitignore`):

```
DEVELOPMENT_TEAM = ABCDE12345
PRODUCT_BUNDLE_IDENTIFIER = com.yourname.kinescope.example
```

It overrides `Signing.xcconfig` and stays after `make project`. Then run `make project` (or `xcodegen generate`) once so the project picks up the file. Do not set the team or bundle id in Xcode's Signing & Capabilities: those edits live in the generated project and are dropped on the next generation.
