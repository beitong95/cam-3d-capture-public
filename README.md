# cam-3d-capture

<p align="center">
	<img src="cam-3d-capture/Assets.xcassets/AppIcon.appiconset/1024.png" alt="App icon" width="128" />
	<br/>
</p>

SwiftUI + ARKit iOS app to capture synchronized RGB frames and camera intrinsics/extrinsics, organize them on-device, and optionally coordinate multi-device recording over MQTT.

The app streams the camera preview, records frames at a chosen interval, saves per-frame calibration (3x3 intrinsics), pose (4x4 extrinsics), and JPEGs, and stores an ARWorldMap of the scene for re-localization. A built-in History browser lets you review, share, delete, and reapply saved maps.

## Intro video

[![Watch the intro video](https://img.youtube.com/vi/3Q53NW_PaXg/hqdefault.jpg)](https://youtu.be/3Q53NW_PaXg)

## Features

- Live preview with AR tracking state overlay (normal/limited/notAvailable)
- Start/stop “recording” that periodically saves:
	- RGB frames (JPEG)
	- Camera intrinsics (3×3) from ARFrame.camera.intrinsics
	- Camera extrinsics (4×4) from ARFrame.camera.transform.transpose
	- Filenames include an increasing index, millisecond timestamp, and AR state
- Configurable save interval (1–30 frames)
- Optional per-recording world reset (new AR session)
- Save and reapply ARWorldMap (`map.arexperience`) to re-localize future recordings
- History browser to navigate folders/files, share, and delete
- MQTT integration (via CocoaMQTT):
	- Configure broker; shows “connected devices” based on heartbeat messages
	- Publishes start/stop to trigger external devices when recording

## Requirements

- macOS with Xcode (recommended Xcode 15+)
- iOS device that supports ARKit (iOS 11+, recommended iOS 15+)
- CocoaPods (for CocoaMQTT)

Permissions to add in your app target’s Info.plist:

- NSCameraUsageDescription — required for camera/ARKit

Note: `UIFileSharingEnabled` is already enabled so you can export data via the Files app or Finder.

## Getting started

1) Install pods

- Ensure CocoaPods is installed on your macOS development machine
- In the project root, run:

```bash
pod install
```

2) Open the workspace

- Open `cam-3d-capture.xcworkspace` in Xcode

3) Configure Info.plist

- Add a string for `NSCameraUsageDescription` (e.g., “This app needs camera access for AR tracking and image capture.”)

4) Build and run on a real device

- ARKit requires a physical device; the simulator is not supported
- Allow camera permission on first launch

## Using the app

- Preview: The main screen shows the live camera feed with AR tracking state
- Settings (gear icon):
	- Reset World: When enabled, a fresh AR session starts at the beginning of each recording
	- Recording Name: Optional prefix for the next recording folder
	- Save Interval: Save every Nth frame (1–30)
	- MQTT Broker Address: Hostname/IP of your broker (default `test.mosquitto.org`)
- Start/Stop: The round button toggles recording; counts of saved files are shown. If counts disagree (RGB/poses/calibration), they’re highlighted.
- History: Browse recordings, preview images/text, share folders, or delete content.
- Apply this model: If a recording contains `map.arexperience`, you can apply it to re-localize the AR session.

## Data layout and formats

Each recording is saved under the app’s Documents directory as:

```
<RecordingName>_<YYYY-MM-DD_HH-mm-ss>/
	calibration/
		00000_<timestamp_ms>_<ARState>.txt   # 3x3 intrinsics
		00001_<timestamp_ms>_<ARState>.txt
		...
	poses/
		00000_<timestamp_ms>_<ARState>.txt   # 4x4 extrinsics (frame.camera.transform.transpose)
		00001_<timestamp_ms>_<ARState>.txt
		...
	rgb/
		00000_<timestamp_ms>_<ARState>.jpg   # JPEG (~80% quality)
		00001_<timestamp_ms>_<ARState>.jpg
		...
	map.arexperience                        # ARWorldMap for relocalization
```

Matrices are written as tab-separated rows followed by newlines. Example (3×3 intrinsics):

```
fx  0   cx
0   fy  cy
0   0    1
```

Extrinsics are saved as the transpose of `ARFrame.camera.transform` (4×4).

AR state in filenames is one of: `normal`, `notAvailable`, or `limited <reason>`.

## Coordinate system

This app uses ARKit world alignment with gravity so the world Y-axis is aligned to gravity and the origin is at the session start. See Apple docs:

https://developer.apple.com/documentation/arkit/arconfiguration/worldalignment-swift.enum/gravity

## MQTT integration

Library: [CocoaMQTT](https://github.com/emqx/CocoaMQTT)

- Broker: default `test.mosquitto.org` on port 1883 (configurable in Settings)
- Subscribed topics: `/controlIphone/1`, `testtbt`
	- If a message contains the text `connected`, the first token before the space is treated as a device name and shown in the UI. This list is pruned after 10s of inactivity per device (send repeated heartbeats to stay listed).
- Published topic: `controlRPI_tbt`
	- On start recording: `start,<folderName>`
	- On stop recording: `stop`
	- Debug/test publish from the button with the numbered list icon: `123`

Adjust topics/payloads in `MQTTManager.swift` as needed for your system.

## Implementation notes

- AR session is configured for 1280×720 @ 30 fps via `ARWorldTrackingConfiguration.supportedVideoFormats[5]` (may vary by device). Update selection if unavailable on your hardware.
- Preview orientation is rendered via Core Image -> UIImage -> SwiftUI Image.
- File sharing enabled (`UIFileSharingEnabled = true`): export via Files app or Finder.

## Project structure (high level)

- `Camera.swift` — ARSession setup, frame stream (CIImage + intrinsics + extrinsics + timestamp + AR state)
- `DataModel.swift` — App state, recording logic, file naming/saving, ARWorldMap save/load, file counters
- `CameraView.swift` — Main UI: preview, overlays, controls
- `HistoryView.swift` — On-device file browser, sharing/deleting, apply map
- `SettingView.swift` — Recording, AR, and MQTT settings
- `MQTTManager.swift` — MQTT client setup, subscriptions, publishes, device list
- `FileController.swift` — Simple directory listing helper

## Troubleshooting

- No preview / app asks for camera: Ensure `NSCameraUsageDescription` exists and grant permission
- Build fails on simulator: Use a real iOS device; ARKit isn’t supported in the simulator
- MQTT devices disappear: The UI removes devices after 10s without a `connected` heartbeat; send periodically
- File counts mismatch (red): Indicates different counts in `rgb/`, `poses/`, and `calibration/`; verify interval or wait for writes to complete before stopping

## Credits


## License

This project is licensed under the MIT License. See the `LICENSE` file for details.

## Attribution and contact

The readme is generated by copilot and gpt-5, if you have any question please contact beitongtian@gmail.com

