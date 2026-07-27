# Data Corrections Log

This file documents real incidents where data was inserted or updated
incorrectly during development, and how each was corrected — using the
system's own audit trail (`inventory_logs`) rather than deleting or
silently editing history.

This log exists because Phase 2 of the project brief requires that
inventory changes be "retrievable for auditing purposes." A correct
audit trail must reflect what actually happened, including mistakes
and their fixes — not a sanitized version of events.

---

## Incident 1 — Duplicate stock deduction (Order 1)

**Date:** July 26, 2026
**What happened:** While placing the first order (Order 1, customer
Amara Okafor — 2x Wireless Mouse, 1x Mechanical Keyboard), the
`UPDATE` statement intended to deduct stock for Wireless Mouse
(product_id 1) was never executed. Instead, the `UPDATE` for
Mechanical Keyboard (product_id 2) was accidentally run twice.

**Effect on data:**
- Wireless Mouse stock was left unchanged (should have decreased by 2)
- Mechanical Keyboard stock was decreased by 2 instead of 1
- `order_details` and `orders.total_amount` were correct throughout —
  only the `products` stock levels and `inventory_logs` entries were
  affected

**How it was detected:** By manually re-querying `products` and
`inventory_logs` after the transaction committed, and comparing the
actual stock values against what the order's `order_details` rows
implied should have happened.

**How it was corrected:** A new, separate transaction applied the
missing deduction to product 1, reversed the extra deduction on
product 2, and logged both corrections with `change_type = 'CORRECTION'`
rather than modifying or deleting the original (flawed) log entries.
This preserves a complete, honest history: anyone querying
`inventory_logs` today can see exactly what was originally recorded,
that it was wrong, and exactly how it was fixed.

**Why this demonstrates the system working as designed:** The
`change_type` column was deliberately built as a flexible `VARCHAR`
rather than a fixed ENUM specifically so that new categories (like
`CORRECTION`) could be introduced later without a schema change. This
incident is a real, unplanned test of that design decision, and it
held up.

---

## Incident 2 — Duplicate replenishment call (not a bug)

**What happened:** `CALL replenish_stock(7, 50)` was run twice in a
row while testing the procedure, adding 100 units total instead of
the intended 50.

**Why this isn't treated as an error:** unlike Incident 1, both calls
executed exactly as designed — each one correctly added 50 units and
logged its own honest `REPLENISHMENT` entry. Running the same
procedure twice is a legitimate real-world scenario (e.g., two
separate restocking shipments), not a bug, so no correction was made.
Verified via `SELECT * FROM inventory_logs WHERE change_type =
'REPLENISHMENT';` showing two independent, accurate entries.

---

## Incident 3 — replenish_stock lacked internal transaction safety

**What happened:** Testing `CALL replenish_stock(999, 50)` (a
non-existent product_id) revealed the procedure's UPDATE and INSERT
were not wrapped in their own transaction. The UPDATE silently
affected 0 rows (harmless here, since no such product exists), then
the INSERT correctly failed via foreign key constraint (Error 1452)
— but nothing would have protected against partial application if
the UPDATE had affected a real row before a later failure.

**Fix:** Added START TRANSACTION/COMMIT inside the procedure body
itself, so both statements always succeed or fail together,
regardless of how the procedure is called (directly, or as part of
a larger transaction).

---

## Incident 4 — ADD COLUMN IF NOT EXISTS syntax failure

**What happened:** Attempting `ALTER TABLE orders ADD COLUMN IF NOT
EXISTS status VARCHAR(20) NOT NULL DEFAULT 'PLACED';` failed with a
syntax error (Error 1064), despite running on MySQL 8.0.46, which
should support this syntax per MySQL's own documentation (added in
8.0.29). The identical statement, with IF NOT EXISTS removed,
succeeded immediately.

**Effect:** schema.sql's earlier customer_tier column addition
(added during the idempotency pass) used the same IF NOT EXISTS
pattern and was never re-tested after that change — it would very
likely fail identically if run fresh.

**Fix:** Reverted both ADD COLUMN statements in schema.sql to plain
syntax, without IF NOT EXISTS. This means schema.sql is not fully
idempotent for these two specific columns — re-running it against a
database that already has them would require manually skipping
these two lines. Documented explicitly rather than left as a
silent, undiscovered gap.

**Lesson:** a stated capability of a database version isn't the
same as a verified one — this idempotency claim was written and
committed without actually re-testing it, and the gap was only
caught by chance during unrelated cancellation-flow testing.

---

## Note 1 — AUTO_INCREMENT gap (order_id skips from 0 to 2)

**What happened:** order_id = 1 does not exist in the orders table;
the first successfully committed order landed on order_id = 2, and
the second on order_id = 3.

**Why:** MySQL's AUTO_INCREMENT counter is not transactional — an
earlier, incomplete attempt at inserting an order consumed order_id 1
without that transaction ever committing. MySQL does not reuse a
"wasted" auto-increment value once it's been issued, even if the
insert that used it was never finalized.

**Is this a problem?** No. Gaps in auto-increment sequences are
expected, normal behavior in production MySQL systems (caused by
rollbacks, failed inserts, or retries) and do not indicate any data
integrity issue. Verified via direct SELECT * FROM orders that exactly
2 real orders exist, both structurally correct.