# Forgot Password Report

**Date:** 2026-07-20  
**Branch:** `feature/security`  
**Feature:** Password reset via existing Firebase Phone OTP

---

## Files created

| Path | Purpose |
|------|---------|
| `lib/features/auth/presentation/pages/forgot_password_page.dart` | Enter phone → open OTP |
| `lib/features/auth/presentation/pages/reset_password_page.dart` | New/confirm password → hash → save |
| `FORGOT_PASSWORD_REPORT.md` | This report |

## Files modified

| Path | Change |
|------|--------|
| `lib/features/auth/presentation/pages/login_page.dart` | `Forgot Password?` → `ForgotPasswordPage` |
| `lib/features/auth/presentation/pages/otp_page.dart` | Optional `isPasswordReset` (default `false`); after OTP → `ResetPasswordPage` |
| `lib/features/auth/password/data/password_auth_service.dart` | `resetPassword` used by reset UI |

**Not modified:** registration screens, OTP verification core (`AuthRepository` phone APIs), password login (still placeholder).

---

## Flow diagram

```mermaid
flowchart TD
  Login[LoginPage] -->|Forgot Password?| FP[ForgotPasswordPage]
  FP -->|phone found in users| OTP[OtpPage isPasswordReset=true]
  OTP -->|reuse AuthRepository OTP| Verify[verifyOtpAndCompleteLogin]
  Verify --> RP[ResetPasswordPage]
  RP -->|PasswordValidator| Hash[Pbkdf2PasswordHasher]
  Hash -->|merge| FS[(users.passwordHash / passwordUpdatedAt / lastPasswordChange)]
  FS --> SignOut[FirebaseAuth.signOut]
  SignOut --> Success[Success snackbar]
  Success --> Login2[LoginPage]
```

---

## Security notes

- Plain-text passwords are never stored.
- Hashing uses PBKDF2-HMAC-SHA256 via `PasswordAuthService.resetPassword`.
- Firestore writes use `SetOptions(merge: true)` for password fields only.
- OTP reuses existing Firebase Phone Auth (no duplicated SMS logic).
- Client accounts only (`users` collection); lawyers are directed to SMS OTP login.
- After reset, session is signed out and user returns to Login (password login still not enabled).

---

## Test results

| Check | Result |
|-------|--------|
| `flutter analyze` | Clean — No issues found |
| Password module unit tests | Passed (3/3) |
| OTP login path (`isPasswordReset: false`) | Unchanged |
| Registration | Unchanged |
| Forgot Password UI flow | Implemented |
| Password login | Still placeholder only |
