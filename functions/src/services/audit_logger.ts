/**
 * Audit logger stub.
 * Will write security-relevant events (OTP send/verify, rate-limit hits) later.
 */

export type AuditEventType =
  | "otp_requested"
  | "otp_sent"
  | "otp_verified"
  | "otp_failed"
  | "rate_limited"
  | "sms_provider_error";

export interface AuditLogEntry {
  type: AuditEventType;
  phone?: string;
  metadata?: Record<string, unknown>;
  timestamp?: Date;
}

/**
 * Empty audit logger — no Firestore / Cloud Logging writes yet.
 */
export class AuditLogger {
  async log(_entry: AuditLogEntry): Promise<void> {
    throw new Error("AuditLogger.log not implemented yet.");
  }
}
