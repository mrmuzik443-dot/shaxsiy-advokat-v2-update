# Authentication & SMS OTP Architecture Report

**Project:** Shaxsiy Advokat V2  
**Branch:** `feature/security`  
**Recovery point:** `v1.0-mvp-stable`  
**Date:** 2026-07-20  
**Mode:** Read-only audit (no application code changes)

---

## Executive summary

| Topic | Finding |
|--------|---------|
| Auth model | Firebase **Phone Auth only** (SMS OTP) |
| SMS provider | Firebase Authentication Phone APIs only |
| Password auth | **Does not exist** |
| Cloud Functions | **None** in repository |
| App Check | **Not integrated** |
| Identity stores | Firestore `users`, `lawyers` |

---

## 1. Where user registration starts

### Client registration

| Step | Location |
|------|----------|
| UI entry | `lib/features/auth/presentation/pages/register_page.dart` → `_onContinue` |
| Explicit register | User opens Login → “Ro'yxatdan o'tish” → `RegisterPage` |
| Pre-OTP write | `AuthRepository.registerClient` → `FirestoreUserRepository.createOrUpdateClient` writes `users` **before** OTP |
| OTP screen | Pushes `OtpPage(..., isRegistration: true, role: Mijoz)` |

### Auto client registration (login path)

| Step | Location |
|------|----------|
| Trigger | `login_page.dart` → `_onLogin` when `findUserByPhone` returns null |
| Rule | Unknown phone (not in `lawyers`) is auto-registered as client |
| Write | `AuthRepository.registerClient` → `users` doc, then `OtpPage` |

### Lawyer registration

| Step | Location |
|------|----------|
| UI entry | `RegisterPage` with role Advokat |
| Pre-OTP | **No** Firestore lawyer write yet |
| Post-OTP | `otp_page.dart` → `_finishLogin` → `AuthRepository.createMinimalLawyerProfile` → `lawyers/{uid}` |

**Note:** `lawyer_register_page.dart` exists but is not part of the live Login → Register → OTP path.

---

## 2. Where SMS OTP is requested

| Trigger | File | Method |
|---------|------|--------|
| On OTP screen open | `lib/features/auth/presentation/pages/otp_page.dart` | `initState` → `_sendVerificationCode()` |
| Resend | `otp_page.dart` | `_onResendTap` → `_sendVerificationCode(forceResendingToken: …)` |
| Repository | `lib/features/auth/data/auth_repository.dart` | `startPhoneVerification` / `resendPhoneVerification` → `_requestPhoneVerification` |

OTP is requested **after** Login/Register navigation reaches `OtpPage`, not from Login itself.

---

## 3. Files that communicate with the SMS provider

SMS is delivered only through **Firebase Phone Authentication**. There is no Twilio/Nexmo/custom SMS SDK.

| File | API |
|------|-----|
| `lib/features/auth/data/auth_repository.dart` | `FirebaseAuth.verifyPhoneNumber` (mobile) |
| `lib/features/auth/data/auth_repository.dart` | `FirebaseAuth.signInWithPhoneNumber` (web) |
| `lib/features/auth/data/auth_repository.dart` | `PhoneAuthProvider.credential` + `signInWithCredential` |

Supporting types:

- `lib/features/auth/data/models/phone_verification_session.dart` — holds `verificationId` / web `ConfirmationResult`

---

## 4. Files that communicate with Firebase Authentication

### Primary auth

| File | Usage |
|------|--------|
| `lib/features/auth/data/auth_repository.dart` | Phone verify, credential sign-in, last-login helpers |
| `lib/features/auth/presentation/pages/otp_page.dart` | Orchestrates OTP send/verify |
| `lib/features/auth/presentation/pages/login_page.dart` | Pre-OTP identity lookup / auto-register |
| `lib/features/auth/presentation/pages/register_page.dart` | Pre-OTP client create |
| `lib/features/auth/presentation/navigation/post_auth_navigation.dart` | Post-session role routing |
| `lib/features/splash/presentation/pages/splash_page.dart` | Session restore via `currentUser` / `authStateChanges` |
| `lib/features/profile/data/repositories/firestore_profile_repository.dart` | `signOut()`, provider checks |
| `lib/main.dart` | Firebase init; web debug `appVerificationDisabledForTesting` |

