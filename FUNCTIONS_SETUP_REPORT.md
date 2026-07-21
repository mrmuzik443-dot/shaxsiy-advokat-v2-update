# FUNCTIONS_SETUP_REPORT.md

**Date:** 2026-07-20  
**Project:** shaxsiy-advokat-v2  
**Scope:** Backend infrastructure only — future Eskiz SMS (not connected)

## Summary

Firebase Cloud Functions initialized under `functions/` with **Node.js 20** and **TypeScript**. Empty service stubs and Secret Manager bindings are in place. No SMS sending, no Flutter/auth/OTP/Firestore rules changes.

---

## Folder structure

```
functions/
├── .gitignore
├── package.json
├── README.md
├── tsconfig.json
└── src/
    ├── index.ts
    ├── config/
    │   ├── app_config.ts
    │   └── secrets.ts
    ├── otp/
    │   └── otp_service.ts
    ├── services/
    │   ├── audit_logger.ts
    │   └── rate_limiter.ts
    ├── sms/
    │   └── sms_provider.ts
    └── utils/
        └── phone.ts
```

Also updated (backend config only):

- `firebase.json` — added `functions` codebase + predeploy build

---

## Dependencies

| Package            | Role                                      |
|--------------------|-------------------------------------------|
| `firebase-functions` ^6.3.0 | Cloud Functions v2 runtime / params |
| `firebase-admin` ^12.7.0    | Admin SDK init                      |
| `typescript` ^5.7.3 (dev)   | Compile `src/` → `lib/`             |

**Engine:** `"node": "20"`

---

## Created stubs

| Component        | Path                              | Status                          |
|------------------|-----------------------------------|---------------------------------|
| `SmsProvider`    | `src/sms/sms_provider.ts`         | Interface + unimplemented stub  |
| `OtpService`     | `src/otp/otp_service.ts`          | Empty (throws)                  |
| `RateLimiter`    | `src/services/rate_limiter.ts`    | Empty (throws)                  |
| `AuditLogger`    | `src/services/audit_logger.ts`    | Empty (throws)                  |
| Secrets          | `src/config/secrets.ts`           | `defineSecret` for ESKIZ_*      |

---

## Future API endpoints

Not exported yet. Planned callables / HTTP:

| Endpoint       | Type     | Purpose                                      |
|----------------|----------|----------------------------------------------|
| `requestOtp`   | callable | Rate-limit → generate OTP → send via SMS     |
| `verifyOtp`    | callable | Verify code → audit                          |
| `healthCheck`  | HTTPS    | Ops / uptime ping                            |

Flutter will use `FirebaseFunctions.httpsCallable(...)` when these are added. Current app Auth Phone OTP remains unchanged.

---

## Security architecture

1. **Secrets:** `ESKIZ_EMAIL`, `ESKIZ_PASSWORD`, `ESKIZ_TOKEN` via Google Cloud Secret Manager + `defineSecret`. Never in source, Flutter, or committed `.env`.
2. **Least privilege:** Future functions attach only required secrets in `secrets: [...]`.
3. **OTP storage (planned):** store hashes + TTL, not plaintext codes in logs.
4. **Rate limiting (planned):** per-phone and per-IP before SMS send.
5. **Audit (planned):** structured events for request / send / verify / failures.
6. **Client (planned):** App Check on callables; no Eskiz credentials on device.
7. **Separation:** This OTP path (when built) is separate from Firebase Auth Phone OTP used by the Flutter app today.

---

## Deployment readiness

| Item                         | Status                                      |
|------------------------------|---------------------------------------------|
| `functions/` initialized     | Yes                                         |
| Node 20 + TypeScript         | Yes                                         |
| `firebase.json` functions    | Yes + predeploy `npm run build`             |
| Secret names declared        | Yes (values not set — by design)            |
| Eskiz connected              | No                                          |
| Callable OTP endpoints       | No (stubs only)                             |
| TypeScript build             | See build status below                      |
| Flutter / Auth / rules       | Unchanged                                   |

### Deploy when ready

```bash
cd functions && npm install && npm run build
firebase functions:secrets:set ESKIZ_EMAIL
firebase functions:secrets:set ESKIZ_PASSWORD
firebase deploy --only functions
```

---

## Build status

**SUCCESS** — `cd functions && npm install && npm run build` (`tsc`) exited `0`.

Note: Local machine Node is v24; package `engines.node` is **20** (Firebase runtime). `EBADENGINE` warning only; compile succeeded. Production uses Cloud Functions Node 20.

---

## Flutter unchanged

No files under `lib/`, `android/`, `ios/`, `pubspec.yaml`, or `firestore.rules` were modified for this task.

Changed / added for this task only:

- `functions/**` (new)
- `firebase.json` (functions block)
- `FUNCTIONS_SETUP_REPORT.md` (this file)
