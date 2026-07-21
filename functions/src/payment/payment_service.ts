/**
 * PaymentService — orchestrates the payment lifecycle.
 *
 * Clean architecture: depends on ABSTRACTIONS only (`PaymentRepository`,
 * `PaymentProvider`), injected via the constructor. It performs NO gateway
 * HTTP and reads NO secrets — providers own that.
 *
 * Consistency: every state change is applied through
 * `repository.runAtomicUpdate`, which is atomic (payments + payment_history +
 * escrow + transactions + wallets), idempotent (provider transaction id
 * processed once), and concurrency-checked (transition validated against the
 * status read inside the transaction).
 *
 * Operations: createPayment · verifyPayment · cancelPayment · completePayment
 *             receiveWebhook · validateSignature
 */

import { randomUUID } from "crypto";
import * as logger from "firebase-functions/logger";

import {
  CreatePaymentInput,
  CreatePaymentResult,
  EscrowRecord,
  PaymentHistoryEntry,
  PaymentRecord,
  ProviderCancelResult,
  ProviderCreateResult,
  ProviderVerifyResult,
  ProviderWebhookEvent,
  RawWebhook,
  SignaturePayload,
  TransactionRecord,
  VerifyPaymentResult,
  WalletMutation,
  WebhookResult,
} from "./payment_models";
import {
  EscrowStatus,
  PaymentProviderId,
  PaymentStatus,
  TransactionType,
  canTransition,
} from "./payment_status";
import {
  InvalidSignatureError,
  PaymentValidationError,
  ProviderNotFoundError,
} from "./payment_errors";
import { PaymentRepository } from "./payment_repository";

/**
 * Gateway abstraction. `ClickProvider` and `PaymeProvider` implement this.
 * Implementations throw `ProviderNotImplementedError` until wired.
 */
export interface PaymentProvider {
  readonly id: PaymentProviderId;

  createPayment(payment: PaymentRecord): Promise<ProviderCreateResult>;
  verifyPayment(externalId: string): Promise<ProviderVerifyResult>;
  cancelPayment(
    externalId: string,
    reason?: string
  ): Promise<ProviderCancelResult>;

  /** True if the webhook signature is authentic. Never throws on bad sig. */
  validateSignature(payload: SignaturePayload): boolean;

  /** Parses a raw webhook into a normalized event. */
  parseWebhook(webhook: RawWebhook): Promise<ProviderWebhookEvent>;
}

/** Simple DI registry so providers can be resolved by id and swapped/faked. */
export class PaymentProviderRegistry {
  private readonly providers = new Map<PaymentProviderId, PaymentProvider>();

  register(provider: PaymentProvider): this {
    this.providers.set(provider.id, provider);
    return this;
  }

  resolve(id: PaymentProviderId): PaymentProvider {
    const provider = this.providers.get(id);
    if (!provider) {
      throw new ProviderNotFoundError(id);
    }
    return provider;
  }
}

/** Injected dependencies for {@link PaymentService}. */
export interface PaymentServiceDeps {
  repository: PaymentRepository;
  providers: PaymentProviderRegistry;
  idFactory?: () => string;
  now?: () => number;
}

export class PaymentService {
  private readonly repository: PaymentRepository;
  private readonly providers: PaymentProviderRegistry;
  private readonly newId: () => string;
  private readonly now: () => number;

  constructor(deps: PaymentServiceDeps) {
    this.repository = deps.repository;
    this.providers = deps.providers;
    this.newId = deps.idFactory ?? (() => randomUUID());
    this.now = deps.now ?? (() => Date.now());
  }

