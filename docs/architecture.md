# Architecture & Design Decisions

This document explains key design choices made while building the
Inventory and Order Management System, and the reasoning behind
each one — including cases where a real alternative existed and
was deliberately not chosen.

## Schema Overview

Five tables: `products`, `customers`, `orders`, `order_details`,
`inventory_logs`. See `docs/erd.pdf` for the visual diagram and
`sql/schema.sql` for the full DDL.

## Deliberate Design Decisions

### Surrogate keys throughout
Every table uses an auto-incrementing integer primary key
(`AUTO_INCREMENT`), rather than natural keys. Chosen for simplicity
and consistency; no distributed-system requirement exists here that
would justify UUIDs.

### `order_details.unit_price` duplicates `products.price`
Deliberate, not an oversight. `products.price` reflects the current
price; `order_details.unit_price` captures the price at the moment
an order was placed, so historical orders remain accurate even if a
product's price later changes.

### `orders.total_amount` is stored, not computed on read
Technically derivable by summing `order_details`. Stored anyway,
and kept in sync automatically via `trg_update_order_total_after_insert`
(see Phase 4), purely for reporting performance — so reports don't
need to recompute this sum every time.

### `customers.customer_tier` is stored, not computed on read
Same tradeoff as `total_amount`. The brief explicitly asks for
*automated* tier categorization (Phase 4), not just a reportable
calculation, so the tier is stored and kept in sync via
`trg_update_customer_tier_after_order_update`.

**Known limitation:** the Bronze/Silver/Gold thresholds (100/30)
are currently duplicated between this trigger and `reports.sql`'s
customer spending report. If thresholds ever change, both places
need updating together. Acceptable for this project's scope;
flagged as a candidate for future refactoring into a shared
lookup table or function.

### `change_type` (inventory_logs) and `customer_tier` use VARCHAR, not ENUM
Chosen for flexibility — new categories (e.g., `'CORRECTION'`,
`'TEST_ADJUSTMENT'`, both of which arose organically during
development) can be introduced without an `ALTER TABLE` schema
change. Tradeoff: the database itself doesn't restrict which
strings are valid; this is managed by convention rather than
a hard constraint.

### `order_details` uses a surrogate key, not a composite key of (order_id, product_id)
A composite key was a real, valid alternative (used elsewhere,
e.g., junction tables in course material). Surrogate key was
chosen to allow the same product to appear as more than one
line item within a single order, if the business ever needs that
flexibility.

## Verified Performance Finding: Automatic Foreign Key Indexing (MySQL)

Unlike SQL Server (where foreign key columns require manually
created indexes for good join performance), **MySQL's InnoDB engine
automatically creates a supporting index on every foreign key
column** the moment a `FOREIGN KEY` constraint is declared. This
was verified directly via `SHOW INDEX FROM <table>` on `orders`,
`order_details`, and `inventory_logs` — every foreign key column
already had its own index with no manual intervention.

Confirmed via `EXPLAIN` on real queries:
- `SELECT * FROM orders WHERE customer_id = 2;` → `type: ref`,
  `key: customer_id` (index used, not a full table scan)
- `SELECT * FROM order_details WHERE order_id = 3;` → `type: ref`,
  `key: order_id` (index used)

No manual index creation was necessary for this project's current
scale. As the system grows, `EXPLAIN` should be re-run periodically
against real production query patterns to confirm this remains true
— particularly for any new queries filtering on columns without an
existing index (e.g., `category` or `order_date`, which currently
have no dedicated index and would benefit from one if frequently
filtered on at larger scale).

## Real Mistakes Made During Development

See `docs/data_corrections_log.md` for a running log of real data
issues encountered (and corrected) during development, using the
system's own audit trail rather than silently editing history.


## Known Limitation: Overselling and Phantom Orders

Tested deliberately (Standing Desk, 12 units in stock, order attempted
for 20 units):

1. `INSERT INTO orders` succeeds, creating an order shell with
   `total_amount = 0`.
2. `INSERT INTO order_details` correctly fails, blocked by
   `trg_check_stock_before_order` (a BEFORE INSERT trigger) with a
   clear custom error: "Insufficient stock for requested quantity".
3. However, the order shell from step 1 remains uncommitted but
   real — if the calling code/session issues COMMIT instead of
   ROLLBACK after the error in step 2, a permanent "phantom" order
   with zero line items would be saved.

**Why no trigger can fully close this gap:** triggers react to
events on their own table; no trigger can force a ROLLBACK of an
earlier, already-succeeded statement in the same transaction just
because a later statement fails. That responsibility belongs to
whoever issues the SQL — in production, the application layer
calling the database — which must explicitly catch errors and issue
ROLLBACK rather than COMMIT when any statement in an order-placement
transaction fails.

**Current mitigation:** the BEFORE INSERT trigger at least ensures
the failure produces a clear, actionable error message rather than a
cryptic constraint violation, making it far less likely a human
operator would miss it and mistakenly COMMIT anyway. A future
Python-layer implementation (`src/pipelines/`) should wrap order
placement in a try/except block that explicitly issues ROLLBACK on
any exception.



## Known Limitation: No Access Control / User Permissions

This project was developed and tested entirely using a single
root-level MySQL account, which has unrestricted access to every
table, view, procedure, and trigger. This was acceptable for the
scope of this lab (schema design, automation, reporting), but is
not representative of how a production system should be secured.

A production deployment should create separate, limited-privilege
MySQL users for each distinct role — e.g., an application account
with only SELECT/INSERT/UPDATE on the specific tables it needs
(never DELETE or DROP), and a reporting/analyst account restricted
to SELECT on vw_order_summary and vw_low_stock_products only, with
no direct access to raw tables. This follows the principle of least
privilege, and is a natural next step beyond this lab's scope.


## Known Limitations Beyond This Lab's Scope

The following are real, recognized gaps deliberately not addressed
in this project, since they fall outside the brief's five phases.
Noted here for transparency, not as oversights.

**Backup and recovery:** no backup strategy (e.g., scheduled
`mysqldump`) is implemented or documented. A production system
would need regular automated backups and a tested restore procedure.

**PII handling and data retention:** `customers.email` and
`customers.phone` are stored as plain, unencrypted personal data,
with no stated retention or deletion policy. Since foreign keys
currently block deleting a customer with order history, a real
policy would likely need to define anonymization (rather than hard
deletion) for customers requesting data removal.

**Schema migrations:** schema changes so far (e.g., adding
`customer_tier` in Phase 4) were applied as direct edits to
`schema.sql`, tracked only via git commit history. A team
environment would typically use ordered, numbered migration files
(or a tool like Flyway/Liquibase) so every environment can be
brought to an identical, reproducible state.

**Environments and configuration:** all development and testing
occurred against a single local MySQL instance with no separation
between development, test, and production environments or
credentials — everything used a single root-level account (see
also "Known Limitation: No Access Control / User Permissions"
above).

**Monitoring:** no alerting exists if a trigger or procedure begins
failing silently in a way that isn't immediately visible (e.g., a
future schema change breaking a trigger's logic). Order placement
would currently fail loudly at the point of insert, but nothing
proactively monitors trigger/procedure health over time.

## Idempotent Scripts

All `CREATE TABLE`, `CREATE PROCEDURE`, and `CREATE TRIGGER`
statements in this project use `IF NOT EXISTS` (tables) or a
preceding `DROP ... IF EXISTS` (procedures, triggers), and views use
`CREATE OR REPLACE VIEW`. This means every script in `sql/` can be
safely re-run from scratch against a fresh or existing database
without manual cleanup or "already exists" errors.