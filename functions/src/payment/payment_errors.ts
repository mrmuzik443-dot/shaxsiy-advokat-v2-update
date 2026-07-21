/**
 * Typed payment errors.
 *
 * Controllers map these to `HttpsError` / HTTP status codes; nothing here
 * leaks secrets or provider internals to the client.
 */

import { PaymentStatus, PaymentProviderId } from "./payment_status";

/** Base class for all payment-domain errors. */
export class PaymentError extends Error {
  /** Stable machine-readable code for logging / client mapping. */
  readonly code: string;

  constructor(code: string, message: string) {
    super(message);
    this.name = new.target.name;
    this.code = code;
    // Preserve prototype chain when targeting ES5-ish runtimes.
    Object.setPrototypeOf(this, new.target.prototype);
  }
}

/** Payment document not found in Firestore. */
export class PaymentNotFoundError extends PaymentError {
  constructor(paymentId: string) {
    super("payment/not-found", `Payment not found: ${paymentId}`);
  }
}

/** Attempted an illegal status transition. */
export class InvalidPaymentStateError extends PaymentError {
  constructor(from: PaymentStatus, to: PaymentStatus) {
    super(
      "payment/invalid-transition",
      `Invalid payment transition: ${from} -> ${to}`
    );
  }
}

/** Webhook / callback signature failed validation. */
export class InvalidSignatureError extends PaymentError {
  constructor(provider: PaymentProviderId) {
    super(
      "payment/invalid-signature",
      `Invalid ${provider} webhook signature.`
    );
  }
}

/** No provider registered for the requested id. */
export class ProviderNotFoundError extends PaymentError {
  constructor(provider: string) {
    super("payment/provider-not-found", `No payment provider: ${provider}`);
  }
}

/**
 * Provider is wired but the real gateway integration is not implemented yet.
 * Thrown by ClickProvider / PaymeProvider stubs until the API is inserted.
 */
export class ProviderNotImplementedError extends PaymentError {
  constructor(provider: PaymentProviderId, operation: string) {
    super(
      "payment/provider-not-implemented",
      `${provider} ${operation} is not implemented yet.`
    );
  }
}

/** Caller lacks permission (e.g. not the paying client / not authenticated). */
export class PaymentPermissionError extends PaymentError {
  constructor(message = "Not authorized for this payment.") {
    super("payment/permission-denied", message);
  }
}

/** Bad / missing input on a payment request. */
export class PaymentValidationError extends PaymentError {
  constructor(message: string) {
    super("payment/invalid-argument", message);
  }
}
