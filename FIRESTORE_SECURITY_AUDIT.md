# FIRESTORE_SECURITY_AUDIT.md

**Date:** 2026-07-21  
**Project:** Shaxsiy Advokat V2  
**Type:** Security rules audit + production architecture design  
**Status:** **No rules deployed. `firestore.rules` not modified. No Flutter code modified.**

---

## Validation (current rules only)

| Check | Result |
|-------|--------|
| `firestore.rules` present, `rules_version = '2'` | Pass |
| Braces / match blocks structurally balanced | Pass (static review) |
| `firebase deploy --only firestore:rules --dry-run` | **Blocked** — CLI not authenticated |
| Firestore emulator compile | **Blocked** — emulator JAR download failed (network) |

Validation for this task = **static audit of committed rules** + app usage cross-check. Emulator/CLI compile must be re-run after `firebase login` before any future deploy.

---

## Risk summary

### Critical

| Risk | Evidence |
|------|----------|
| Any signed-in user can **read all `users`** (includes `passwordHash`) | `allow read: if isSignedIn()` |
| **`ai_messages`**: any signed-in **read/write all** | `allow read, write: if isSignedIn()` |
| Client can **forge `payments` ledger** income (`clientId == auth.uid` only) | `payments` create rule |
| Clients can set **case payment fields** freely on `legal_requests` update (no field allowlist) | Participant `allow update` |
| Planned **wallet / escrow / payment_history** have **no rules** (default deny today; unsafe if client writes are added later without Admin SDK) | Missing matches |

### High

| Risk | Evidence |
|------|----------|
| `login_audits` **create: if true** (unauthenticated spam / phone dump / cost) | Line 176 |
| `_counters` any signed-in **read/write** (case-number tampering) | `_counters` match |
| Lawyer **`requestPayment`** ledger write uses client's `clientId` → **denied** by current create rule | App vs rules mismatch |
| Lawyer marketplace query (`status in pending/waiting_for_offers`) needs non-participant reads → **denied**; errors swallowed → empty inbox | `legal_requests` read |
| Admin lawyer approve/reject uses client SDK update of **another** lawyer doc → **denied** by `isOwner(lawyerId)` | Admin vs rules mismatch |
| Notifications: any signed-in can **create for any userId** | `allow create: if isSignedIn()` |
| Pre-auth `users` phone lookup / create before OTP vs signed-in/owner rules | Auth flow vs rules |

### Medium

| Risk | Evidence |
|------|----------|
| `canCreateConversation()` operator precedence bug | `(signedIn && clientId) \|\| lawyerId` |
| Ratings: any signed-in can read all ratings | May be OK product-wise |
| No `isAdmin` / custom claims — admin is UI-only | `UserRoles.admin` in Firestore role field unused by rules |
| No Cloud Functions Admin SDK path for money yet | Payment still client-written |

### Low

| Risk | Evidence |
|------|----------|
| Guest-readable approved lawyers | Intentional for Guest Mode |
| Public `app_config` read | Intentional |

---

## Collections audited

| Collection (app name) | Rules today | App usage | Audit notes |
|----------------------|-------------|-----------|-------------|
| **users** | Signed-in read all; owner create/update | Auth, profile, password hash | Open read Critical |
| **lawyers** | Approved public read; signed-in read others; owner write | Directory, profiles, admin status | Admin write broken under rules |
| **cases** → `legal_requests` | Participant read/update; client create | Case workspace, payments fields | No payment field protection |
| **messages** → `conversations/{id}/messages` | Participants | Case chat | Mostly OK; create checks sender |
| **chat** → `conversations` | Participants | Case chat headers | Fix `canCreateConversation` |
| **payments** | Participant read; client create only | Case ledger live | Forgery + lawyer request fail |
| **payment_history** | **None** | Constants only | Deny client writes (Phase 1) |
| **wallets** | **None** | Constants / engine only | Backend-only writes |
| **wallet_history** | **None** | Constants only | Backend-only |
| **withdrawals** | **None** | Constants only | Backend-only |
| **invoices** | **None** | Constants only | Backend-only |
| **notifications** | Owner read/update; any signed-in create | App notifications | Create too open |
| **escrow** (planned) | **None** | Domain only | Backend-only |
| Also live: `ratings`, `calendar_events`, `ai_*`, `_counters`, `app_config`, `login_audits` | See risks | — | Must include in hardening |

There is **no** top-level `cases` or `chat` collection — cases = `legal_requests`; chat = `conversations` + `messages`.

---

## Recommended architecture

### Helper functions (target)