  /** Creates a payment (created → pending) and opens a gateway transaction. */
  async createPayment(
    input: CreatePaymentInput
  ): Promise<CreatePaymentResult> {
    this.assertPositiveAmount(input.amount);
    if (input.provider === PaymentProviderId.None) {
      throw new PaymentValidationError("A payment provider is required.");
    }
    const provider = this.providers.resolve(input.provider);

    const ts = this.now();
    const record: PaymentRecord = {
      id: this.newId(),
      status: PaymentStatus.Created,
      provider: input.provider,
      amount: input.amount,
      currency: input.currency,
      payerId: input.payerId,
      payeeId: input.payeeId,
      caseId: input.caseId ?? "",
      invoiceId: input.invoiceId ?? "",
      externalId: "",
      escrowId: "",
      createdAt: ts,
      updatedAt: ts,
      metadata: input.metadata ?? {},
    };

    await this.repository.createPayment(
      record,
      this.history(record.id, null, PaymentStatus.Created, record.payerId)
    );
    logger.info("payment.create.requested", {
      paymentId: record.id,
      provider: record.provider,
      amount: record.amount,
      currency: record.currency,
    });

    // TODO(payments): when Click/Payme are live, a failure here should move
    // the payment to `failed` and surface a user-safe error.
    const created: ProviderCreateResult = await provider.createPayment(record);

    const { payment } = await this.repository.runAtomicUpdate({
      paymentId: record.id,
      toStatus: PaymentStatus.Pending,
      actorId: record.payerId,
      expectedFromStatus: PaymentStatus.Created,
      history: this.history(
        record.id,
        PaymentStatus.Created,
        PaymentStatus.Pending,
        record.payerId
      ),
      paymentPatch: { externalId: created.externalId },
    });

    return { payment, redirectUrl: created.redirectUrl };
  }

  /** Re-checks gateway status and syncs the local record. */
  async verifyPayment(paymentId: string): Promise<VerifyPaymentResult> {
    const payment = await this.repository.requirePayment(paymentId);
    const provider = this.providers.resolve(payment.provider);

    const result: ProviderVerifyResult = await provider.verifyPayment(
      payment.externalId
    );

    if (
      result.status !== payment.status &&
      canTransition(payment.status, result.status)
    ) {
      await this.repository.runAtomicUpdate({
        paymentId: payment.id,
        toStatus: result.status,
        actorId: "system",
        history: this.history(
          payment.id,
          payment.status,
          result.status,
          "system"
        ),
      });
    }

    logger.info("payment.verify", {
      paymentId: payment.id,
      provider: payment.provider,
      status: result.status,
    });
    return {
      paymentId: payment.id,
      status: result.status,
      externalId: result.externalId,
    };
  }

  /** Cancels an in-flight payment at the gateway and locally. */
  async cancelPayment(paymentId: string, reason = ""): Promise<PaymentRecord> {
    const payment = await this.repository.requirePayment(paymentId);
    const provider = this.providers.resolve(payment.provider);

    const result: ProviderCancelResult = await provider.cancelPayment(
      payment.externalId,
      reason
    );
    void result; // provider outcome is advisory; local state machine is authoritative

    const { payment: cancelled } = await this.repository.runAtomicUpdate({
      paymentId: payment.id,
      toStatus: PaymentStatus.Cancelled,
      actorId: "system",
      history: this.history(
        payment.id,
        payment.status,
        PaymentStatus.Cancelled,
        "system",
        reason
      ),
      paymentPatch: { metadata: { ...payment.metadata, cancelReason: reason } },
    });

    logger.info("payment.cancel", { paymentId: payment.id, reason });
    return cancelled;
  }

  /**
   * Settles a paid payment: paid → escrow → completed, moving escrow funds to
   * the payee wallet. Each step is its own atomic transaction.
   */
  async completePayment(paymentId: string): Promise<PaymentRecord> {
    let payment = await this.repository.requirePayment(paymentId);

    // Step 1: paid → escrow (hold funds).
    if (payment.status === PaymentStatus.Paid) {
      const escrow = this.buildEscrow(payment);
      const holdTx = this.buildTransaction(
        payment,
        TransactionType.EscrowHold,
        payment.amount,
        "Escrow hold"
      );
      const holdWallet: WalletMutation = {
        walletId: payment.payeeId,
        ownerId: payment.payeeId,
        ownerType: "lawyer",
        currency: payment.currency,
        escrowDelta: payment.amount,
      };

      const res = await this.repository.runAtomicUpdate({
        paymentId: payment.id,
        toStatus: PaymentStatus.Escrow,
        actorId: "system",
        expectedFromStatus: PaymentStatus.Paid,
        history: this.history(
          payment.id,
          PaymentStatus.Paid,
          PaymentStatus.Escrow,
          "system"
        ),
        paymentPatch: { escrowId: escrow.id },
        escrowCreate: escrow,
        transactions: [holdTx],
        wallets: [holdWallet],
      });
      payment = res.payment;
    }

    // Step 2: escrow → completed (release funds to payee).
    if (payment.status === PaymentStatus.Escrow) {
      // TODO(payments): split platform commission before crediting the lawyer.
      const releaseTx = this.buildTransaction(
        payment,
        TransactionType.EscrowRelease,
        payment.amount,
        "Escrow release to payee"
      );
      const releaseWallet: WalletMutation = {
        walletId: payment.payeeId,
        ownerId: payment.payeeId,
        ownerType: "lawyer",
        currency: payment.currency,
        escrowDelta: -payment.amount,
        availableDelta: payment.amount,
      };

      const res = await this.repository.runAtomicUpdate({
        paymentId: payment.id,
        toStatus: PaymentStatus.Completed,
        actorId: "system",
        expectedFromStatus: PaymentStatus.Escrow,
        history: this.history(
          payment.id,
          PaymentStatus.Escrow,
          PaymentStatus.Completed,
          "system"
        ),
        escrowRelease: payment.escrowId
          ? { escrowId: payment.escrowId, status: EscrowStatus.Released }
          : undefined,
        transactions: [releaseTx],
        wallets: [releaseWallet],
      });
      payment = res.payment;
    }

    logger.info("payment.complete", {
      paymentId: payment.id,
      status: payment.status,
    });
    return payment;
  }

