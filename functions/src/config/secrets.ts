/**
 * Environment / Secret Manager configuration.
 *
 * Secrets are NEVER hardcoded. They are loaded at runtime from
 * Google Cloud Secret Manager via firebase-functions params / defineSecret.
 *
 * Planned secret names (create in GCP / Firebase before Eskiz wiring):
 *   - ESKIZ_EMAIL
 *   - ESKIZ_PASSWORD
 *   - ESKIZ_TOKEN          (optional cached token; prefer refresh flow)
 *   - ESKIZ_API_BASE_URL   (optional; default https://notify.eskiz.uz)
 *
 * Usage (future):
 *   import { eskizEmail, eskizPassword } from "./secrets";
 *   export const sendOtp = onCall({ secrets: [eskizEmail, eskizPassword] }, ...);
 */

import { defineSecret } from "firebase-functions/params";

/** Eskiz account email — Secret Manager: ESKIZ_EMAIL */
export const eskizEmail = defineSecret("ESKIZ_EMAIL");

/** Eskiz account password — Secret Manager: ESKIZ_PASSWORD */
export const eskizPassword = defineSecret("ESKIZ_PASSWORD");

/** Optional Eskiz bearer token cache — Secret Manager: ESKIZ_TOKEN */
export const eskizToken = defineSecret("ESKIZ_TOKEN");

/*
 * Payment gateway secrets (Click / Payme).
 *
 * NOT set yet. Create before wiring the real gateways:
 *   firebase functions:secrets:set CLICK_SERVICE_ID
 *   firebase functions:secrets:set CLICK_MERCHANT_ID
 *   firebase functions:secrets:set CLICK_MERCHANT_USER_ID
 *   firebase functions:secrets:set CLICK_SECRET_KEY
 *   firebase functions:secrets:set PAYME_MERCHANT_ID
 *   firebase functions:secrets:set PAYME_KEY
 *
 * Attach to functions via `onCall/onRequest({ secrets: [...] })` and read with
 * `.value()` ONLY inside the handler — never at module load.
 */

/** Click service id — Secret Manager: CLICK_SERVICE_ID */
export const clickServiceId = defineSecret("CLICK_SERVICE_ID");
/** Click merchant id — Secret Manager: CLICK_MERCHANT_ID */
export const clickMerchantId = defineSecret("CLICK_MERCHANT_ID");
/** Click merchant user id — Secret Manager: CLICK_MERCHANT_USER_ID */
export const clickMerchantUserId = defineSecret("CLICK_MERCHANT_USER_ID");
/** Click secret key (signature) — Secret Manager: CLICK_SECRET_KEY */
export const clickSecretKey = defineSecret("CLICK_SECRET_KEY");

/** Payme merchant/cashbox id — Secret Manager: PAYME_MERCHANT_ID */
export const paymeMerchantId = defineSecret("PAYME_MERCHANT_ID");
/** Payme cashbox key (Basic auth) — Secret Manager: PAYME_KEY */
export const paymeKey = defineSecret("PAYME_KEY");

/** All payment secrets, for `secrets: [...PAYMENT_SECRETS]` on functions. */
export const PAYMENT_SECRETS = [
  clickServiceId,
  clickMerchantId,
  clickMerchantUserId,
  clickSecretKey,
  paymeMerchantId,
  paymeKey,
];

/**
 * Placeholder: secrets are declared but not read until Eskiz is connected.
 * Call `.value()` only inside a function that lists the secret in `secrets: [...]`.
 */
export const SecretsConfig = {
  names: {
    email: "ESKIZ_EMAIL",
    password: "ESKIZ_PASSWORD",
    token: "ESKIZ_TOKEN",
  },
  /** Bound SecretParam refs for use in `onCall({ secrets: [...] })`. */
  params: {
    email: eskizEmail,
    password: eskizPassword,
    token: eskizToken,
  },
} as const;