```javascript
function isAuthenticated() {
  return request.auth != null;
}

function isOwner(uid) {
  return isAuthenticated() && request.auth.uid == uid;
}

// Prefer Auth custom claims for production (set via Admin SDK).
function isLawyer() {
  return isAuthenticated()
    && request.auth.token.role == 'lawyer';
}

function isAdmin() {
  return isAuthenticated()
    && request.auth.token.role == 'admin';
}

// Client SDKs cannot forge this. Admin SDK / Cloud Functions bypass rules.
// Use only as documentation convention: money writes = Admin SDK.
function isCloudFunction() {
  return false; // never true for client; server uses Admin SDK
}

function userDoc() {
  return get(/databases/$(database)/documents/users/$(request.auth.uid)).data;
}

function isCaseParticipant(caseId) {
  return isAuthenticated()
    && exists(/databases/$(database)/documents/legal_requests/$(caseId))
    && (
      get(/databases/$(database)/documents/legal_requests/$(caseId)).data.clientId
        == request.auth.uid
      || get(/databases/$(database)/documents/legal_requests/$(caseId)).data.lawyerId
        == request.auth.uid
    );
}
```

**Note:** Until custom claims exist, temporary fallbacks may read `users/{uid}.role` / `lawyers/{uid}` — more expensive and race-prone. Prefer claims before Phase 2 money lockdown.

### Role matrix (least privilege)

| Collection | Client | Lawyer | Admin | Cloud Functions (Admin SDK) |
|------------|--------|--------|-------|------------------------------|
| `users` | R/W own (no `role`/`passwordHash` escalate) | R/W own | R all; limited W | Full |
| `lawyers` | R approved (guest+auth) | R/W own profile (not `status`) | R all; W `status` | Full |
| `legal_requests` | C own; R/U participant; marketplace N/A | R marketplace + own; U accept/decline | R all | Full |
| `conversations` / `messages` | R/W as participant | R/W as participant | R (support) | Full |
| `payments` (ledger) | **R own** only | **R own** only | R all | **C/U only** |
| `payment_history` | R own payment | R own | R | **C only** |
| `escrow` | R own | R own | R | **C/U only** |
| `wallets` / `wallet_history` / `wallet_summary` / `platform_wallet` | R own wallet | R own | R | **C/U only** |
| `withdrawals` | — | C request (or via CF); R own | Approve via CF | Preferred path |
| `invoices` | R own | R own | R | **C/U** |
| `notifications` | R/U/D own; C only for self or via CF | Same | R | Preferred create |
| `login_audits` | No client write (Phase 2) | — | R | C |
| `_counters` | No client write | No | — | **Only** |
| `ai_messages` | R/W own conversation | Same | — | — |
| `app_config` | R force/beta | R | — | W |

### Money / escrow policy (requirements 4–6)

```text
match /payments/{id} {
  allow read: if participant;
  allow create, update, delete: if false;  // Flutter: DENY
}
match /payment_history/{id} {
  allow read: if participant;
  allow write: if false;
}
match /wallets/{id} {
  allow read: if isOwner(resource.data.ownerId) || isAdmin();
  allow write: if false;
}
match /wallet_history/{id} {
  allow read: if isOwner(resource.data.ownerId) || isAdmin();
  allow write: if false;
}
match /escrow/{id} {
  allow read: if participant;
  allow write: if false;  // backend only
}
match /withdrawals/{id} {
  allow read: if isOwner(resource.data.lawyerId) || isAdmin();
  allow create: if false; // Phase 2: callable only (recommended)
  allow update, delete: if false;
}
match /invoices/{id} {
  allow read: if participant;
  allow write: if false;
}
```

All settlement / escrow release / wallet mutation = **Cloud Functions + Admin SDK** (or `isCloudFunction` pattern via callable).

