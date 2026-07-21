# ARCHITECTURE_AUDIT_REPORT.md

**Date:** 2026-07-21  
**Project:** Shaxsiy Advokat V2 (`shaxsiy-advokat-v2`)  
**Type:** Architecture audit only — **no application code modified**

---

## Executive summary

The app is a **feature-first Flutter + Firebase** product with a working Guest Mode, Firebase Phone OTP login, case workflow, and a **live case-payment ledger**. Parallel scaffolds for payment lifecycle, wallet engine, and Cloud Functions (Eskiz) exist but are **mostly unwired**.

**Overall architecture score: 5.5 / 10**

Strong enough to continue product demos and case flows; **not ready** for real Click/Payme money or Eskiz-backed OTP without security and consolidation work.

---

## Risk scores (1 = safe, 10 = critical)

| Module | Score | Snapshot |
|--------|------:|----------|
| **Authentication** | **7** | OTP works; rules/App Check/password-hash exposure gaps |
| **Payment** | **8** | Dual architectures; client-trusted settlement; collection collision |
| **Wallet** | **6** | Unused engine (low blast radius); high design risk if dual models wired |
| **Cloud Functions** | **3** | Scaffold only — low attack surface, not operational |
| **Firestore** | **8** | Over-permissive rules; marketplace/payment mismatches |
| **Overall Architecture** | **6** | Feature folders OK; coupling + unfinished payment domain |

---

## Risk summary by severity

### Critical

| ID | Finding | Module |
|----|---------|--------|
| C1 | Any signed-in user can **read all `users`** (includes `passwordHash`) | Auth / Firestore |
| C2 | **`ai_messages`**: any signed-in read/write all | Firestore |
| C3 | Two different **`PaymentStatus`** types (string ledger vs lifecycle enum) | Payment |
| C4 | Collection name **`payments`** claimed by live case ledger **and** new lifecycle constants | Payment / Firestore |
| C5 | Client can mark cases paid / forge `payments` ledger rows (no gateway proof) | Payment / Firestore |
| C6 | Pre-auth `users` lookups/creates vs rules requiring signed-in / owner — **app↔rules mismatch** | Auth / Firestore |

### High

| ID | Finding | Module |
|----|---------|--------|
| H1 | `login_audits` **create: if true** (spam / DoS / fake audits) | Auth / Firestore |
| H2 | No **Firebase App Check** | Auth / Functions |
| H3 | Dual password truth: Firestore PBKDF2 hash + synthetic Email/Password | Auth |
| H4 | Lawyer `requestPayment` ledger create likely **denied** by `clientId == auth.uid` rule | Payment / Firestore |
| H5 | Triple payment stacks (case ledger / lifecycle / foundation); new layers unused | Payment |
| H6 | `LawyerBalance` vs `LawyerWallet` duplication | Wallet |
| H7 | `_counters` writable by any signed-in user | Firestore |
| H8 | Lawyer marketplace query vs participant-only `legal_requests` read rules | Firestore |
| H9 | OTP/SMS locked to Firebase Phone Auth — no Eskiz port in Flutter | Auth / Functions |
| H10 | Feature coupling: cabinet↔case, lawyers↔legal_request; Firebase in UI | Architecture |
| H11 | Notifications: any signed-in can create for any `userId` | Firestore |

### Medium

| ID | Finding | Module |
|----|---------|--------|
| M1 | Auth pages construct repos/services directly (weak DI) | Auth |
| M2 | Cloud Functions: secrets declared, **no callables**, stubs throw | Functions |
| M3 | Payment state machine / wallet engine lack persistence, idempotency, full guards | Payment / Wallet |
| M4 | Multi-provider: enums/interfaces yes; no Uzum adapter, webhooks, or UI mapping | Payment |
| M5 | `firestore.indexes.json` not wired in `firebase.json` | Firestore |
| M6 | Money as `double`; case + ledger writes not always atomic | Payment |
| M7 | Client-side monthly income aggregation | Payment |
| M8 | Orphan `users` docs if OTP abandoned after auto-reg | Auth |
| M9 | Domain use cases importing data layer (DI inverted) | Architecture |
| M10 | Nested `ProviderScope` / duplicate `chatRepositoryProvider` names | Architecture |

