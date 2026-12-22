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
