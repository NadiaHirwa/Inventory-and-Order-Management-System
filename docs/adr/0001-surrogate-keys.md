# ADR 0001 — Surrogate Keys Throughout

- **Status:** Accepted
- **Date:** 2026-07-22
- **Decision owner:** Nadia Iradukunda Hirwa

## Context

Every table in this schema needs a primary key. Two real alternatives
existed for each: a natural key (a real-world value that's already
unique, e.g., an email for customers) or a composite key (a
combination of foreign keys, e.g., `(order_id, product_id)` for
`order_details`), versus a surrogate key (an artificial,
auto-generated identifier with no business meaning).

## Decision

Every table uses a single-column, auto-incrementing surrogate key
(`AUTO_INCREMENT`) as its primary key — `product_id`, `customer_id`,
`order_id`, `order_detail_id`, `log_id` — rather than natural or
composite keys.

## Rationale

1. **Simplicity and consistency.** Every table follows the same
   pattern, making joins and foreign keys predictable and uniform
   across the schema.
2. **No distributed-system requirement.** Surrogate keys via
   `AUTO_INCREMENT` are sufficient here; UUIDs (which avoid collision
   risk across multiple independent servers generating IDs) would
   solve a problem this single-database system doesn't have.
3. **`order_details` specifically:** a composite key of
   `(order_id, product_id)` was a real, valid alternative — used for
   junction tables elsewhere (e.g., customer/subscription examples
   studied during this project's coursework). A composite key would
   also structurally prevent the same product from appearing twice in
   one order. The surrogate key was chosen instead specifically to
   *allow* that flexibility — e.g., a customer adding the same product
   in two separate line items — should the business ever need it. This
   was deliberately tested: see `docs/data_corrections_log.md` and the
   verification queries in `sql/tests.sql` proving two rows with the
   same `(order_id, product_id)` combination can coexist.

## Consequences

- **Positive:** consistent, predictable schema; flexibility for
  `order_details` to represent the same product as multiple distinct
  line items within one order.
- **Negative:** natural keys (like email) still need their own
  separate `UNIQUE` constraint if uniqueness matters for a business
  reason (e.g., `customers.email UNIQUE`) — the surrogate key alone
  doesn't enforce that; both mechanisms are used together where
  relevant.

## Alternatives considered

- **Natural keys** (e.g., email as `customers`' primary key): rejected
  — natural keys can occasionally need to change (a customer's email
  changes), which would then require updating every foreign key
  referencing it. Surrogate keys avoid this entirely.
- **Composite key for `order_details`**: rejected, per the rationale
  above — a reasonable alternative, but one that would foreclose a
  legitimate future business need.