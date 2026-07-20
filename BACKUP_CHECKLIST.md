# Backup Checklist — `v1.0-mvp-stable`

Recovery point before security and payment implementation.  
Verify each item is preserved locally (and in the git tag where applicable).

## Checklist

- [x] ✓ Firebase Configuration  
  - `lib/firebase_options.dart`  
  - Firebase project: `shaxsiy-advokat-v2`  
  - Android + Web options present

- [x] ✓ Firestore  
  - App uses `cloud_firestore`  
  - Key docs/collections include `users`, `lawyers`, `app_config/force_update`, notifications, cases/requests  
  - Indexes: `firestore.indexes.json` (if present in root)

- [x] ✓ Storage  
  - `firebase_storage` integrated  
  - Bucket referenced via Firebase options / uploads in lawyer & legal-request flows

- [x] ✓ `.env`  
  - Present in project root (gitignored)  
  - Contains R2 + Firebase service account path placeholders/values  
  - **Do not commit** real secrets

- [x] ✓ Google Services  
  - `android/app/google-services.json` present  
  - iOS `GoogleService-Info.plist` **not** present (documented gap)

- [x] ✓ Android Manifest  
  - `android/app/src/main/AndroidManifest.xml` present  
  - Includes url_launcher package visibility queries (`https`, `tel`)

- [x] ✓ `pubspec.yaml`  
  - Version: `1.0.10+11`  
  - Dependencies locked via `pubspec.lock`

- [x] ✓ R2 configuration  
  - `.env`: `R2_ACCOUNT_ID`, `R2_ACCESS_KEY_ID`, `R2_SECRET_ACCESS_KEY`, `R2_BUCKET`, `R2_OBJECT`  
  - Upload logic: `scripts/release.dart`

- [x] ✓ Build scripts  
  - `scripts/release.dart` — upload APK to R2 + update Firestore `latestVersion`  
  - `scripts/README.md` — release instructions  
  - `scripts/mvp_seed/` — seed / verify helpers (Node)

## Restore notes

1. Check out tag: `git checkout v1.0-mvp-stable`
2. Restore local secrets (not in git): `.env`, `android/key.properties`, keystore, Firebase service account JSON
3. `flutter pub get`
4. `flutter build apk --release`
5. Optional publish: `dart run scripts/release.dart`