### Secondary (uid / session consumers)

Examples: `firestore_user_repository.dart`, `firestore_lawyer_repository.dart`, guest helpers, case/chat/payment/legal_request repositories — use `FirebaseAuth.instance.currentUser` for ownership, not for OTP.

---

## 5. How OTP verification currently works

```
LoginPage / RegisterPage
  → OtpPage (SMS requested on open)
  → User enters code (OtpPinInput)
  → AuthRepository.verifyOtpAndCompleteLogin
       ├─ autoVerified (Android instant verification): skip re-entry
       ├─ web: ConfirmationResult.confirm(otp)
       └─ mobile: PhoneAuthProvider.credential → signInWithCredential
  → update lastLogin on users / lawyers
  → OtpPage._finishLogin
       ├─ lawyer registration → createMinimalLawyerProfile → LawyerHomeScreen
       └─ else → PostAuthNavigation.navigate
            ├─ Admin → AdminLawyersPage
            ├─ Lawyer → LawyerHomeScreen / rejected / pending flows
            └─ Client → HomePage (+ GuestAuthGate pending action resume)
```

Key methods:

- `OtpPage._onOtpCompleted`
- `AuthRepository.verifyOtpAndCompleteLogin`
- `AuthRepository._signInWithSmsCode`
- `OtpPage._finishLogin`
- `PostAuthNavigation.navigate`

Test OTP `111111` is configured in Firebase Console for test numbers (not hardcoded in Dart), per project rules.

---

## 6. Where login starts

| Entry | Path |
|-------|------|
| Guest protected action | `GuestAuthHelper.requireAuth` → `LoginPage(fromGuestGate: true)` |
| Explicit login | Navigation to `LoginPage` (e.g. after lawyer logout / rejected flows) |
| Core handler | `login_page.dart` → `_onLogin` |
| Session restore (already signed in) | `splash_page.dart` → `PostAuthNavigation` (skips Login) |

Logout returns to `HomePage(guestMode: true)`, not Login.

---

## 7. Does password authentication already exist?

**No.**

Evidence:

- No uses of `signInWithEmailAndPassword`, `createUserWithEmailAndPassword`, `EmailAuthProvider`, `sendPasswordResetEmail`, `updatePassword`, or password credential linking anywhere under `lib/`.
- Only phone credential APIs exist in `AuthRepository`.
- `security_page.dart` titled “Xavfsizlik va Parol” shows a password info card only when `!isPhoneAuthentication` — with phone-only login that branch never activates. UI stub only.

---

## 8. Screens that will need modification

### Phone + Password login

| Screen / layer | Change needed |
|----------------|---------------|
| `login_page.dart` | Password field; branch OTP vs password sign-in |
| `auth_repository.dart` | Password sign-in / link / set-password APIs |
| `security_page.dart` | Set / change password (title already implies it) |
| `firestore_profile_repository.dart` | Provider detection already partial |
| `guest_auth_helper.dart` | Still opens Login; may need password UX |
| Possibly `register_page.dart` | Optional password collection after first OTP |

### Forgot Password

| Screen / layer | Change needed |
|----------------|---------------|
| **New** forgot / reset screens | None exist today |
| `login_page.dart` | “Forgot password?” entry |
| `auth_repository.dart` | Reset orchestration |
| Backend | Stock email reset does **not** fit phone-primary; needs custom design (OTP re-verify → set password, and/or Cloud Functions) |

### First-time OTP verification

| Screen / layer | Change needed |
|----------------|---------------|
| `otp_page.dart` | Gate when phone not yet verified / password not set |
| `login_page.dart` | Skip OTP when password already established |
| `register_page.dart` | Align first-time flow |
| `security_page.dart` | Manage password after first verify |
| Firestore user/lawyer models | Flags such as `phoneVerifiedAt`, `hasPassword` |

Navigation architecture must stay frozen (extend existing Login → OTP → Home stack only).

---

## 9. Backend services that will need changes

