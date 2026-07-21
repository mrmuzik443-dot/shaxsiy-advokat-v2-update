/**
 * Payment webhook (HTTP) endpoint for provider callbacks (Click / Payme).
 *
 * Flow: resolve provider → validate signature (fail-closed) → parse event →
 * advance payment via PaymentService. All writes go through Cloud Functions.
 *
 * STATUS: providers are not implemented, so signature validation returns false
 * (rejects) and parsing throws. This is a safe default until the real gateway
 * callbacks are wired.
 */

import { onRequest } from "firebase-functions/v2/https";

import { PAYMENT_SECRETS } from "../config/secrets";
import { buildPaymentService } from "./payment_controller";
import { RawWebhook } from "./payment_models";
import { PaymentProviderId } from "./payment_status";
import {
  InvalidSignatureError,
  PaymentError,
  ProviderNotFoundError,
} from "./payment_errors";

/** Maps a route/query hint to a known provider id. */
function resolveProvider(value: string | undefined): PaymentProviderId {
  if (value === PaymentProviderId.Click) return PaymentProviderId.Click;
  if (value === PaymentProviderId.Payme) return PaymentProviderId.Payme;
  throw new ProviderNotFoundError(String(value));
}

/**
 * Single webhook entrypoint. Provider is taken from `?provider=click|payme`
 * or the last path segment (e.g. `/paymentWebhook/click`).
 */
export const paymentWebhook = onRequest(
  { secrets: PAYMENT_SECRETS },
  async (req, res) => {
    if (req.method !== "POST") {
      res.status(405).json({ error: "Method not allowed" });
      return;
    }

    let providerId: PaymentProviderId;
    try {
      const hint =
        (req.query.provider as string | undefined) ??
        req.path.split("/").filter(Boolean).pop();
      providerId = resolveProvider(hint);
    } catch {
      res.status(404).json({ error: "Unknown payment provider" });
      return;
    }

    const webhook: RawWebhook = {
      provider: providerId,
      headers: req.headers,
      // `rawBody` is provided by the Functions runtime and required for
      // signature validation. Fall back to a serialized body defensively.
      rawBody: req.rawBody ?? Buffer.from(JSON.stringify(req.body ?? {})),
      body: req.body,
    };

    try {
      const result = await buildPaymentService().receiveWebhook(webhook);
      res.status(200).json(result);
    } catch (error) {
      if (error instanceof InvalidSignatureError) {
        res.status(401).json({ error: error.code });
        return;
      }
      if (error instanceof PaymentError) {
        // TODO(payments): providers may require a provider-specific error body
        // (Click/Payme expect their own JSON-RPC / field formats).
        res.status(400).json({ error: error.code });
        return;
      }
      res.status(500).json({ error: "internal" });
    }
  }
);