### Low

| ID | Finding | Module |
|----|---------|--------|
| L1 | Dead: `UnregisteredPhoneDialog`, unused `SimulatedPaymentProcessor` provider, unused `completePayment` | Auth / Payment |
| L2 | Stale TODOs / barrel comments vs live password wiring | Auth |
| L3 | AI vs case `ChatRepository` name collision | Architecture |
| L4 | Empty `PaymentsTab` stub UI | Payment |
| L5 | Mixed UX languages on login | Auth |

---

## Module deep-dives

### Authentication (score 7)

**Strengths:** Guest Mode, client auto-registration, closed lawyer login, Firebase Phone OTP, password submodule with hasher/validator, guest→OTP→resume flow.

**Weaknesses:** God-object `AuthRepository`; no SMS abstraction; password dual-store; open audits; readable hashes; no App Check; pre-auth vs rules conflict.

### Payment (score 8)

**Live path:** `CasePaymentTab` / `PaymentPage` → `FirestoreCasePaymentRepository` + `payments` ledger + string `PaymentStatus`.

**Scaffold (unwired):** `Payment` enum lifecycle, `PaymentWorkflowService`, `PaymentLifecycleRepository`, `PaymentGateway` / Click / Payme.

**Risk:** Integrating gateways into the wrong stack, or writing lifecycle docs into live `payments`, will corrupt revenue.

### Wallet (score 6)

**Scaffold:** `WalletEngine`, `WalletBalance` buckets, history, commission/withdrawal helpers, `WalletEngineRepository`, `WalletCollections`.

**Unused by UI.** Low production blast radius today; choose **one** model before persistence (`LawyerWallet` preferred over `LawyerBalance`).

### Cloud Functions (score 3)

Node 20 + TypeScript scaffold: `SmsProvider`, OTP/RateLimiter/Audit stubs, Secret Manager `defineSecret` for Eskiz. **No exported callables.** Deploy surface empty. Correct pattern; not operational.

### Firestore (score 8)

Rules cover core collections but are over-permissive on `users`, `ai_messages`, `_counters`, `login_audits`. Planned money collections have **no rules** (default deny until wired — safe only if writes go through Admin SDK). Live `payments` rules insufficient for integrity.

### Overall architecture (score 6)

~19 feature modules, Riverpod, package imports. Clean architecture **partial**. Payment domain over-scaffolded relative to wiring. Shared “kernel” accidentally lives under `cabinet` (`LegalCase`).

---

## State transitions

| System | Status |
|--------|--------|
| Payment lifecycle enum | Defined + validated in `PaymentWorkflowService` — **not persisted / not used by UI** |
| Case ledger string statuses | **Live** — semantic mismatch with enum |
| Escrow entity + wallet hold/release | Models/engine only — **unwired** |
| Auth OTP | Firebase session state — live |

---

## Dependency / folder / imports

- **DI:** Riverpod only; no centralized graph; auth/lawyers often concrete.
- **Coupling:** cabinet↔case, lawyers↔legal_request, home composition root (acceptable).
- **Circular Dart imports:** no major package cycles found; **feature-level** bidirectional deps exist.
- **Functions:** star import graph — no cycles.

---

## Duplication inventory

| Duplicate | Recommendation |
|-----------|----------------|
| `PaymentStatus` string class vs enum | Rename enum → `PaymentLifecycleStatus` before shared use |
| `CasePayment` vs `Payment` | Keep case ledger; new collections for gateway lifecycle |
| `LawyerBalance` vs `LawyerWallet` | Persist only `LawyerWallet` |
| `Transaction` vs `WalletTransaction` vs `WalletHistory` | One ledger vocabulary |
| `PaymentProcessor` vs `PaymentGateway` | Keep `PaymentGateway`; quarantine processor |
| `PaymentCollections.wallets` vs `WalletCollections.wallets` | Single constants owner |
| Case chat vs AI `ChatRepository` | Rename AI port |

---

## Security risks (pre–Click/Payme/Eskiz)

1. Readable password hashes + open user reads  
2. Client-trusted payment settlement  
3. Unauthenticated audit creates  
4. No App Check on Auth / future callables  
5. AI message cross-tenant access  
6. Case counter tampering  