| Service | Current | Needed |
|---------|---------|--------|
| Firebase Authentication | Phone Auth | Password provider and/or custom claims; phone↔password linking; App Check enforcement |
| Cloud Functions | **Absent** | Rate limiting, login audit writes, password-reset orchestration, privileged ops, API secret proxy |
| Cloud Firestore | Client SDK | Schema fields + tighter rules |
| Firebase App Check | Absent | Play Integrity / DeviceCheck + Auth/Firestore enforcement |
| Firebase Console | External | SMS quotas, test numbers, abuse / blocking functions |
| AI / payments backends | Partial / planned | Secrets must stay server-side (never ship in app) |

`firebase.json` currently wires Firestore rules only — no Functions package in repo.

---

## 10. Firestore collections / documents that will need changes

### Already used for auth identity

| Collection | Role |
|------------|------|
| `users` | Clients (and admin role docs); created pre-OTP for clients |
| `lawyers` | Lawyer profiles; created post-OTP for new lawyers; closed login for existing |

Typical fields today: `phone`, `role`, `firstName`, `lastName`, `isVerified`, `status`, `lastLogin`, `authUids`, timestamps.

### Likely schema additions for security phase

| Collection / field | Purpose |
|--------------------|---------|
| `users.hasPassword` / `passwordSetAt` | Gate OTP vs password login |
| `users.phoneVerifiedAt` | First-time OTP completion (`isVerified` exists but is not flipped true after OTP in inspected code) |
| `lawyers.*` same flags | Lawyer parity |
| `login_audits` (new) | Login audit trail (server-written) |
| Rate-limit / throttle docs | Optional CF-managed counters |

### Rules (`firestore.rules`) — tension to resolve

```
match /users/{uid} {
  allow read: if isSignedIn();
  allow create, update: if isOwner(uid);
}
```

Login/register perform `findByPhone` / `createOrUpdateClient` **before** Auth session. That conflicts with “signed-in only” user reads/creates unless deployed rules differ from this file. Security work must reconcile pre-OTP lookups with rules without opening PII broadly.

---

## 11. Current security risks

1. **SMS abuse / cost** — OTP fires when `OtpPage` opens; only client-side resend cooldown; no App Check or server rate limit.
2. **No App Check** — Auth and Firestore callable without attested clients.
3. **Pre-auth Firestore access** — phone lookup / client create before OTP vs committed rules.
4. **Over-broad `users` reads** — any signed-in user can read all `users` docs (PII).
5. **`isVerified` not set after OTP** — cannot trust field for verified-phone product logic.
6. **Web debug disables app verification** (`main.dart`) — must never ship in release.
7. **Client Firebase API keys** expected, but weak without App Check + API restrictions.
8. **No Cloud Functions** for privileged/audit/rate-limit operations.
9. **No session policy** — indefinite persistence; no idle timeout / remote revoke beyond `signOut`.
10. **Auto client registration** — OTP possession alone creates accounts (intended) without throttling → spam risk.
11. **Wide rules elsewhere** (e.g. some AI-related paths) increase blast radius once authenticated.
12. **Password UI stub** may imply capability that does not exist.

---

## Current authentication flow

```mermaid
flowchart TD
  Splash[SplashPage] -->|no Auth| Guest[HomePage guestMode]
  Splash -->|Auth session| PostAuth[PostAuthNavigation]
  Guest -->|protected action| Login[LoginPage]
  Login -->|known phone| OTP[OtpPage]
  Login -->|unknown phone| AutoClient[registerClient → users]
  AutoClient --> OTP
  Login --> Reg[RegisterPage]
  Reg -->|client| CreateUser[createOrUpdateClient]
  CreateUser --> OTP
  Reg -->|lawyer| OTP
  OTP --> FA[FirebaseAuth Phone SMS]
  FA --> Verify[verifyOtpAndCompleteLogin]
  Verify -->|lawyer reg| MinLawyer[createMinimalLawyerProfile]
  MinLawyer --> LawyerHome[LawyerHomeScreen]
  Verify -->|else| PostAuth
```

---

## Current OTP flow

