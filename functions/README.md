# Firebase Cloud Functions — SMS / OTP infrastructure

Backend-only scaffold for a future **Eskiz SMS** integration.

This package does **not** send SMS, does **not** change Flutter, Firebase Auth OTP, or Firestore rules.

## Folder structure

```
functions/
├── package.json          # Node 20, TypeScript, firebase-functions / admin
├── tsconfig.json
├── .gitignore
├── README.md
└── src/
    ├── index.ts          # Entrypoint (stubs only; no Eskiz endpoints yet)
    ├── config/
    │   ├── secrets.ts    # Secret Manager bindings (ESKIZ_*)
    │   └── app_config.ts # Non-secret defaults
    ├── services/
    │   ├── rate_limiter.ts
    │   └── audit_logger.ts
    ├── sms/
    │   └── sms_provider.ts   # SmsProvider interface + unimplemented stub
    ├── otp/
    │   └── otp_service.ts    # OtpService stub
    └── utils/
        └── phone.ts
```

## How secrets will be stored

Credentials are **never** committed or hardcoded.

| Secret name       | Purpose                         | Storage                          |
|-------------------|---------------------------------|----------------------------------|
| `ESKIZ_EMAIL`     | Eskiz account email             | Google Cloud Secret Manager      |
| `ESKIZ_PASSWORD`  | Eskiz account password          | Google Cloud Secret Manager      |
| `ESKIZ_TOKEN`     | Optional cached bearer token    | Google Cloud Secret Manager      |

Declared in code via `firebase-functions/params` `defineSecret(...)` in `src/config/secrets.ts`.

### Create secrets (when ready to connect Eskiz)

```bash
# From project root — project: shaxsiy-advokat-v2
firebase functions:secrets:set ESKIZ_EMAIL
firebase functions:secrets:set ESKIZ_PASSWORD
# optional:
firebase functions:secrets:set ESKIZ_TOKEN
```

Or in Google Cloud Console → Secret Manager → Create secret.

Functions that need credentials must list them:

```ts
import { onCall } from "firebase-functions/v2/https";
import { eskizEmail, eskizPassword } from "./config/secrets";

export const requestOtp = onCall(
  { secrets: [eskizEmail, eskizPassword] },
  async (request) => {
    const email = eskizEmail.value();
    // ...
  }
);
```

## How deployment works

1. Install deps: `cd functions && npm install`
2. Build: `npm run build` (compiles `src/` → `lib/`)
3. Deploy: from repo root:

```bash
firebase deploy --only functions
```

`firebase.json` runs `npm run build` as a **predeploy** hook.

**Current status:** no callable/HTTPS OTP endpoints are exported yet. Deploying now mainly registers the codebase; real SMS endpoints will be added when Eskiz is connected.

## How OTP will work (planned)

Future flow (Cloud Functions–owned OTP, separate from today’s Firebase Auth Phone OTP):

1. Client calls callable `requestOtp` with phone (+ App Check later).
2. `RateLimiter` checks phone / IP quotas.
3. `OtpService` generates a short-lived code, stores a **hash** (not plaintext) in Firestore or Memorystore.
4. `SmsProvider` (Eskiz implementation) sends the message using Secret Manager credentials.
5. `AuditLogger` records request / send / failure events.
6. Client calls `verifyOtp` with code; `OtpService` verifies; audit logged.

Until that is implemented, Flutter continues to use **Firebase Authentication Phone OTP** unchanged.

## How Flutter will call Functions (planned)

After endpoints exist:

```dart
// Example only — NOT wired in the app yet.
final functions = FirebaseFunctions.instance;
final result = await functions.httpsCallable('requestOtp').call({
  'phone': normalizedPhone,
});
```

Requirements when wiring Flutter later:

- `cloud_functions` package
- Same Firebase project (`shaxsiy-advokat-v2`)
- Prefer Firebase App Check on callables
- Do not put Eskiz secrets in the Flutter app or `.env` for production SMS

## Local development

```bash
cd functions
npm install
npm run build
npm run serve   # emulators (when endpoints exist)
```

## Explicit non-goals (this scaffold)

- No Eskiz HTTP client
- No SMS sending
- No changes to Flutter / Auth / OTP UI / Firestore rules
