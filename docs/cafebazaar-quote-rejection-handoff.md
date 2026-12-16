# Handoff: CafeBazaar quote reject — mobile integration

## What changed on the backend

New endpoint to **release held UserPoints immediately** when the user abandons a points-discounted CafeBazaar purchase. Previously, canceling the Bazaar purchase sheet left the points locked until the quote's TTL expired (**10 minutes** by default). No other endpoint changed — quote (`POST /api/v1/payments/cafebazaar/quote`) and purchase settlement (`POST /api/v1/payments/direct`) behave exactly as before.

## Endpoint contract

```
POST /api/v1/payments/cafebazaar/quote/reject
Authorization: Bearer <token> // same auth as all other endpoints
Content-Type: application/json

{ "nonce": "<nonce from the quote response>" }
```

Success (200) — same `{ ok, data }` envelope as every endpoint, unwrap with the existing client:

```json
{ "ok": true, "data": { "nonce": "…", "releasedPoints": 50, "remainingPoints": 7 } }
```

- `releasedPoints` — how many points this reject freed (0 if the quote was already inactive).
- `remainingPoints` — **reserved-aware balance, same field/meaning as the quote response's `remainingPoints`**. Use it to refresh the points UI immediately.

Status codes:

| Status | Meaning | Client action |
|---|---|---|
| 200 | Rejected, or idempotent no-op (already expired/rejected) | Update balance from `remainingPoints` |
| 400 | Validation (nonce missing / not a string) | Bug in client — fix the call |
| 401 | Auth expired | Standard refresh flow |
| 404 | Unknown or stale nonce | **Treat as terminal no-op** — nothing to release |
| 409 | Quote already settled a purchase | **Treat as no-op** — the purchase path already handled it; don't show an error |
| 5xx / network fail | — | Optional single retry, then drop (see below) |

Do **not** string-match error messages (they're localized, `fa` default); branch on status codes.

## When to call it

The reject belongs on the **cancel path of a quoted (non-free) purchase**:

1. User configures points → app calls quote → gets `{ isFree: false, nonce, token, expiresAt, pointsSpent, remainingPoints, … }`.
2. App hands `token` to Poolakey → Bazaar purchase sheet opens.
3. **User dismisses/cancels the sheet** (Poolakey's purchase-fail/cancel callback, or your own cancel affordance before launching) → call reject with that `nonce`.
4. Purchase succeeds instead → keep the existing `direct` settlement flow; **no reject call** (a racing/late reject harmlessly 409s).

## When NOT to call it

- `isFree: true` quotes — there is no `nonce`/`token`; the purchase and point deduction already completed server-side at quote time.
- After a successful purchase — the reservation was consumed by settlement.
- In a loop — one call, optionally one retry.

## Idempotency & failure policy (important)

Reject is **fully idempotent and best-effort**. If the call fails entirely (network, 5xx), nothing is broken: the hold **self-releases at the quote's `expiresAt`** (≤10 min, the `expiresAt` you already have from the quote response). So: retry once on transient failure, then drop silently — never block UI or surface a prominent error on reject failure.

## After a reject

- Discard the old `token`/`nonce` — the server now refuses any purchase settled against it (422 `cafebazaarDynamicPriceInvalid`). If the user changes their mind, request a **fresh quote** (new nonce).
- Refresh the points display from `remainingPoints` so the spent-points slider re-enables immediately instead of after the TTL.

## Acceptance checklist

- [ ] Cancel path on a points quote calls reject with the correct nonce; balance UI updates immediately from `remainingPoints`
- [ ] Double-tap / retry on cancel produces no error and no double-release
- [ ] 404 (stale nonce) and 409 (purchase completed concurrently) handled as silent no-ops
- [ ] No reject call for `isFree: true` quotes or after successful purchases
- [ ] No UI blocking or error toasts on reject failure (self-healing TTL)

Reference: the endpoint is fully documented in the API reference UI at `/scalar` on a deployment of the backend branch `fix/payment-quote-clamping` (pending merge — integrate against a dev deployment of that branch).