### Recommended rules sketch (Phase 2 target — NOT applied)

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    function isAuthenticated() { return request.auth != null; }
    function isOwner(uid) { return isAuthenticated() && request.auth.uid == uid; }
    function isAdmin() { return isAuthenticated() && request.auth.token.role == 'admin'; }
    function isLawyer() { return isAuthenticated() && request.auth.token.role == 'lawyer'; }

    function isCaseParticipant(caseId) { /* as above */ }

    match /users/{uid} {
      allow get: if isOwner(uid) || isAdmin();
      allow list: if isAdmin(); // phone lookup → Cloud Function
      allow create: if isOwner(uid)
        && request.resource.data.role == 'Mijoz'; // or claim-driven
      allow update: if isOwner(uid)
        && !request.resource.data.diff(resource.data).affectedKeys()
            .hasAny(['role', 'passwordHash']); // hash via CF or controlled path
    }

    match /payments/{paymentId} {
      allow read: if isAuthenticated()
        && (resource.data.clientId == request.auth.uid
            || resource.data.lawyerId == request.auth.uid
            || isAdmin());
      allow write: if false;
    }

    match /wallets/{walletId} {
      allow read: if isOwner(resource.data.ownerId) || isAdmin();
      allow write: if false;
    }

    match /escrow/{escrowId} {
      allow read: if isCaseParticipant(resource.data.caseId) || isAdmin();
      allow write: if false;
    }

    match /payment_history/{id} {
      allow read: if isAuthenticated()
        && (resource.data.clientId == request.auth.uid
            || resource.data.lawyerId == request.auth.uid
            || isAdmin());
      allow write: if false;
    }

    // ... other collections per role matrix
  }
}
```

---

## Migration strategy

### Phase 1 — Safe rules (minimize breakages)

**Goal:** Close obvious holes without requiring Flutter payment/wallet/auth refactors.

| Change | Break risk | Mitigation |
|--------|------------|------------|
| Add **deny-all client writes** for unused: `payment_history`, `escrow`, `wallets`, `wallet_history`, `wallet_summary`, `platform_wallet`, `withdrawals`, `invoices`, `wallet_transactions`, `transactions` | None (unused) | Deploy first |
| Fix `canCreateConversation()` parentheses | Low | Unit-test chat create |
| Scope `ai_messages` to owning `userId` / conversation | Low–Med | Confirm AI message schema has `userId` |
| `login_audits`: `create: if isAuthenticated()` | Low (failed logins may lose audits) | Accept or move audits to CF |
| Notifications create: require `request.resource.data.userId` is string + size limits | Low | Keep cross-user notify for now **or** move writer to CF later |
| `_counters`: restrict write to transaction patterns if possible; else leave Phase 2 | Med | Case accept may break if locked early |

**Do not in Phase 1:**

- Deny all client `payments` writes (breaks live `submitClientPayment` / ledger)  
- Owner-only `users` list (breaks pre-OTP `findByPhone` until CF exists)  
- Custom-claims-only admin (breaks Admin UI until claims set)

**Optional Phase 1b (after measuring production):**

- Allow `payments` create if `lawyerId == auth.uid` **OR** `clientId == auth.uid` (fixes lawyer request; still forgeable — temporary)

### Phase 2 — Strict production rules

**Prerequisites (app/backend — separate tasks, not this PR):**

1. Custom claims: `role = client | lawyer | admin`  
2. Cloud Function: phone lookup + client bootstrap (replace pre-auth Firestore)  
3. Cloud Functions: payment settle, escrow, wallet mutations, withdrawal approve  
4. Move notification creates / login audits / counters to Admin SDK  
5. Admin lawyer approve via CF or admin claim + rules  
6. Lawyer marketplace: public pending request query via CF or controlled `status` + `visibility` fields with dedicated rules  

**Then:**

| Change | Effect |
|--------|--------|
| `payments` / escrow / wallets / invoices **client write: false** | Flutter payment logic must call callables |
| `users` get owner-only; no open list | Stops hash scraping |
| Field allowlists on `legal_requests` update (block client setting `paidAmount` / `paymentStatus`) | Stops forged case payment |
| `login_audits` client write false | Trustworthy audits |
| `_counters` client write false | Integrity |
| Admin rules via `isAdmin()` | Real admin RBAC |

### Deploy order (when approved later)

1. Rules unit tests (emulator) for Client / Lawyer / Admin / unauthenticated  
2. Staging project deploy  
3. Smoke: guest directory, OTP login, case chat, lawyer inbox, payment request/pay  
4. Production deploy in maintenance window  
5. Monitor permission-denied in Crashlytics / logs  

**This audit does not deploy.**

---

## Production readiness

| Area | Ready? |
|------|--------|
| Current committed rules for **real money** | **No** |
| Current rules for **demo / guest / OTP** | Conditional (known holes) |
| Phase 1 safe deny for unused money collections | **Ready to design/apply** (when user allows `firestore.rules` edit) |
| Phase 2 strict | **Blocked** on Functions + claims + Flutter payment move off client writes |
| Click / Payme | Requires Phase 2 money lockdown + server settlement |
| Eskiz | Mostly Auth/Functions; rules need secure `users` + audits |

**Verdict:** Design is production-capable; **committed rules are not**. Apply Phase 1 only after explicit approval to edit `firestore.rules`. Phase 2 only after backend settlement exists — otherwise the live payment UI will break.

---

## Current vs required helpers

| Helper | Today | Recommended |
|--------|-------|-------------|
| `isAuthenticated` / `isSignedIn` | `isSignedIn()` | Rename alias OK |
| `isOwner` | Yes | Keep |
| `isLawyer` | Missing | Add (claims) |
| `isAdmin` | Missing | Add (claims) |
| `isCloudFunction` | N/A (Admin SDK bypasses) | Document; don’t rely on client token |

---

## Explicit non-actions (this task)

- Did **not** modify `firestore.rules`  
- Did **not** deploy rules  
- Did **not** modify Flutter UI / Auth / Payment / Wallet logic  
- Deliverable = this document only  

---

## Next step (requires explicit user approval)

1. Implement Phase 1 in `firestore.rules`  
2. Add emulator rules tests  
3. `firebase deploy --only firestore:rules` on staging  

Do not proceed until approved.