  /**
   * Provider webhook entry point. Validates signature (fail-closed), parses the
   * event, then applies it idempotently. A duplicate provider transaction id
   * returns success WITHOUT changing Firestore.
   */
  async receiveWebhook(webhook: RawWebhook): Promise<WebhookResult> {
    const provider = this.providers.resolve(webhook.provider);

    // Signature check BEFORE any state change.
    this.validateSignature(webhook.provider, {
      headers: webhook.headers,
      rawBody: webhook.rawBody,
      body: webhook.body,
    });

    const event = await provider.parseWebhook(webhook);
    const payment = await this.repository.findByExternalId(event.externalId);
    if (!payment) {
      logger.warn("payment.webhook.unmatched", {
        provider: webhook.provider,
        externalId: event.externalId,
        transactionId: event.transactionId,
      });
      return { handled: false };
    }

    const result = await this.repository.runAtomicUpdate({
      paymentId: payment.id,
      toStatus: event.status,
      actorId: "webhook",
      history: this.history(
        payment.id,
        payment.status,
        event.status,
        "webhook"
      ),
      idempotencyKey: event.transactionId,
    });

    logger.info("payment.webhook.handled", {
      provider: webhook.provider,
      paymentId: payment.id,
      transactionId: event.transactionId,
      status: result.payment.status,
      duplicate: result.alreadyProcessed,
    });

    return {
      handled: true,
      duplicate: result.alreadyProcessed,
      paymentId: payment.id,
      status: result.payment.status,
    };
  }

  /**
   * Validates a webhook signature for a provider.
   * Throws {@link InvalidSignatureError} on failure.
   */
  validateSignature(
    providerId: PaymentProviderId,
    payload: SignaturePayload
  ): boolean {
    const provider = this.providers.resolve(providerId);
    const ok = provider.validateSignature(payload);
    if (!ok) {
      logger.warn("payment.signature.invalid", { provider: providerId });
      throw new InvalidSignatureError(providerId);
    }
    return true;
  }

  // ---- internals -----------------------------------------------------------

  private buildEscrow(payment: PaymentRecord): EscrowRecord {
    const ts = this.now();
    return {
      id: this.newId(),
      paymentId: payment.id,
      status: EscrowStatus.Held,
      amount: payment.amount,
      currency: payment.currency,
      payerId: payment.payerId,
      payeeId: payment.payeeId,
      createdAt: ts,
      updatedAt: ts,
    };
  }

  private buildTransaction(
    payment: PaymentRecord,
    type: TransactionType,
    amount: number,
    description: string
  ): TransactionRecord {
    return {
      id: this.newId(),
      walletId: payment.payeeId,
      paymentId: payment.id,
      type,
      amount,
      currency: payment.currency,
      description,
      createdAt: this.now(),
    };
  }

  private history(
    paymentId: string,
    from: PaymentStatus | null,
    to: PaymentStatus,
    actorId: string,
    note = ""
  ): PaymentHistoryEntry {
    return {
      id: this.newId(),
      paymentId,
      fromStatus: from,
      toStatus: to,
      actorId,
      note,
      createdAt: this.now(),
    };
  }

  private assertPositiveAmount(amount: number): void {
    if (!Number.isFinite(amount) || amount <= 0) {
      throw new PaymentValidationError("Amount must be a positive number.");
    }
  }
}
