/**
 * SMS provider contract.
 * Implementations (e.g. EskizSmsProvider) will be added later.
 * Do NOT send SMS from this file.
 */

export interface SendSmsRequest {
  phone: string;
  message: string;
}

export interface SendSmsResult {
  success: boolean;
  providerMessageId?: string;
  error?: string;
}

/**
 * Abstraction over any SMS gateway (Eskiz, etc.).
 * Empty contract only — no provider implementation yet.
 */
export interface SmsProvider {
  sendSms(request: SendSmsRequest): Promise<SendSmsResult>;
}

/**
 * Stub provider — throws until Eskiz (or another provider) is connected.
 */
export class UnimplementedSmsProvider implements SmsProvider {
  async sendSms(_request: SendSmsRequest): Promise<SendSmsResult> {
    throw new Error(
      "SmsProvider not implemented. Connect Eskiz (or another provider) before sending SMS."
    );
  }
}
