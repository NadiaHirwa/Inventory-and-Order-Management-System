# ADR 0003 — Customer Tiers as a Lookup Table

- **Status:** Accepted
- **Date:** 2026-07-27
- **Decision owner:** Nadia Iradukunda Hirwa

## Context

Phase 3 of the brief requires categorizing customers into Bronze/Silver/Gold
tiers based on total spending. The original implementation hardcoded the
threshold values (100 for Gold, 30 for Silver) directly inside a CASE
expression, duplicated in two separate places: `trg_update_customer_tier_after_order_update`
(Phase 4's automation trigger) and `reports.sql`'s Report 3 (the spending
tier report). This duplication was flagged as a known limitation in
`architecture.md`: if thresholds ever changed, both locations would need
updating together, or the stored `customer_tier` column could silently
drift out of sync with what Report 3 displayed.

## Decision

Introduce a `customer_tiers` table storing `tier_name` (primary key) and
`min_spend`, seeded with the three current tiers. The trigger now looks
up the correct tier via a query against this table (`ORDER BY min_spend
DESC LIMIT 1`, selecting the highest tier the customer's spend qualifies
for) instead of a hardcoded CASE expression.

## Rationale

1. **Single source of truth.** Changing a threshold now means updating
   one row in one table, not coordinating an edit across a trigger and
   a report query.
2. **Business rules as data, not code.** Tier thresholds are a business
   decision that may change over time; representing them as queryable
   data (rather than baked into procedural logic) makes that change
   possible without a code/schema deployment.
3. **`INSERT IGNORE` for idempotent seeding.** Re-running the seed
   insert against a database that already has these three rows will
   not fail, since `tier_name` (the primary key) makes duplicates
   silently skipped rather than erroring.

## Consequences

- **Positive:** the known duplication limitation documented in
  `architecture.md` is now resolved; `reports.sql`'s Report 3 should
  be updated to also read from `customer_tiers` rather than its own
  hardcoded CASE, to fully realize this fix (tracked as a follow-up).
- **Negative:** one additional table and one additional JOIN/subquery
  in the trigger, for a genuinely small schema. Acceptable tradeoff
  given the correctness benefit.
- **Follow-up needed:** Report 3 in `reports.sql` still uses its
  original hardcoded CASE and has not yet been updated to match. This
  is a known, not-yet-closed gap as of this ADR's acceptance.

## Alternatives considered

- **Leave thresholds hardcoded in two places** (status quo): rejected,
  since this is the exact problem being solved.
- **ENUM type for tier_name**: rejected for the same reason ENUM was
  rejected for `change_type` elsewhere in this schema — a new tier
  would require a schema change (ALTER TABLE) rather than a data change
  (INSERT).