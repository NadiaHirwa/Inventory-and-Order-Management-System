# ADR 0004 — Order Lifecycle and Cancellation

- **Status:** Accepted
- **Date:** 2026-07-27
- **Decision owner:** Nadia Iradukunda Hirwa

## Context

The original schema (Phase 1–5) had no concept of order status — every
order was implicitly "placed" forever, with no way to represent or
process a cancellation. This is a real gap: a cancelled order should
logically return stock to inventory and should not count toward a
customer's spending tier, but neither was possible without a status
field and dedicated logic.

## Decision

Added `orders.status` (`VARCHAR(20) NOT NULL DEFAULT 'PLACED'`) and a
`cancel_order(p_order_id)` stored procedure that: validates the order
exists and isn't already cancelled, restores stock for every line item
via a multi-row `UPDATE ... JOIN`, logs each restoration individually
with `change_type = 'CANCELLATION'`, and marks the order `'CANCELLED'`
— all wrapped in one transaction. The existing tier trigger
(`trg_update_customer_tier_after_order_update`) was updated to exclude
`CANCELLED` orders from a customer's total spend calculation.

## Rationale

1. **Procedure, not trigger.** Cancellation is a deliberate action
   a human or application decides to take — it is not a side effect
   of another table event, which is the dividing line this project
   has used throughout (Phase 4) to decide between a trigger and a
   procedure.
2. **Multi-row `UPDATE ... JOIN`** restores stock for every product in
   the order in one statement, rather than requiring a separate
   `UPDATE` per line item.
3. **`INSERT ... SELECT`** creates one honest log row per line item
   restored, reusing the flexible `VARCHAR` `change_type` design
   (ADR — see `architecture.md`, "change_type uses VARCHAR, not ENUM")
   which already proved able to absorb new categories
   (`CORRECTION`, `TEST_ADJUSTMENT`) without a schema change.
4. **Guard clauses (`IF`/`ELSEIF`) reject invalid calls clearly** —
   cancelling a non-existent order, or an already-cancelled one, both
   raise clear custom errors (`SIGNAL SQLSTATE '45000'`) rather than
   silently double-crediting stock or failing with a cryptic error.

## Consequences

- **Positive:** verified via direct testing — cancelling order 6
  correctly restored exactly 5 units of stock, correctly marked the
  order `CANCELLED`, correctly recalculated the customer's tier
  excluding that order, and correctly rejected a second cancellation
  attempt with a clear error message.
- **Negative / follow-up needed:** `reports.sql`'s existing reports
  (order summary, spending tiers) were written before `status` existed
  and do not yet explicitly filter or display cancelled orders — a
  cancelled order with `total_amount` still on the `orders` row could
  appear misleadingly in `vw_order_summary` unless that view is
  updated to account for status. Tracked as an open follow-up.

## Alternatives considered

- **Hard-delete a cancelled order** (remove its rows entirely):
  rejected — destroys the audit trail this whole project has been
  built around preserving (see `docs/data_corrections_log.md`); a
  cancellation is a real business event that should remain visible in
  history, not erased.
- **A trigger firing on `orders.status` changing to `CANCELLED`**,
  rather than a procedure doing everything: considered, but rejected —
  it would split "decide to cancel" and "what happens when cancelled"
  across two different mechanisms for no real benefit, and the
  procedure approach keeps the entire cancellation flow readable in
  one place.