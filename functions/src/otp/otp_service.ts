/**
 * OTP service stub.
 * Generation, storage, and verification will be implemented later.
 * Does NOT send SMS and does NOT change Flutter/Firebase Auth OTP.
 */

export interface OtpGenerateRequest {
  phone: string;
  purpose?: string;
}

export interface OtpGenerateResult {
  /** Opaque reference for verify step (not the code itself). */
  otpId: string;
  expiresAt: Date;
}

export interface OtpVerifyRequest {
  phone: string;
  otpId: string;
  code: string;
}

export interface OtpVerifyResult {
  valid: boolean;
  reason?: string;
}

/**
 * Empty OTP orchestration service.
 * Future: generate code → store hash → call SmsProvider → verify.
 */
export class OtpService {
  async generate(_request: OtpGenerateRequest): Promise<OtpGenerateResult> {
    throw new Error("OtpService.generate not implemented yet.");
  }

  async verify(_request: OtpVerifyRequest): Promise<OtpVerifyResult> {
    throw new Error("OtpService.verify not implemented yet.");
  }
}
