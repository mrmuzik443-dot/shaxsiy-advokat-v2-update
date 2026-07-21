/**
 * PaymeProvider — Payme (Uzbekistan) gateway adapter.
 *
 * STATUS: NOT IMPLEMENTED. Architecture only. Every method throws
 * `ProviderNotImplementedError` until the real Payme Merchant API is inserted
 * at the TODO markers. No API keys, no HTTP, no hardcoded secrets.
 *
 * Payme uses a JSON-RPC Merchant API (CheckPerformTransaction,
 * CreateTransaction, PerformTransaction, CancelTransaction) with Basic auth
 * (`Paycom:<KEY>`). The key MUST come from Secret Manager via the injected
 * `PaymeConfigProvider`.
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

/** Resolved Payme credentials (values originate from Secret Manager). */
export interface PaymeConfig {
  merchantId: string;
  /** Payme cashbox key used for Basic auth on the Merchant API. */
  key: string;
  baseUrl: string;
}

/** Lazily resolves config so secret values are read only when needed. */
export type PaymeConfigProvider = () => PaymeConfig;

export class PaymeProvider implements PaymentProvider {
  readonly id = PaymentProviderId.Payme;

  private readonly config: PaymeConfigProvider;

  constructor(config: PaymeConfigProvider) {
    this.config = config;
  }

  async createPayment(_payment: PaymentRecord): Promise<ProviderCreateResult> {
    // TODO(payme): build a Payme checkout URL / initialize a JSON-RPC
    //   transaction using this.config(). Return { externalId, redirectUrl }.
    throw new ProviderNotImplementedError(this.id, "createPayment");
  }

  async verifyPayment(_externalId: string): Promise<ProviderVerifyResult> {
    // TODO(payme): CheckTransaction RPC → map Payme state → PaymentStatus.
    throw new ProviderNotImplementedError(this.id, "verifyPayment");
  }

  async cancelPayment(
    _externalId: string,
    _reason?: string
  ): Promise<ProviderCancelResult> {
    // TODO(payme): CancelTransaction RPC.
    throw new ProviderNotImplementedError(this.id, "cancelPayment");
  }

  validateSignature(_payload: SignaturePayload): boolean {
    // TODO(payme): verify the `Authorization: Basic` header equals
    //   base64("Paycom:" + cfg.key), compared in constant time.
    // Fail closed until implemented.
    return false;
  }

  async parseWebhook(_webhook: RawWebhook): Promise<ProviderWebhookEvent> {
    // TODO(payme): parse JSON-RPC method (CreateTransaction / PerformTransaction
    //   / CancelTransaction) → normalized event.
    throw new ProviderNotImplementedError(this.id, "parseWebhook");
  }

  /** Reserved: real methods will call this to read Secret Manager config. */
  protected loadConfig(): PaymeConfig {
    return this.config();
  }
}
