/**
 * Firebase Cloud Functions entrypoint.
 *
 * Infrastructure only — no callable/HTTP endpoints wired for Eskiz yet.
 * Flutter app, Firebase Auth OTP, and Firestore rules are unchanged.
 *
 * Future endpoints (planned, not exported yet):
 *   - requestOtp   (callable) — rate-limit → generate OTP → SmsProvider
 *   - verifyOtp    (callable) — verify code → audit
 *   - healthCheck  (HTTPS)    — ops ping
 */

import * as admin from "firebase-admin";

admin.initializeApp();

// Re-export stubs for discoverability / future wiring.
export { SecretsConfig } from "./config/secrets";
export { AppConfig } from "./config/app_config";
export type { SmsProvider } from "./sms/sms_provider";
export { UnimplementedSmsProvider } from "./sms/sms_provider";
export { OtpService } from "./otp/otp_service";
export { RateLimiter } from "./services/rate_limiter";
export { AuditLogger } from "./services/audit_logger";

/*
 * Payment core (Cloud Functions only). Click/Payme are NOT integrated yet —
 * providers throw until the real APIs are inserted. Endpoints are deployable
 * and type-safe. Firestore rules must keep `payments`, `wallets`, `escrow`,
 * and `transactions` writable ONLY from these functions.
 */
export {
  createPayment,
  verifyPayment,
  cancelPayment,
  completePayment,
} from "./payment/payment_controller";
export { paymentWebhook } from "./payment/payment_webhook";

/**
 * Placeholder no-op export so the Functions package has a valid deployable
 * surface while SMS/OTP endpoints are not yet implemented.
 * Remove or replace when real callables are added.
 */
export const functionsReady = true;
