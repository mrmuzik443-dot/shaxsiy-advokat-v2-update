/**
 * Runtime config constants (non-secret).
 * No credentials here.
 */

export const AppConfig = {
  /** Default Eskiz API base (public URL; not a secret). */
  eskizApiBaseUrl: "https://notify.eskiz.uz",

  /** Future OTP defaults (not enforced until OTP is implemented). */
  otp: {
    length: 6,
    ttlSeconds: 300,
    maxAttemptsPerCode: 5,
  },

  /** Future rate-limit defaults (not enforced until RateLimiter is wired). */
  rateLimit: {
    maxRequestsPerPhonePerHour: 5,
    maxRequestsPerIpPerHour: 20,
  },

  /** Non-secret payment gateway config (public base URLs only). */
  payment: {
    defaultCurrency: "UZS",
    click: {
      baseUrl: "https://api.click.uz/v2",
    },
    payme: {
      baseUrl: "https://checkout.paycom.uz",
    },
  },
} as const;
