# QuickNotes App Store screenshots

Keep this automation on `automation/ios-screenshots`. The root YAML on
this branch is independent of the release configuration on main.

1. Open QuickNotes in Codemagic and choose **Start new build**.
2. Select branch **automation/ios-screenshots** and the **codemagic.yaml**
   configuration if prompted. Choose **QuickNotes App Store screenshots**
   (workflow ID `ios-screenshots`). If only release workflows appear, refresh
   the branch list and check the selected branch before proceeding.
3. Choose **Start new build** in the dialog. No signing credentials are needed.
4. In the completed build's **Artifacts**, download **QuickNotes-screenshots.zip**.
   The archive includes the original PNGs and **dimensions.txt**. The individual
   PNGs and dimension report are also declared as artifacts.

The simulator-only Dart entry point uses an in-memory journal and the real
NotesApp. It opens dashboard, note, checklists, checklist, categories, search
and settings. Each scene starts a fresh process with a unique readiness marker.
The capture script creates temporary iPhone 16 Pro Max and iPad Pro 13-inch
simulators and removes only those simulators when finished. It requires a
compatible Xcode iOS runtime for both models. A missing model, render timeout,
or unexpected portrait size fails the workflow. No images are resized.

## Local reproduction on macOS

Use Flutter 3.47.7 with Xcode, iOS simulator runtimes, CocoaPods and Python 3.
Run from the repository root.

```sh
flutter pub get
flutter analyze --no-pub
flutter test --no-pub
flutter build ios --simulator --debug --no-pub --target=tool/screenshots.dart
python3 -u tool/capture_ios.py
```

Check the seven 1320 x 2868 phone PNGs and seven 2064 x 2752 tablet PNGs
under `screenshots/`. Review them for unexpected system dialogs before use.
There is no publishing step.

## Troubleshooting a failed capture

Open the diagnostics artifacts for the affected device and scene. The console
log should show the Dart entry point, process ID, resolved directory, scene,
token, START, first rasterized frame and READY. The script sends the scene,
token and Documents path through SIMCTL_CHILD_ environment variables and
also writes a request in the installed app's data container. Flutter checks
the request against any supplied values before acknowledging it.

If the process exits or the scene does not render, the workflow attempts
to save a separate diagnostic PNG and simulator system log before teardown.
A START without READY points to a Flutter startup or scene problem. No entry
log suggests checking the native launch and build target first. Diagnostic
files are excluded from the App Store ZIP. Run the host protocol tests with
`python3 -B tool/test_capture_ios.py` without booting a simulator.
