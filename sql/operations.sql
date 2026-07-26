-- ============================================================
-- Order placement transaction (Phase 2)
-- Customer 2 (Kwame Mensah) orders:
--   - 3x USB-C Cable 2m (product_id 3)
--   - 1x Notebook A5     (product_id 6)
-- Wrapped in a transaction so the order, its line items, the
-- stock deduction, and the audit log all succeed together —
-- or none of them are saved at all.
-- ============================================================

-- Step 1: begin the all-or-nothing block
START TRANSACTION;

-- Step 2: create the order shell first; total_amount is a
-- placeholder (0) until we know the real line items below
INSERT INTO orders (customer_id, total_amount)
VALUES (2, 0);

-- Step 3: capture the auto-generated order_id we just created,
-- so every following statement can reference this exact order
SET @new_order_id = LAST_INSERT_ID();

-- Step 4: record what was actually ordered (one row per product)
INSERT INTO order_details (order_id, product_id, quantity, unit_price)
VALUES
    (@new_order_id, 3, 3, 9.99),
    (@new_order_id, 6, 1, 4.50);

-- Step 5: deduct the ordered quantities from live stock
UPDATE products SET stock_quantity = stock_quantity - 3 WHERE product_id = 3;
UPDATE products SET stock_quantity = stock_quantity - 1 WHERE product_id = 6;

-- Step 6: log both stock changes as negative numbers (stock went DOWN)
-- change_type = 'ORDER' marks these as order-driven, not a manual fix
INSERT INTO inventory_logs (product_id, change_amount, change_type)
VALUES
    (3, -3, 'ORDER'),
    (6, -1, 'ORDER');

-- Step 7: now that order_details rows actually exist, compute the
-- real total from them instead of trusting hand-calculated math
UPDATE orders
SET total_amount = (
    SELECT SUM(quantity * unit_price)
    FROM order_details
    WHERE order_id = @new_order_id
)
WHERE order_id = @new_order_id;

-- Step 8: only now does everything above become permanent
COMMIT;





-- ============================================================
-- Order placement (Phase 4 test) — customer 4 (Femi Adeyemi)
-- orders 2x Office Chair. Placed after trg_deduct_stock_after_order_detail
-- was created — stock deduction and inventory log entry were
-- handled automatically by the trigger, not manually.
-- ============================================================

START TRANSACTION;

INSERT INTO orders (customer_id, total_amount)
VALUES (4, 0);

SET @new_order_id = LAST_INSERT_ID();

INSERT INTO order_details (order_id, product_id, quantity, unit_price)
VALUES (@new_order_id, 4, 2, 149.50);

UPDATE orders
SET total_amount = (
    SELECT SUM(quantity * unit_price)
    FROM order_details
    WHERE order_id = @new_order_id
)
WHERE order_id = @new_order_id;

COMMIT;



-- ============================================================
-- Order placement (Phase 4 test) — customer 2 (Kwame Mensah)
-- orders 5x USB-C Cable 2m. Placed after both stock-deduction
-- and total-calculation triggers existed — stock, log, and
-- total_amount were all handled automatically, not manually.
-- ============================================================

START TRANSACTION;

INSERT INTO orders (customer_id, total_amount)
VALUES (2, 0);

SET @new_order_id = LAST_INSERT_ID();

INSERT INTO order_details (order_id, product_id, quantity, unit_price)
VALUES (@new_order_id, 3, 5, 9.99);

COMMIT;


-- ============================================================
-- One-time backfill: force trg_update_customer_tier_after_order_update
-- to run for every order placed BEFORE the trigger existed,
-- so existing customers get correct tiers retroactively.
-- ============================================================
UPDATE orders SET total_amount = total_amount WHERE order_id > 0;