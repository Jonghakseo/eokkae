> 이 저장소는 [mantis-shrimp](https://github.com/veelenga/mantis-shrimp)를 바탕으로 한 Eokkae(어깨)입니다.

<div align="center">
  <img src="docs/icon.png" width="128" alt="MantisShrimp icon">
  <h1>MantisShrimp</h1>
  <p><strong>Don't be a shrimp.</strong></p>
  <p>A quiet menu bar app that watches your posture through the Mac camera and nudges you when it slips.</p>
  <p>Everything runs on your Mac. No frames are stored or sent anywhere.</p>
  <p><a href="https://veelenga.github.io/mantis-shrimp/">Website</a></p>
</div>

## What it detects

Measured against your own calibrated baseline. Distance to the camera does not matter.

### Head position

<p>
  <img src="docs/demos/head-tilted-left.gif" width="32%" alt="Head tilted left">
  <img src="docs/demos/head-tilted-right.gif" width="32%" alt="Head tilted right">
  <img src="docs/demos/head-forward.gif" width="32%" alt="Head forward">
</p>

1. **Tilted left**: the head leans to the left.
2. **Tilted right**: the head leans to the right.
3. **Forward**: the head pushes toward the screen, or the chin drops.

### Shoulder position

<p>
  <img src="docs/demos/shoulder-raised-left.gif" width="32%" alt="Left shoulder raised">
  <img src="docs/demos/shoulder-raised-right.gif" width="32%" alt="Right shoulder raised">
</p>

1. **Left shoulder raised**: the left shoulder sits higher than the right.
2. **Right shoulder raised**: the right shoulder sits higher than the left.

### Body position

1. **Slouching**: the head sinks toward the shoulders.
2. **Leaning in**: your whole upper body moves toward the screen.

## Install

With Homebrew, which builds the app on your Mac:

```sh
brew install veelenga/tap/mantis-shrimp
brew services start mantis-shrimp
```

The second command starts the app now and at every login, so leave the app's own **Launch at login** off. After an update, or if you quit the app, run `brew services restart mantis-shrimp`. To find the app in Spotlight, link it into your Applications folder:

```sh
ln -sf "$(brew --prefix mantis-shrimp)/MantisShrimp.app" ~/Applications/
```

Or download the DMG from the [latest release](https://github.com/veelenga/mantis-shrimp/releases/latest). The app is not notarized, so macOS blocks the first launch. Open System Settings, Privacy & Security, and click **Open Anyway**.

Either way, allow camera access on first launch, then choose **Calibrate** while sitting well. The app is signed ad hoc, so macOS asks for camera access again after each update.

## Usage

### Alerts

- The menu bar figure is green when posture is good, orange when it is off, white when nobody is in frame.
- An issue counts after 10 seconds and clears 2 seconds after you fix it.
- One minute of bad posture within three minutes shows an orange banner. Click it to snooze for 5 minutes.
- After 50 minutes without a 2 minute break, a banner asks you to stand up.
- When the alert is about turtle neck (head forward or slouching), the **Turtle neck sound** plays, then again every minute while it lasts. Pick the sound or turn it off in the menu.
- **배너 크기** (작게 / 보통 / 크게) sets how big the alert banner is. 보통 is the default; 크게 is the original size. Picking one shows a sample banner for 3 seconds.

### First calibration

Nothing is judged until you calibrate. On first launch, and whenever the current camera view has no baseline, the Camera window opens with a short guide: put the camera where it will stay (front, slightly to the side, or low all work), sit well, click **Calibrate** and hold still for 5 seconds. Recalibrate when you move the camera.

### Menu options

| Item | What it does |
| --- | --- |
| Calibrate | Saves your good posture as the baseline |
| Pause / Resume | Stops and restarts monitoring |
| Sensitivity | How strict detection is |
| Alert after | 30 seconds, 1 minute (default), 2 minutes, 5 minutes, or Off; the window is three times the delay |
| Camera view | Portrait (default, sees furthest down) or Landscape (wide 4:3); each keeps its own calibration |
| Camera… | Live frame with detected points and numbers against their limits |
| Statistics… | Time in good posture today, over 7 days or 30 days |
| Launch at login | Start the app when you log in |

Escape or Cmd+W closes the Camera and Statistics windows.

### Battery

The camera runs at its lowest frame rate and posture is checked once per second, every two seconds when nobody is there or Low Power Mode is on.
It stops while the screen is asleep or locked.

### History

One JSON line per minute in `~/Library/Application Support/MantisShrimp/history/`.

## Development

```sh
make build
make test
make run
make install   # builds, copies to ~/Applications and opens the app
```

`make app` signs with your Apple Development identity when the keychain has one, so macOS keeps the camera permission across rebuilds. Set `CODESIGN_IDENTITY` to choose another; without any identity it signs ad hoc and macOS asks for the camera again after each build.

Needs the macOS command line tools with Swift 5.10 or later. Xcode is not needed.

To release, tag a version and push the tag:

```sh
git tag v0.2.0 && git push origin v0.2.0
```

CI runs the tests, builds the DMG, publishes a GitHub release and updates the Homebrew formula in [veelenga/homebrew-tap](https://github.com/veelenga/homebrew-tap).

Released under the [MIT license](LICENSE).
