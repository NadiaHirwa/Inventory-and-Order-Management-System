# Edge Cases and Validation

This document consolidates every edge case deliberately tested
against this system, what's enforced, and where the enforcement
lives. Queries for each are in `sql/tests.sql`; narrative detail on
issues found during testing is in `docs/data_corrections_log.md`.

| Edge case | Enforced by | Result when tested |
|---|---|---|
| Negative or zero price | `CHECK (price >= 0)` on `products` | Rejected |
| Negative stock quantity | `CHECK (stock_quantity >= 0)` on `products` | Rejected |
| Zero or negative order quantity | `CHECK (quantity > 0)` on `order_details` | Rejected, confirmed via test insert |
| Order referencing a non-existent customer | `FOREIGN KEY` on `orders.customer_id` | Rejected, Error 1452 |
| Order detail referencing a non-existent order or product | `FOREIGN KEY` on `order_details` | Rejected, Error 1452 |
| Deleting a product with order/log history | `FOREIGN KEY` (default RESTRICT) | Rejected, Error 1451 |
| Deleting a customer with order history | `FOREIGN KEY` (default RESTRICT) | Rejected, Error 1451 |
| Ordering more than available stock | `trg_check_stock_before_order` (BEFORE INSERT) | Rejected with custom message; see known limitation on phantom order shells below |
| Replenishing a non-existent product | Foreign key on `inventory_logs.product_id` | Rejected, Error 1452; exposed a transaction-safety gap, since fixed (Incident 3) |
| Cancelling a non-existent order | `cancel_order` procedure guard clause | Rejected with custom message |
| Cancelling an already-cancelled order | `cancel_order` procedure guard clause | Rejected with custom message |
| Same product ordered twice in one order | Surrogate key design on `order_details` | Allowed by design (ADR-0001) |
| Malformed email address | `CHECK` constraint (LIKE pattern) on `customers.email` | Rejected |
| Duplicate replenishment calls | N/A — not an error | Confirmed as correct, expected behavior (Incident 2) |

## Known, documented limitation

Overselling prevention blocks the bad line item, but the earlier
`orders` shell row from the same transaction can remain uncommitted
if the caller issues `COMMIT` instead of `ROLLBACK`. See
`docs/architecture.md`, "Known Limitation: Overselling and Phantom
Orders," for full detail — this is a documented, understood gap, not
an oversight.