1. Navigate to `OtpPage` with normalized phone (+ optional names/role/doc id).
2. Immediately call `startPhoneVerification`.
3. Firebase sends SMS (or auto-retrieves / auto-verifies on some Android devices).
4. User submits 6-digit code (or auto path).
5. `signInWithCredential` / web `confirm` establishes Firebase Auth session.
6. Update `lastLogin`; migrate client doc id to Auth uid when needed.
7. Finish to role home via `_finishLogin` / `PostAuthNavigation`.

---

## Required changes (security phase mapping)

| Objective | Required work |
|-----------|----------------|
| SMS OTP optimization | Gate OTP send; align pre/post-OTP Firestore writes with rules; reduce unnecessary SMS |
| Password authentication | New Auth APIs + Login/Security/Register UX + provider linking |
| Firebase App Check | Client SDK + console enforcement |
| Rate limiting | Cloud Functions / Blocking Functions (client cooldown insufficient) |
| Login audit | New collection + server writes on success/failure |
| API secret protection | Keep secrets in CF / server; never ship production secrets in app |
| Session management | Idle timeout / re-auth / optional multi-device revoke |

---

## Risk assessment

| Area | Risk level | Notes |
|------|------------|-------|
| SMS cost / abuse | **High** | Open OTP path without App Check / server throttle |
| Identity PII exposure | **High** | Broad authenticated `users` reads |
| Rules vs pre-OTP flow | **High** | Fragility / possible over-permissive deployed rules |
| Missing password | **Medium** | Product gap; not a live exploit by itself |
| Session longevity | **Medium** | Stolen device / shared device exposure |
| Secrets in client | **Medium** (rising) | Critical once AI/payment secrets are added |

---

## Complexity

| Change area | Complexity |
|-------------|------------|
| SMS OTP optimization (flow + rules) | **Medium** |
| Firebase App Check | **Medium** |
| Rate limiting (server) | **High** |
| Login audit | **Medium** |
| Password authentication | **High** |
| Forgot Password (phone-centric) | **High** |
| First-time OTP → password | **Medium–High** |
| API secret protection | **Medium** |
| Session management | **Medium** |
| Firestore auth rules hardening | **High** |

Overall security phase complexity: **High**.

---

## Estimated implementation order

1. **SMS OTP optimization + Firestore rules alignment** — fix identity bootstrap before adding providers.  
2. **Firebase App Check** — prerequisite for meaningful abuse controls.  
3. **Rate limiting** (Cloud Functions / Blocking Functions).  
4. **Login audit** trail.  
5. **Password authentication** + Security page set/change password.  
6. **First-time OTP verification** gating (OTP once → password thereafter).  
7. **Forgot Password** (custom phone-safe design).  
8. **API secret protection** as AI/payments secrets appear.  
9. **Session management** (timeout / re-auth / revoke).

---

## Key file checklist

| Concern | Path |
|---------|------|
| Login | `lib/features/auth/presentation/pages/login_page.dart` |
| Register | `lib/features/auth/presentation/pages/register_page.dart` |
| OTP UI | `lib/features/auth/presentation/pages/otp_page.dart` |
| Auth + SMS | `lib/features/auth/data/auth_repository.dart` |
| Users | `lib/features/auth/data/firestore_user_repository.dart` |
| Lawyers | `lib/features/lawyers/data/firestore_lawyer_repository.dart` |
| Post-auth | `lib/features/auth/presentation/navigation/post_auth_navigation.dart` |
| Guest gate | `lib/features/guest/guest_auth_helper.dart`, `guest_auth_gate.dart` |
| Splash | `lib/features/splash/presentation/pages/splash_page.dart` |
| Security UI stub | `lib/features/profile/presentation/pages/security_page.dart` |
| Rules | `firestore.rules` |

---

## Bottom line

The app is a **phone-OTP-only Firebase Auth** system centered on `AuthRepository` + `OtpPage`, with identity in Firestore `users` / `lawyers`. Password auth, App Check, Cloud Functions, server rate limits, and login audit **do not exist yet**. Highest-leverage next work: align OTP/Firestore rules, add App Check + server throttling/audit, then introduce password and first-time OTP carefully without changing frozen navigation.
