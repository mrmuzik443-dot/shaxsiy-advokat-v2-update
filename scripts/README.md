# Release Script

`release.dart` publishes an already-built release APK. It reads the current app
version from `pubspec.yaml`, uploads the APK to Cloudflare R2, and updates the
Firebase Firestore update configuration.

## Required Files

- `.env` in the project root
- Firebase service account JSON at the path configured by
  `FIREBASE_SERVICE_ACCOUNT`
- Release APK at `build/app/outputs/flutter-apk/app-release.apk`

## Environment Values

The script reads these values from `.env`:

- `R2_ACCOUNT_ID`
- `R2_ACCESS_KEY_ID`
- `R2_SECRET_ACCESS_KEY`
- `R2_BUCKET`
- `R2_OBJECT`
- `FIREBASE_SERVICE_ACCOUNT`
- `FIREBASE_PROJECT_ID`

Do not commit real secrets.

## Release Flow

Build the release APK first:

```sh
flutter build apk --release
```

Then publish the existing APK:

```sh
dart run scripts/release.dart
```

The script never calls `flutter build`. If the APK is missing, it stops with:

```text
APK not found. Please run flutter build apk --release first.
```

After the command finishes successfully:

- The APK has been uploaded to Cloudflare R2.
- `app_config/force_update.latestVersion` matches the app version from
  `pubspec.yaml`.
- `app_config/force_update.updatedAt` is refreshed.
- No manual Firebase editing is needed.

The script updates only `latestVersion` and `updatedAt`. It does not change
`downloadUrl`, `minimumSupportedVersion`, `enabled`, `updateMessage`, or
`allowedPhones`.

If the R2 upload fails, Firestore is not updated.

Successful releases end with:

```text
==========================
Release completed
Version: x.x.x
Build: x
APK: OK
R2 Upload: OK
Firebase: OK
==========================
```
