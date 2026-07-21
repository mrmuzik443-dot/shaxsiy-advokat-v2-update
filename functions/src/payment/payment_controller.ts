/**
 * Payment controller — composition root + callable endpoints.
 *
 * This is where dependency injection is wired: it constructs the Firestore
 * repository, the provider registry (Click + Payme), and the PaymentService,
 * then exposes thin callable handlers. Business logic lives in PaymentService.
 *
 * NOTE: Providers are stubs (throw ProviderNotImplementedError), so these
 * endpoints are deployable and type-safe but cannot move real money yet.
 * No secrets are read at module load — only inside handlers via `.value()`.
 */

import { CallableRequest, HttpsError, onCall } from "firebase-functions/v2/https";

import { AppConfig } from "../config/app_config";
import {
  PAYMENT_SECRETS,
  clickMerchantId,
  clickMerchantUserId,
  clickSecretKey,
  clickServiceId,
  paymeKey,
  paymeMerchantId,
} from "../config/secrets";
import { ClickProvider } from "./click_provider";
import { PaymeProvider } from "./payme_provider";
import {
  PaymentProviderRegistry,
  PaymentService,
} from "./payment_service";
import { FirestorePaymentRepository } from "./payment_repository";
import { PaymentError, PaymentPermissionError } from "./payment_errors";
import { CreatePaymentInput } from "./payment_models";
import { PaymentProviderId } from "./payment_status";

/**
 * Builds a fully-wired PaymentService. Called inside each handler so secret
 * `.value()` reads happen at request time (never at deploy/module load).
 */
export function buildPaymentService(): PaymentService {
  const repository = new FirestorePaymentRepository();

  const providers = new PaymentProviderRegistry()
    .register(
      new ClickProvider(() => ({
        serviceId: clickServiceId.value(),
        merchantId: clickMerchantId.value(),
        merchantUserId: clickMerchantUserId.value(),
        secretKey: clickSecretKey.value(),
        baseUrl: AppConfig.payment.click.baseUrl,
      }))
    )
    .register(
      new PaymeProvider(() => ({
        merchantId: paymeMerchantId.value(),
        key: paymeKey.value(),
        baseUrl: AppConfig.payment.payme.baseUrl,
      }))
    );

  return new PaymentService({ repository, providers });
}

/** Maps domain errors to HttpsError; hides internals from clients. */
function toHttpsError(error: unknown): HttpsError {
  if (error instanceof HttpsError) return error;
  if (error instanceof PaymentPermissionError) {
    return new HttpsError("permission-denied", error.message, {
      code: error.code,
    });
  }
  if (error instanceof PaymentError) {
    return new HttpsError("failed-precondition", error.message, {
      code: error.code,
    });
  }
  return new HttpsError("internal", "Payment operation failed.");
}

/** Requires an authenticated caller and returns their uid. */
function requireUid(request: CallableRequest): string {
  const uid = request.auth?.uid;
  if (!uid) {
    throw new HttpsError("unauthenticated", "Authentication required.");
  }
  return uid;
}

function asString(value: unknown, field: string): string {
  if (typeof value !== "string" || value.length === 0) {
    throw new HttpsError("invalid-argument", `Missing field: ${field}`);
  }
  return value;
}

function parseProvider(value: unknown): PaymentProviderId {
  if (value === PaymentProviderId.Click) return PaymentProviderId.Click;
  if (value === PaymentProviderId.Payme) return PaymentProviderId.Payme;
  throw new HttpsError("invalid-argument", "Unsupported payment provider.");
}

/**
 * createPayment (callable): initiates a payment for the authenticated payer.
 * The client NEVER writes payment docs — this function does, via the service.
 */
export const createPayment = onCall(
  { secrets: PAYMENT_SECRETS },
  async (request: CallableRequest) => {
    const uid = requireUid(request);
    const data = (request.data ?? {}) as Record<string, unknown>;

    const input: CreatePaymentInput = {
      provider: parseProvider(data.provider),
      amount: Number(data.amount),
      currency: asString(
        data.currency ?? AppConfig.payment.defaultCurrency,
        "currency"
      ),
      payerId: uid,
      payeeId: asString(data.payeeId, "payeeId"),
      caseId: typeof data.caseId === "string" ? data.caseId : "",
      invoiceId: typeof data.invoiceId === "string" ? data.invoiceId : "",
    };

    try {
      const result = await buildPaymentService().createPayment(input);
      return {
        paymentId: result.payment.id,
        status: result.payment.status,
        redirectUrl: result.redirectUrl ?? null,
      };
    } catch (error) {
      throw toHttpsError(error);
    }
  }
);

/** verifyPayment (callable): re-checks gateway status for a payment. */
export const verifyPayment = onCall(
  { secrets: PAYMENT_SECRETS },
  async (request: CallableRequest) => {
    requireUid(request);
    const paymentId = asString(
      (request.data as Record<string, unknown>)?.paymentId,
      "paymentId"
    );
    try {
      return await buildPaymentService().verifyPayment(paymentId);
    } catch (error) {
      throw toHttpsError(error);
    }
  }
);

/** cancelPayment (callable). */
export const cancelPayment = onCall(
  { secrets: PAYMENT_SECRETS },
  async (request: CallableRequest) => {
    requireUid(request);
    const data = (request.data ?? {}) as Record<string, unknown>;
    const paymentId = asString(data.paymentId, "paymentId");
    const reason = typeof data.reason === "string" ? data.reason : "";
    try {
      const payment = await buildPaymentService().cancelPayment(
        paymentId,
        reason
      );
      return { paymentId: payment.id, status: payment.status };
    } catch (error) {
      throw toHttpsError(error);
    }
  }
);

/**
 * completePayment (callable): settles escrow → completed.
 * TODO(payments): restrict to admin/lawyer or case-completion trigger; today
 * it only requires authentication.
 */
export const completePayment = onCall(
  { secrets: PAYMENT_SECRETS },
  async (request: CallableRequest) => {
    requireUid(request);
    const paymentId = asString(
      (request.data as Record<string, unknown>)?.paymentId,
      "paymentId"
    );
    try {
      const payment = await buildPaymentService().completePayment(paymentId);
      return { paymentId: payment.id, status: payment.status };
    } catch (error) {
      throw toHttpsError(error);
    }
  }
);
