/**
 * ClickProvider — Click (Uzbekistan) gateway adapter.
 *
 * STATUS: NOT IMPLEMENTED. This is architecture only. Every method throws
 * `ProviderNotImplementedError` until the real Click API is inserted at the
 * TODO markers below. No API keys, no HTTP, no hardcoded secrets.
 *
 * Click uses a Merchant API (prepare/complete) + signed callbacks. Credentials
 * (service id, merchant id, secret key) MUST come from Secret Manager via the
 * injected `ClickConfigProvider` — never from source.
 */

import {
  PaymentRecord,
  ProviderCancelResult,
  ProviderCreateResult,
  ProviderVerifyResult,
  ProviderWebhookEvent,
  RawWebhook,
  SignaturePayload,
} from "./payment_models";
import { PaymentProviderId } from "./payment_status";
import { ProviderNotImplementedError } from "./payment_errors";
import { PaymentProvider } from "./payment_service";

/** Resolved Click credentials (values originate from Secret Manager). */
export interface ClickConfig {
  serviceId: string;
  merchantId: string;
  merchantUserId: string;
  secretKey: string;
  baseUrl: string;
}

/** Lazily resolves config so secret values are read only when needed. */
export type ClickConfigProvider = () => ClickConfig;

export class ClickProvider implements PaymentProvider {
  readonly id = PaymentProviderId.Click;

  private readonly config: ClickConfigProvider;

  constructor(config: ClickConfigProvider) {
    this.config = config;
  }

  async createPayment(_payment: PaymentRecord): Promise<ProviderCreateResult> {
    // TODO(click): call Click "prepare"/invoice API using this.config().
    //   const cfg = this.config();
    //   sign request with cfg.secretKey, POST to `${cfg.baseUrl}/...`.
    //   Return { externalId, redirectUrl } from the Click response.
    throw new ProviderNotImplementedError(this.id, "createPayment");
  }

  async verifyPayment(_externalId: string): Promise<ProviderVerifyResult> {
    // TODO(click): call Click status/check API and map Click state → PaymentStatus.
    throw new ProviderNotImplementedError(this.id, "verifyPayment");
  }

  async cancelPayment(
    _externalId: string,
    _reason?: string
  ): Promise<ProviderCancelResult> {
    // TODO(click): call Click cancel/reversal API.
    throw new ProviderNotImplementedError(this.id, "cancelPayment");
  }

  validateSignature(_payload: SignaturePayload): boolean {
    // TODO(click): verify Click callback signature:
    //   md5(click_trans_id + service_id + SECRET_KEY + merchant_trans_id + ...)
    //   Compare in constant time against the `sign_string` header/field.
    // Fail closed until implemented.
    return false;
  }

  async parseWebhook(_webhook: RawWebhook): Promise<ProviderWebhookEvent> {
    // TODO(click): parse Prepare/Complete callback → normalized event.
    throw new ProviderNotImplementedError(this.id, "parseWebhook");
  }

  /** Reserved: real methods will call this to read Secret Manager config. */
  protected loadConfig(): ClickConfig {
    return this.config();
  }
}
