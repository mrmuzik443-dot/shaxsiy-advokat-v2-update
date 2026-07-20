# Password Implementation Plan

**Branch:** `feature/security`  
**Date:** 2026-07-20  
**Status:** Architecture prepared — **not wired** to Login / OTP / Register

---

## Goal

Prepare password authentication so the next step can enable Phone + Password without removing Firebase Phone OTP.

---

## Files created

| Path | Purpose |
|------|---------|
| `lib/features/auth/password/password.dart` | Module exports |
| `lib/features/auth/password/domain/password_validator.dart` | Strength rules |
| `lib/features/auth/password/domain/user_password_fields.dart` | Firestore password field model |
| `lib/features/auth/password/domain/password_auth_repository.dart` | Repository interface |
| `lib/features/auth/password/data/password_hasher.dart` | PBKDF2-HMAC-SHA256 hasher |
| `lib/features/auth/password/data/firestore_password_auth_repository.dart` | Merge-only Firestore writes |
| `lib/features/auth/password/data/password_auth_service.dart` | `createPassword` / `verifyPassword` / `updatePassword` / `resetPassword` |
| `test/features/auth/password/password_module_test.dart` | Validator + hasher tests |
| `PASSWORD_IMPLEMENTATION_PLAN.md` | This document |

---

## Files modified

| Path | Change |
|------|--------|
| `lib/features/auth/data/models/user_document.dart` | Optional `passwordFields` read support; registration map omits password keys |
| `lib/features/auth/data/firestore_user_repository.dart` | Comment: password fields never wiped by client bootstrap merge |
| `lib/features/auth/data/auth_repository.dart` | TODO for future `PasswordAuthService` injection |

**Not modified (OTP unchanged):**

- `login_page.dart`
- `otp_page.dart`
- `register_page.dart`
- Phone Auth methods in `auth_repository.dart`

---

## Architecture diagram

```mermaid
flowchart LR
  subgraph prepared [Prepared - not connected]
    PVS[PasswordValidator]
    PH[Pbkdf2PasswordHasher]
    PAS[PasswordAuthService]
    PAR[PasswordAuthRepository]
    FPAR[FirestorePasswordAuthRepository]
    PVS --> PAS
    PH --> PAS
    PAS --> PAR
    PAR --> FPAR
    FPAR --> Users[(users collection)]
  end

  subgraph live [Live OTP path - unchanged]
    Login[LoginPage] --> OTP[OtpPage]
    Reg[RegisterPage] --> OTP
    OTP --> AR[AuthRepository Phone Auth]
    AR --> FA[FirebaseAuth]
    AR --> FUR[FirestoreUserRepository]
  end
```

### Methods prepared (service)

- `createPassword(userId, plainPassword)` — validate → hash → merge Firestore
- `verifyPassword(userId, plainPassword)` — read hash → verify
- `updatePassword(userId, plainPassword)` — validate → hash → merge
- `resetPassword(userId, plainPassword)` — validate → hash → merge

### Firestore fields supported (optional / missing-safe)

- `passwordHash`
- `passwordUpdatedAt`
- `lastPasswordChange`

Writes use `SetOptions(merge: true)` so existing user documents are not overwritten.

Plain-text passwords are never stored.

---

## Next implementation step

1. Keep OTP as first-time verification / recovery.
2. After successful OTP (first time), call `PasswordAuthService.createPassword`.
3. On later logins, if `hasPasswordConfigured`, accept Phone + Password via `verifyPassword` (or Firebase Auth password linking — preferred long-term).
4. Extend `SecurityPage` for set/change password UI.
5. Add Forgot Password screen that re-verifies via OTP then `resetPassword`.
6. Add App Check + rate limiting + login audit before enabling in production.
7. Re-evaluate moving hashing to Cloud Functions / Firebase Auth so hashes are not written from the client.

---

## Risk assessment

| Risk | Level | Mitigation |
|------|-------|------------|
| Accidental OTP breakage | Low | Module not wired to Login/OTP |
| Client-side hash storage | Medium | TODOs; prefer CF / Firebase Auth next |
| Existing users missing fields | Low | Optional fields; null = no password |
| Merge wiping profile | Low | Password repo writes only password keys |
| Weak passwords | Low | Validator enforced in service methods |

Overall risk of this preparation step: **Low** (no UI/auth flow wiring).

---

## Confirmation checklist

- [x] Firebase Phone Authentication retained
- [x] OTP flow files unmodified
- [x] Registration bootstrap does not write/clear password fields
- [x] No plain-text password storage
- [x] Methods prepared, not connected to screens
