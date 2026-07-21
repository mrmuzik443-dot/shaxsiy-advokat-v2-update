# Password Login Report

**Date:** 2026-07-20  
**Branch:** `feature/security`

## Files modified

| Path | Change |
|------|--------|
| `lib/features/auth/presentation/pages/login_page.dart` | Real `loginWithPassword()` |
| `lib/features/auth/password/data/password_auth_service.dart` | Hash verify + Firebase Email/Password sync/sign-in |
| `lib/features/auth/password/data/phone_auth_email.dart` | **Created** — phone → synthetic email |
| `lib/features/auth/password/data/login_audit_logger.dart` | **Created** — audit events |
| `lib/features/auth/password/password.dart` | Exports |
| `lib/features/auth/presentation/pages/reset_password_page.dart` | Pass phone; sync Firebase Auth on reset |
| `lib/features/auth/presentation/pages/otp_page.dart` | Pass phone into ResetPasswordPage |
| `firestore.rules` | `login_audits` create allowed |

## Authentication flow

```
Phone + Password (Kirish)
  → Find users/{phone}
  → If no passwordHash → "Бу аккаунт учун ҳали парол ўрнатилмаган..."
  → verifyPassword (PBKDF2 hash, never plain compare/store)
  → If false → "Парол нотўғри."
  → signInWithEmailAndPassword (phone-derived email, linked at Forgot Password)
  → updateLastLogin
  → audit success
  → PostAuthNavigation → Home
```

SMS OTP / Registration / Forgot Password OTP paths remain separate and unchanged in behavior.

## Security notes

- Plain-text passwords are never written to Firestore.
- Hash verification uses constant-time compare in `Pbkdf2PasswordHasher`.
- Firebase Auth session is required for app features (`currentUser`).
- Email/Password is linked during Forgot Password reset while Phone OTP session is active.
- Audit events: `password_login_success`, `password_login_failed`, `password_not_configured`.

## Test checklist

| Check | Expected |
|-------|----------|
| Continue with SMS OTP | Opens existing OTP flow |
| Registration | Still OTP-based |
| Forgot Password | OTP → set password → Login |
| Password login (hash set + Firebase linked) | Home |
| Wrong password | `Парол нотўғри.` |
| No password on account | Cyrillic “not set” message |
| `flutter analyze` | Clean — No issues found |
| Password module unit tests | Passed |
| APK build | Failed — Java SSL / Gradle download (`PKIX`), environment issue (see `BUILD_ENVIRONMENT_REPORT.md`) |

## Known limitations

- Password login requires a prior Forgot Password (or create) that linked Firebase Email/Password while signed in via OTP.
- Pre-auth Firestore `users` reads depend on deployed rules (same as existing OTP lookup).
- `login_audits` create is open (append-only); tighten when admin auth is ready.
- APK build may still fail on this machine due to Java SSL / Gradle download (environment).
