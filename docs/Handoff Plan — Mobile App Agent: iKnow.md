# Handoff Plan — Mobile App Agent: iKnow Entitlement Migration

## TL;DR

The backend changed **how iKnow purchase access is stored and resolved** — from per-file grants to per-entity "entitlements." **No API route, parameter, response shape, or status code changed.** The app requires zero code changes and no forced release. What the app gets is fixed behavior: purchases can no longer be silently lost, and package buyers automatically receive future content. This handoff is for awareness and QA — not for implementation.

---

## 1. What changed on the backend

**Before:** buying a course/book/package wrote rows keyed to *file ids* (`FileAccess { userId, fileId }`) against the file the content pointed to at purchase time. If an admin later replaced a video/PDF, the pointer moved and the user's grant was orphaned → access silently lost.

**After:** purchases write `UserIKnowEntitlement { userId, type: IKnowCourse | IKnowBook | IKnow, itemId }` keyed to the **entity**. Access checks resolve the current file through the entity at request time. File replacement by an admin no longer touches anyone's access.

Also on the backend (not app-facing, for completeness): a one-time backfill reconstructs every past purchase from the `Payment` records and runs as a deploy gate — it aborts boot if it would *remove* anyone's access; the admin panel now manages access through new grant/revoke endpoints keyed to courses/books/package.

## 2. What did NOT change (the contract guarantee)

| Area | Status |
|---|---|
| All iKnow routes: `courses`, `books`, `summary`, `access`, `download`, vocabulary/conversation/quiz/progress | identical paths, params, response shapes |
| `GET /api/v1/iknow/access` → `{ courses: [...], books: [...] }` | same shape — only the internal resolution changed |
| Response envelope `{ ok, meta, data }`, auth (JWT header/cookie), versioning | unchanged |
| Purchase/checkout flow, cart, gateway callbacks, **CafeBazaar in-app purchases** | unchanged — fulfillment writes entitlements at the same moment it used to write file grants |
| Streaming path: course/book detail → `video`/`file` file id → `GET /storage/key/:fileId` | unchanged route; the guard behind it now also resolves entitlements |
| Demo/anonymous behavior, 403 semantics on paid content | unchanged |
| Non-iKnow modules (video-course, regular books) | untouched — still file-based |

## 3. Behavioral changes the app WILL notice

1. **File swaps no longer revoke access.** The headline fix. A purchased user keeps working content even after admins replace the underlying file.
2. **Previously-broken users get healed.** Anyone who lost access to a past file swap regains it once the backend deploys (backfill reconstructs from payments). Expect a positive "my old purchase came back" wave right after deploy.
3. **Package buyers gain future content.** Buying the whole iKnow package now means *all published courses/books, including ones published later*. Previously it was a one-time snapshot. Their `GET /iknow/access` list can **grow over time without any new purchase** — the app must not assume "access only changes right after buying."
4. **Pricing deduction is more accurate.** The package price's "already-owned" deduction now correctly detects items the user owns even if their files were swapped historically.

## 4. What to consider from the app side

**Must do: nothing.** **Recommended:**

- **Treat `GET /iknow/access` as the single source of truth** for purchased state. If the app ever derived "purchased" any other way (e.g., persisted flags, heuristics, matching file ids), move to this endpoint.
- **Re-fetch purchase state rather than caching it long-term** — especially on app start and after any backend deploy. The list can grow (package buyers) or heal (backfill).
- **Remove any workarounds built for the lost-access bug** — re-purchase prompts, "contact support" flows, retry hacks around 403s on purchased content. They're obsolete.
- **403 handling:** on a just-purchased item, a single stale 403 should trigger an access-state refresh before showing an error. There is a seconds-long edge during backend deploys (rolling window) where a brand-new purchase may briefly fail an old replica — a refresh/retry resolves it.
- No changes needed to file-id-based streaming: pass the `video`/`file` id from course/book detail to `/storage/key/:fileId` exactly as today — it now resolves through entitlements, including for freshly-swapped files.

## 5. QA test matrix (run after the backend deploys to staging)

| # | Scenario | Expected |
|---|---|---|
| 1 | Fresh purchase: single course | item appears in `/iknow/access`; detail + video streaming (decrypt key) works |
| 2 | Fresh purchase: single book | access + file download works |
| 3 | Fresh purchase: whole package | all *currently published* items in access list |
| 4 | Package buyer, **new course published afterward** | appears in their access list with no purchase |
| 5 | Admin replaces a course's video (ask backend side) | purchaser keeps access; streaming serves the new file |
| 6 | User who lost access to a pre-migration file swap | access restored after deploy |
| 7 | Anonymous user on paid content | 403 as before; demo items play as before |
| 8 | Quiz / vocabulary / conversation inside a purchased course | all guarded routes behave as before |
| 9 | CafeBazaar purchase of a course/book/package | entitlement granted, identical UX |

## 6. Gotchas & escalation

- **Backend deploy order matters (backend-side, not app-side):** the backfill runs at boot before the new checks go live. If the app tests against a staging backend *before* it deploys this change, everything still works (old logic) — there is no app↔backend rollout coupling. But scenarios 4-6 only pass **after** the backend deploy.
- **If something fails, check in this order:** ① `/iknow/access` content (resolution source) → ② `storage/key/:fileId` (streaming guard) → ③ backend seeder logs at deploy (`iKnow entitlement backfill: gained=N, lost=0` — `lost` must always be 0; `gained > 0` is expected and not a regression) → ④ entitlement table for the affected user via admin panel (Users page → iKnow access card).
- **Pre-existing, unchanged issues (don't attribute them to this migration):** paid `video`/`file` ids are still exposed in course/book *detail* responses to anonymous callers, and download links are unsigned URLs — both are separate, documented findings (`backend/iknow-audit-findings.md`), untouched by this work.
- **Refunds:** nothing in the codebase sets `Refunded` today; when a refund flow is ever built, revoking the entitlement is the backend's job — the app should just re-fetch access state afterward.

## 7. Release checklist for the app team

- [ ] No code changes required — confirm and sign off on contract preservation
- [ ] Remove any lost-access workarounds (if present)
- [ ] Run the QA matrix against staging (post-backend-deploy)
- [ ] Coordinate a support note for the post-deploy "access restored" wave among package buyers and swap victims
- [ ] Optionally: add a pull-to-refresh / on-start refetch of `/iknow/access` if not already present

That's the full handoff. The one-line version for their standup: *"Backend now stores purchases as entitlements; nothing changed for the API, everything got more reliable — just re-verify purchases, streaming, and package behavior, and stop caching purchase state aggressively."*