---

## Performance / memory risks

| Risk | Severity |
|------|----------|
| Full lawyer payment stream summed on client for monthly income | Medium |
| Large Firestore snapshots without pagination (cases/payments) | Medium |
| Nested ProviderScope / rebuild scope | Low–Medium |
| Wallet/payment scaffolds — no runtime cost until wired | Low |

---

## Recommended improvements (priority order)

1. **Tighten Firestore rules:** `users` field-level / owner reads; close `login_audits`; lock `_counters` and `ai_messages`; fix `payments` create; fix lawyer marketplace reads.  
2. **Add App Check** before SMS cost and payment callables.  
3. **Freeze live case ledger**; build gateway settlement in **Cloud Functions** + **new collection names**.  
4. **Rename lifecycle `PaymentStatus` enum**; never mix with case strings.  
5. **Collapse wallet** to `LawyerWallet` + `WalletEngine` only.  
6. **Implement Functions callables** for Eskiz OTP (optional path) and payment webhooks.  
7. **Introduce ports:** `SmsGateway`, wire `PaymentGateway` registry in Riverpod.  
8. **Centralize DI**; stop constructing Firebase repos in widgets.  
9. **Wire `firestore.indexes.json` in `firebase.json`**.  
10. Quarantine or delete dead stubs (`UnregisteredPhoneDialog`, unused processor provider) in a dedicated cleanup PR.

---

## Things that should NOT be changed

| Item | Why |
|------|-----|
| Guest Mode → Home (not Login); logout → guest Home | Product frozen rule |
| Client auto-registration on unknown phone | Frozen rule |
| Closed lawyer login (no auto-lawyer at login) | Frozen rule |
| Navigation architecture / root Back / PostAuth stack | Frozen rule |
| Live case payment UI + `CasePayment` ledger schema | Production revenue path |
| String case `PaymentStatus` on `LegalCase` until migration plan | Avoid breaking UI/income |
| Firebase Phone OTP as primary auth until Eskiz session design is explicit | Avoid dual-OTP chaos |
| Test OTP `111111` / special lawyer `+998996646300` console config | Frozen test policy |
| Investor release APK defaults | Build policy |

---

## Readiness

| Target | Ready? | Notes |
|--------|--------|-------|
| **Click integration** | **No** | Need server webhooks, new collections, rules, rename lifecycle types; do not overwrite `payments` ledger |
| **Payme integration** | **No** | Same as Click; `PaymeProvider` interface only |
| **Eskiz integration** | **No** | Functions stubs + secrets names only; Flutter still Firebase Phone Auth |
| **Production release** | **Conditional** | OK for **demo / OTP guest / case flows** with known security debt; **not OK** for real money or password as primary security |

### Production readiness verdict

- **Demo / investor APK (non-money):** Acceptable with documented risks.  
- **Production with real payments:** **Not ready**.  
- **Production auth hardening:** **Not ready** until rules + App Check + hash exposure fixed.

---

## Modules requiring attention (before integrations)

1. **Firestore rules** — Critical security & payment integrity  
2. **Payment architecture consolidation** — Choose live ledger vs lifecycle; avoid `payments` collision  
3. **Authentication security** — App Check, audits, user read scope, password model  
4. **Cloud Functions** — Real callables for SMS/webhooks  
5. **Wallet** — Single model before any persistence  
6. **DI / feature coupling** — Before large gateway PRs  

---

## Clean Architecture / SOLID / scalability (brief)

| Principle | Assessment |
|-----------|------------|
| Clean Architecture | Partial — best in legal_request/chat; weak in auth/lawyers |
| SOLID / DIP | Interfaces exist for payment/wallet/SMS stubs; UI often ignores them |
| Multi-provider payments | Contracts started; wiring + server settlement missing |
| SMS provider swap | Not supported in Flutter without new adapter + session design |
| Firestore scalability | Indexes partial; client aggregations won’t scale |

---

## Audit integrity

- Scope: read-only review of `lib/`, `functions/`, `firestore.rules`, `firebase.json`, collection constants.  
- **No business logic, UI, auth, payment, wallet, or Firestore rules were modified** for this audit.
