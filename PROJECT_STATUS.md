# Project Status — Shaxsiy Advokat V2

Recovery point: `v1.0-mvp-stable`  
Generated: 2026-07-20

## Flutter / Dart

| Item | Value |
|------|--------|
| Flutter | 3.44.0 (stable) |
| Dart | 3.12.0 |
| Channel | stable |
| Framework revision | 559ffa3f75 (2026-05-15) |

## Release version

| Field | Value |
|-------|--------|
| `pubspec.yaml` version | `1.0.10+11` |
| versionName | `1.0.10` |
| versionCode | `11` |
| Firebase project | `shaxsiy-advokat-v2` |

## Firebase services currently used

- **Firebase Core** — app initialization (`firebase_core`, `lib/firebase_options.dart`)
- **Firebase Authentication** — phone OTP login (`firebase_auth`)
- **Cloud Firestore** — users, lawyers, cases, requests, notifications, app_config (`cloud_firestore`)
- **Firebase Storage** — profile / request file uploads (`firebase_storage`)
- **Firebase Cloud Messaging** — push notifications dependency present (`firebase_messaging`)

Configured platforms in `firebase_options.dart`: **Android**, **Web**.  
iOS / macOS / Windows / Linux options are not configured (throw `UnsupportedError`).

## Existing packages (`pubspec.yaml`)

### Dependencies

- `flutter` (SDK)
- `cupertino_icons: ^1.0.8`
- `firebase_core: ^4.0.0`
- `firebase_auth: ^6.0.0`
- `cloud_firestore: ^6.0.0`
- `firebase_storage: ^13.0.0`
- `firebase_messaging: ^16.0.0`
- `flutter_riverpod: ^3.3.2`
- `flutter_dotenv: ^6.0.1`
- `flutter_markdown: ^0.7.7+1`
- `uuid: ^4.5.3`
- `image_picker: ^1.2.3`
- `file_picker: ^11.0.2`
- `intl: ^0.20.3`
- `package_info_plus: ^8.3.0`
- `url_launcher: ^6.3.2`
- `http: ^1.6.0`
- `crypto: ^3.0.7`
- `googleapis_auth: ^2.3.3`

### Dev dependencies

- `flutter_test` (SDK)
- `integration_test` (SDK)
- `flutter_lints: ^6.0.0`

## Folder structure (top level)

```
shaxsiy_advokat_v2/
├── android/                 # Android host app + google-services.json
├── ios/                     # iOS host (Flutter template; Firebase iOS incomplete)
├── lib/                     # Application source
│   ├── core/
│   ├── features/
│   ├── models/
│   ├── firebase_options.dart
│   └── main.dart
├── scripts/                 # Release + MVP seed tooling
├── test/                    # Unit / widget tests
├── integration_test/
├── test_driver/
├── tool/
├── web/
├── linux/ macos/ windows/
├── pubspec.yaml
├── .env                     # Local secrets (gitignored)
├── PROJECT_STATUS.md
└── BACKUP_CHECKLIST.md
```

### `lib/features/` modules

`admin`, `ai`, `ai_assistant`, `app_update`, `auth`, `cabinet`, `calendar`, `case`, `case_completion`, `case_posting`, `chat`, `developer`, `guest`, `home`, `jobs`, `lawyers`, `legal_request`, `notifications`, `payment`, `profile`, `rating`, `splash`

## Current completed modules

- Splash / startup routing
- Guest mode (browse without login)
- Phone OTP auth (client auto-register; closed lawyer login)
- Client Home + bottom navigation
- Lawyer Home + lawyer profile / directory / filters
- Legal request wizard + lawyer request inbox
- Case workspace (accept request → case flow)
- Cabinet (client cases)
- Case chat
- Calendar (lawyer)
- Notifications (incl. app-update notification sync)
- Profile (client / lawyer profile surfaces)
- AI legal assistant UI + chat service wiring
- App update system (`app_config/force_update`, R2 release upload script)
- Admin lawyers surface
- Rating repository / case rating plumbing
- Release pipeline: `scripts/release.dart` (R2 upload + Firestore `latestVersion`)

## Current incomplete modules

- **Payment** — models / UI scaffolding exist; production payment provider and security hardening not implemented (next planned work)
- **Security hardening** — planned after this MVP recovery point
- **iOS production Firebase** — no `GoogleService-Info.plist`; `DefaultFirebaseOptions` unsupported for iOS
- **Desktop / non-Android Firebase** — Windows / macOS / Linux not configured in `firebase_options.dart`
- Some feature folders (`ai`, `jobs`, `case_posting`, `case_completion`) may be partial / legacy relative to primary production flows

## Known issues

- `release.dart` must not invoke `flutter build` (hang risk); build APK separately, then run release script
- iOS Firebase not production-ready
- Secrets (`.env`, keystores, service account JSON) must stay out of git
- Full `flutter analyze` was cleaned at last recovery prep; re-run before next major merge
- Investor / Play release signing depends on local `android/key.properties` + keystore (gitignored)

## Build status

| Check | Status |
|-------|--------|
| Flutter SDK | Available (3.44.0) |
| `pubspec.yaml` resolves | Yes (dependencies listed above) |
| Release APK present on disk | Yes — `build/app/outputs/flutter-apk/app-release.apk` |
| One-command publish | `dart run scripts/release.dart` (requires existing APK) |

## Android build status

| Check | Status |
|-------|--------|
| Android project | Present |
| `google-services.json` | Present (`android/app/google-services.json`) |
| `AndroidManifest.xml` | Present |
| Release signing config | Via local `key.properties` / keystore (not in git) |
| Release APK artifact | Present at last check |

## iOS build status

| Check | Status |
|-------|--------|
| iOS project (`ios/Runner`) | Present (Flutter template) |
| `GoogleService-Info.plist` | **Missing** |
| Firebase options for iOS | **Not configured** |
| Production iOS build | **Not ready** |

## Recovery tag

```
v1.0-mvp-stable
```

Commit message used for this recovery point:

```
Stable MVP before security and payment implementation
```
