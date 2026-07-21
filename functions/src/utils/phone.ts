/**
 * Shared utilities (empty stubs / helpers for future OTP & SMS work).
 */

/** Normalize Uzbek phone to digits-only form (placeholder). */
export function normalizePhone(phone: string): string {
  return phone.replace(/\D/g, "");
}

/** Mask phone for logs (show last 4 digits only). */
export function maskPhone(phone: string): string {
  const digits = normalizePhone(phone);
  if (digits.length < 4) return "****";
  return `***${digits.slice(-4)}`;
}
