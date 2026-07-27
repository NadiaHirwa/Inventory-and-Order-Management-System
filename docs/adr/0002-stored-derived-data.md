# ADR 0002 — Storing Derived Data Instead of Computing on Read

- **Status:** Accepted
- **Date:** 2026-07-23
- **Decision owner:** Nadia Iradukunda Hirwa

## Context

Two values in this schema are technically derivable from other tables
rather than needing their own storage: `orders.total_amount` (derivable
by summing `order_details.quantity * unit_price` for that order) and
`customers.customer_tier` (derivable from `SUM(orders.total_amount)`
compared against tier thresholds). Standard normalization principles
(Section 1 of this project's coursework) generally discourage storing
derivable data, since it can drift out of sync with its source.

## Decision

Both values are stored as real columns (`orders.total_amount`,
`customers.customer_tier`), kept automatically in sync via triggers
(`trg_update_order_total_after_insert`,
`trg_update_customer_tier_after_order_update`) rather than recomputed
on every read.

## Rationale

1. **Reporting performance.** Reports (`sql/reports.sql`,
   `sql/views.sql`) can read these values directly without
   recomputing a SUM/JOIN every time they're queried.
2. **Phase 4 explicitly requires automation**, not just a reportable
   calculation — "automate total amount calculation," "automate
   customer tier categorization" are stated requirements, which
   implies a value that's actively maintained, not just computed
   ad hoc in a report query.
3. **Triggers close the drift risk**, provided they are the *only*
   path that ever writes to these columns. No other statement in this
   project directly sets `total_amount` or `customer_tier` outside of
   the triggers responsible for them.

## Consequences

- **Positive:** fast reads, automation requirement satisfied,
  verified via self-checking test queries (`sql/tests.sql`, Tests 5
  and 6) that compare the stored value against an independently
  recalculated one.
- **Negative — real, tested risk:** if any statement bypasses the
  triggers (e.g., a direct manual `UPDATE customers SET
  customer_tier = ...`), the stored value would silently drift from
  reality with nothing to catch it automatically. This exact category
  of risk was tested for `orders.total_amount` in Incident 1
  (`docs/data_corrections_log.md`) via a different kind of drift
  (an inventory miscount, not a total miscalculation), and the
  general pattern (verify stored vs. recalculated values periodically)
  is the mitigation, not a structural guarantee.

## Alternatives considered

- **Compute both values live in every report/view** (no stored
  columns): rejected — conflicts directly with Phase 4's explicit
  automation requirement, and would be slower at scale (recomputing
  aggregates on every read rather than once, at write time).