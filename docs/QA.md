# Verification report

## Executed

- Standalone Dart 3.13.5 with Flutter 3.47.7 SDK libraries. Dart package resolution succeeded via a temporary local mirror of pub.dev after a TLS error. The distributed lockfile uses the public pub.dev host. No mirror is needed by the project.
- dart analyze on the default project including the test sources returned No issues found. A temporary copy with google_mobile_ads enabled also returned No issues found for dart analyze lib.
- dart tool/check.dart passed 18 checks. See model-checks.txt. These exercise the actual model and JSON reader in memory. They do not test Android database persistence.
- Ran flutter_launcher_icons through its standalone Dart entry point. Checked the master dimensions and Android resources. Generated both legal HTML files from the bundled text.
- Enabled the advertising variant in a separate copy and disabled it again. Confirmed the original dependency file and Dart implementation were restored and the AdMob app ID removed.

## Pending verification

Automatic approval review rejected the Flutter CLI after a cloud metadata request. There is no successful flutter doctor, flutter pub get, flutter analyze, flutter test or flutter build apk --debug result. No emulator, device, release build or signing verification was completed. This archive is source code pending Android QA.

Run verify.ps1 and review doctor warnings. Then verify the following on a small Android phone, a tablet, and a device with enlarged system text.

1. Confirm native splash, onboarding, Skip and subsequent cold start. Check each tab, collection and information route in both themes.
2. Create and edit notes and checklists. Test emoji, blank titles and long text. Background, relaunch and reboot after save. Check preferences and timestamps. Simulate full storage and retry.
3. Reorder, edit, check, uncheck and remove list items. Check counts, clear confirmation, duplicate independence, favorites, pins, all sort orders and global search.
4. Test category creation, duplicate rejection, rename and deletion with archived and trashed records. Cancel and confirm each deletion. Restore a deleted item, then verify permanent removal.
5. Save a backup, change a record, cancel restore, reject malformed JSON and restore the original. Compare contents and settings after restart. Test large libraries, local file access, text export, clipboard, native sharing, haptics and mail fallback.
6. Test airplane mode. Inspect the merged release manifest and dependencies. For the optional ads build use only test IDs. Check consent, privacy controls and the Settings banner. Check absence of ads while editing and during checklist actions.
7. Build signed APK and AAB, check signing certificate and version, then install from a Play internal test track before publishing.
