# WALLET_ENGINE_REPORT.md

**Date:** 2026-07-21  
**Project:** Shaxsiy Advokat V2  
**Scope:** Wallet Engine architecture only — no gateway, UI, or payment-workflow changes

## Summary

Added a standalone wallet domain under `lib/features/payment/domain/wallet/` with balance models, immutable history, in-memory `WalletEngine`, calculators, withdrawal validation, and repository interfaces. Existing payment workflow and UI were not modified.

---

## Created files

```
lib/features/payment/domain/wallet/models/wallet_balance.dart
lib/features/payment/domain/wallet/models/platform_wallet.dart
lib/features/payment/domain/wallet/models/lawyer_wallet.dart
lib/features/payment/domain/wallet/models/wallet_history.dart
lib/features/payment/domain/wallet/models/wallet_summary.dart
lib/features/payment/domain/wallet/models/commission_breakdown.dart
lib/features/payment/domain/wallet/services/balance_calculator.dart
lib/features/payment/domain/wallet/services/commission_calculator.dart
lib/features/payment/domain/wallet/services/withdrawal_validator.dart
lib/features/payment/domain/wallet/services/wallet_engine.dart
lib/features/payment/domain/wallet/repositories/wallet_engine_repository.dart
lib/features/payment/data/constants/wallet_collections.dart
WALLET_ENGINE_REPORT.md
```

---

## Wallet architecture

```
PlatformWallet ──► WalletBalance
LawyerWallet   ──► WalletBalance
                         │
                         ▼
              BalanceCalculator (total / withdrawable)
                         │
                         ▼
                   WalletEngine ──► WalletHistory (immutable)
                         │
                         ▼
            WalletEngineRepository (interfaces only)
                         │
                         ▼
              WalletSummary (aggregate view)

CommissionCalculator  → platform / lawyer / tax / refund shapes
WithdrawalValidator   → withdrawable checks (no payout API)
```

### Balance buckets (`WalletBalance`)

| Field | Role |
|-------|------|
| `availableBalance` | Spendable / earning settled |
| `pendingBalance` | In flight, not cleared |
| `escrowBalance` | Held until case completion |
| `frozenBalance` | Locked (dispute / compliance) |
| `withdrawableBalance` | `available − frozen` (derived) |
| `totalBalance` | Sum of all buckets (derived) |

---

## Balance flow

1. Incoming payment (future wiring) → `creditPending`
2. Cleared / paid → move pending → escrow via `holdEscrow`
3. Case complete → `releaseEscrowToAvailable`
4. Optional freeze → `freeze`
5. Every mutation → immutable `WalletHistory` with before/after snapshots

---

## Commission flow

`CommissionCalculator.calculate(CommissionInput)` returns `CommissionBreakdown`:

- `platformCommission` → future `creditPlatformCommission` on `PlatformWallet`
- `lawyerEarnings` → future `creditLawyerEarnings` on `LawyerWallet`
- `taxReserve` → prepared (`taxReserve` / `WalletHistoryType.taxReserve`)
- `refundAdjustment` → `refundAdjustment(...)` helper

Rates default to `0` (no-op split) until product policy is configured. No gateway calls.

---

## Escrow release flow

```
pending ──holdEscrow──► escrow ──releaseEscrowToAvailable──► available
```

History types: `holdEscrow`, `releaseEscrow`.  
Does not call `PaymentWorkflowService` (payment workflow untouched).

---

## Future withdrawal flow

1. `WithdrawalValidator.validate` against `withdrawableBalance`
2. `WalletEngine.debitAvailable` + history `withdrawalRequest` / `withdrawalPaid`
3. Persist via `WalletEngineRepository` + existing withdrawal models later
4. Payout provider (Click/Payme/bank) — **not implemented**

---

## Firestore collections

| Constant | Collection |
|----------|------------|
| `WalletCollections.wallets` | `wallets` |
| `WalletCollections.walletHistory` | `wallet_history` |
| `WalletCollections.walletSummary` | `wallet_summary` |
| `WalletCollections.platformWallet` | `platform_wallet` |

---

## Explicit non-goals

- No Click / Payme
- No UI
- No changes to `PaymentWorkflowService` / lifecycle repository
- No Firestore implementations

---

## Analyze status

**SUCCESS** — `flutter analyze` on wallet engine → `No issues found!`

## Existing app

Payment workflow, payment UI, and gateways were not modified.
