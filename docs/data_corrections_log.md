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

**Date:** [fill in the date you ran this]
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

## Incident 2 — [next incident goes here when it happens]