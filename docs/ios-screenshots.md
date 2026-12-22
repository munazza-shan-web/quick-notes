# QuickNotes simulator screenshots

In Codemagic, open QuickNotes, choose **Start new build**, select
`automation/ios-screenshots`, and choose **QuickNotes App Store screenshots**
from the branch YAML. Use the latest commit, not a rebuild of the previous
failed commit. No signing, distribution or upload step is involved.

The [Codemagic Xcode 16.4 image](https://docs.codemagic.io/specs-macos/xcode-16-4/)
lists both iPhone 16 Pro Max and iPad Pro 13-inch (M4) on iOS 18.5.
The host checks the selected Xcode, simulator SDK, runtime and both available
destinations before booting. It never creates a device or switches models.

Flutter drive runs integration_test/screenshots_test.dart once per simulator.
The test starts NotesApp with an in-memory journal, uses the UI, checks the
current route and visible content, then calls the iOS integration_test plugin
to capture a native PNG. The Dart driver saves the bytes unchanged. Python
validates PNG dimensions with both the image header and macOS sips.

Download QuickNotes-screenshots.zip from Artifacts. Expect seven 1320 x 2868
phone PNGs and seven 2064 x 2752 tablet PNGs, plus dimensions.txt. Review
the images for visual quality before using them.

## Troubleshooting

Check diagnostics/checks.log, capture.log and simulators.json first.
Each device gets a Flutter log and a live simulator log. During Flutter drive
the host periodically replaces a diagnostic live PNG and attempts a final
failure PNG on error. A scene assertion failure also requests a native
failure capture via the integration-test driver. Diagnostic images and logs
are separate artifacts and never enter the screenshot ZIP. A device that
cannot boot cannot supply screenshots. A failure on one device does not skip
the other device after preflight succeeds.

## Local reproduction

On macOS use Xcode 16.4, iOS 18.5, both named simulator devices, Flutter
3.47.7, CocoaPods and Python 3. Run from the repository root.

```sh
python3 -B tool/test_capture_ios.py
flutter pub get
flutter analyze --no-pub
flutter test --no-pub
python3 -u tool/capture_ios.py
```
