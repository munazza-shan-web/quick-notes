# Quick Notes & Checklist

Offline Android app in Flutter. Open the quick_notes directory containing pubspec.yaml in VS Code or Android Studio. No project generation step is required. See docs/QA.md for verification limits.

## First run on Windows

Target toolchain is Flutter 3.47.7 stable, Dart 3.13.5, JDK 17, Android Studio with the Android SDK, platform 36, SDK build tools and command-line tools. Use a short writable directory such as C:/Dev/quick_notes. First builds need internet access to Pub, Google Maven, Maven Central and Gradle. Keep the included wrapper and Flutter version together.

Run in PowerShell from the project root.

```powershell
flutter doctor -v
flutter doctor --android-licenses
flutter pub get
dart tool/check.dart
flutter analyze
flutter test
flutter devices
flutter run
flutter build apk --debug
```

Alternatively run .\verify.ps1 for doctor, package resolution, checks, tests and a debug APK. The output is build/app/outputs/flutter-apk/app-debug.apk. For GitHub Actions, put the contents of this directory at repository root and manually run Android verification to build both configurations. No CI run has been made here.

## Working with the app

Use Note or Checklist on Home, then enter text. The first change creates the item. Use Back when done. Pinning takes priority over the selected sort. The search icon includes archived records and excludes trash. Use the upper-right menu to find collections. Tap a category to search within it. Custom category removal moves its items to General. Swipe the collection shortcuts sideways for more. Drag checklist rows by the handle. Use the item menu to copy, share, export, duplicate, archive or delete. Trash has no automatic expiry.

Settings controls text size, theme, tactile feedback and backups. Choose a local folder in Android's file picker. Export a backup before restoring another. JSON contains all records including trash and preferences. Restore validates schema, categories, flags, types and ranges before confirmation and replaces the database snapshot. Use only trusted JSON. Exports are plaintext. The app does not sync between phones.

## Architecture and dependencies

- lib/main.dart builds Material 3, routes, onboarding and bottom navigation. System typography follows device scaling. Indigo #5245C7, mist #F6F7FB, night #141420 and mint #39B99A form the palette.
- lib/library.dart handles collections, cards and categories. lib/editor.dart implements the shared editor and item actions. lib/settings.dart handles transfers and support.
- lib/model.dart holds the versioned quickNotes/1 schema and queries. lib/store.dart uses Flutter ChangeNotifier and sqflite. Each edit queues a SQLite replacement. Writes run serially and coalesce edits during a pending write. Failed writes display a retry prompt. The last committed snapshot survives a restart. A forced stop during a pending write may lose the latest change. The whole library is encoded in memory, so stress-test large collections and backups before distribution.
- file_picker uses the system picker, share_plus opens native sharing, url_launcher opens email. Flutter supplies clipboard and haptic APIs. flutter_launcher_icons and flutter_test are development dependencies. pubspec.yaml and pubspec.lock list requirements and resolved versions.
- assets/logo.png is the 1024 square master. Regenerate launcher resources with dart run flutter_launcher_icons. The native splash image is android/app/src/main/res/drawable-xxxhdpi/splash.png. Category and empty-state artwork uses bundled Material glyphs. Android host code is the minimal FlutterActivity.

## Publisher setup

1. Replace the applicationId in android/app/build.gradle.kts with a unique reverse-domain ID you control. Keep the namespace and Kotlin package aligned if changing them. The applicationId can differ from the internal namespace. Check the final merged manifest and launcher label.
2. Replace [Developer name], [Effective date] and support@example.com in assets/privacy.txt, assets/terms.txt and lib/main.dart as applicable. Run dart tool/legal.dart to regenerate docs/privacy.html and docs/terms.html. Review for your business, jurisdictions, audience and actual advertising choices. Host the HTML on a publicly accessible HTTPS site and enter the privacy URL in Play Console. Test both mail links. The included address is a placeholder.
3. Update version in pubspec.yaml and the display version in lib/main.dart together. Increment the build number after + for each upload. Confirm current Play target, privacy, content rating, Data safety, audience, testing and ads declarations in Play Console. Review third-party SDK disclosures. Prepare store screenshots from a verified device build. This project has not been submitted or signed.

## Optional advertising

The default app omits Google Mobile Ads and requests no Internet permission in its main manifest. Debug builds use Internet for Flutter tooling. To test the advertising variant run these commands from the project root.

```powershell
dart tool/ads.dart on
flutter pub get
flutter run --dart-define=BACKUP_INTERSTITIAL=true
```

The script replaces lib/ads.dart from monetization/on.template, adds google_mobile_ads and inserts Google's sample application ID. A 320x50 test banner appears only at the bottom of Settings when space and consent permit. A separately enabled preloaded interstitial can show once per session after a successful backup. Omit the define to leave interstitials off. No editor or checklist requests an ad. Consent is requested when the Settings placement is initialized. The privacy options link appears when required. Configure and test applicable messages in AdMob Privacy & messaging. Check refusal, revocation, offline behavior, layout and actual SDK data handling before release.

For distribution with ads, replace the sample app ID containing ~ in tool/ads.dart and the two test unit IDs containing / in monetization/on.template BEFORE running the on command from a clean ad-free project. Keep the same application ID value in the script and generated manifest so the off command can remove it. Do not click live ads. Recheck placement and consent for your audience. To return to offline-only mode run dart tool/ads.dart off followed by flutter clean and flutter pub get. Check the merged manifest and dependencies before shipping.

- [Google banner guide](https://developers.google.com/admob/flutter/banner)
- [Interstitial guide](https://developers.google.com/admob/flutter/interstitial)
- [Consent setup](https://developers.google.com/admob/flutter/privacy)
- [Play user data](https://support.google.com/googleplay/android-developer/answer/10144311)

## Release signing

Generate a new upload key only for a new listing. For an update use your registered upload key and existing application ID. Use the JDK keytool in PowerShell.

```powershell
keytool -genkeypair -v -keystore "$env:USERPROFILE/quick-notes-upload.jks" -storetype JKS -keyalg RSA -keysize 2048 -validity 10000 -alias upload
Copy-Item android/key.properties.example android/key.properties
```

Fill in android/key.properties locally using the actual absolute path with forward slashes and matching passwords. Protect the file and back up the key privately. Never commit, upload or send these secrets. The release build expects this configuration.

```powershell
flutter build apk --release
flutter build appbundle --release
```

Find build/app/outputs/flutter-apk/app-release.apk and build/app/outputs/bundle/release/app-release.aab. Verify signing and use Play internal testing before rollout. A debug installation cannot normally be upgraded with a differently signed APK. Back up notes before uninstalling.

## Chrome preview
Keep ads off. Run flutter pub get then flutter run -d chrome --web-port=7357. Use one tab. The preview stores data in browser local storage for this origin. Refresh retains saved data. Flutter can launch a temporary profile, so export a backup before stopping. To reuse your normal Chrome profile, run flutter run -d web-server --web-port=7357 and open http://localhost:7357 in Chrome. Do not use private browsing for persistence. Site data deletion or browser quota limits can affect storage. Android data is separate. Browser sharing, email and downloads depend on browser support.
