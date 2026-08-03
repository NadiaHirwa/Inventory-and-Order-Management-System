USE inventory_order_system;

-- ============================================================
-- Verification / Test Queries
-- Consolidates the checks used throughout development to prove
-- constraints, triggers, and views actually work as designed —
-- not just that the SQL runs without error.
-- ============================================================

-- ------------------------------------------------------------
-- Test 1: Foreign key enforcement (orders -> customers)
-- Expected: FAILS with Error 1452 (customer_id 999 doesn't exist)
-- ------------------------------------------------------------
-- INSERT INTO orders (customer_id, total_amount) VALUES (999, 50.00);

-- ------------------------------------------------------------
-- Test 2: Foreign key enforcement (order_details -> orders)
-- Expected: FAILS with Error 1452 (order_id 999 doesn't exist)
-- ------------------------------------------------------------
-- INSERT INTO order_details (order_id, product_id, quantity, unit_price)
-- VALUES (999, 1, 5, 19.99);

-- ------------------------------------------------------------
-- Test 3: CHECK constraint enforcement (negative price)
-- Expected: FAILS due to CHECK (price >= 0)
-- ------------------------------------------------------------
-- INSERT INTO products (product_name, category, price, stock_quantity, reorder_level)
-- VALUES ('Broken Test Item', 'Test', -5.00, 10, 5);

-- ------------------------------------------------------------
-- Test 4: Trigger — automatic stock deduction
-- Expected: stock_quantity decreases by exactly the ordered
-- quantity, with NO manual UPDATE statement run
-- ------------------------------------------------------------
SELECT product_id, product_name, stock_quantity FROM products;

-- ------------------------------------------------------------
-- Test 5: Trigger — automatic total_amount calculation
-- Expected: total_amount always equals SUM(quantity * unit_price)
-- for that order's line items — verify no drift exists
-- ------------------------------------------------------------
SELECT
    o.order_id,
    o.total_amount AS stored_total,
    SUM(od.quantity * od.unit_price) AS recalculated_total,
    (o.total_amount = SUM(od.quantity * od.unit_price)) AS totals_match
FROM orders o
JOIN order_details od ON o.order_id = od.order_id
GROUP BY o.order_id, o.total_amount;

-- ------------------------------------------------------------
-- Test 6: Trigger — customer tier reflects real spending
-- Expected: totals_match_tier = 1 for every customer
-- ------------------------------------------------------------
SELECT
    c.customer_id,
    c.customer_name,
    c.customer_tier AS stored_tier,
    COALESCE(SUM(o.total_amount), 0) AS actual_total_spent,
    CASE
        WHEN COALESCE(SUM(o.total_amount), 0) >= 100 THEN 'Gold'
        WHEN COALESCE(SUM(o.total_amount), 0) >= 30  THEN 'Silver'
        ELSE 'Bronze'
    END AS expected_tier,
    (c.customer_tier = CASE
        WHEN COALESCE(SUM(o.total_amount), 0) >= 100 THEN 'Gold'
        WHEN COALESCE(SUM(o.total_amount), 0) >= 30  THEN 'Silver'
        ELSE 'Bronze'
    END) AS tier_matches_expected
FROM customers c
LEFT JOIN orders o ON c.customer_id = o.customer_id
GROUP BY c.customer_id, c.customer_name, c.customer_tier;

-- ------------------------------------------------------------
-- Test 7: View reflects live data (not stale/cached)
-- Expected: row count changes correctly as stock crosses the
-- reorder_level threshold
-- ------------------------------------------------------------
SELECT * FROM vw_low_stock_products;

-- ------------------------------------------------------------
-- Test 8: Audit trail completeness — every stock change is logged
-- Expected: SUM of all inventory_logs.change_amount per product,
-- when added to that product's ORIGINAL seeded stock, equals its
-- CURRENT stock_quantity
-- ------------------------------------------------------------
SELECT
    p.product_id,
    p.product_name,
    p.stock_quantity AS current_stock,
    COALESCE(SUM(il.change_amount), 0) AS total_logged_change
FROM products p
LEFT JOIN inventory_logs il ON p.product_id = il.product_id
GROUP BY p.product_id, p.product_name, p.stock_quantity;



-- ------------------------------------------------------------
-- Test 9: Overselling prevention (what-if: order exceeds stock)
-- Expected: FAILS with custom message "Insufficient stock for
-- requested quantity", NOT a generic CHECK constraint error
-- ------------------------------------------------------------
-- START TRANSACTION;
-- INSERT INTO orders (customer_id, total_amount) VALUES (1, 0);
-- SET @test_order_id = LAST_INSERT_ID();
-- INSERT INTO order_details (order_id, product_id, quantity, unit_price)
-- VALUES (@test_order_id, 5, 999, 349.00);  -- deliberately excessive quantity
-- ROLLBACK;  -- always rollback this test; do not COMMIT


-- ------------------------------------------------------------
-- Test 10: replenish_stock transaction safety (what-if: invalid product_id)
-- Expected: FAILS with Error 1452 (product_id 999 doesn't exist),
-- and — because the procedure now wraps its UPDATE/INSERT in its
-- own transaction — no partial change is left behind even if
-- product_id 999 had existed with a real row affected.
-- ------------------------------------------------------------
-- CALL replenish_stock(999, 50);

-- ------------------------------------------------------------
-- Test 11: replenish_stock still works correctly for real products
-- Expected: stock_quantity increases by exactly the given amount,
-- and exactly one new REPLENISHMENT log entry appears
-- ------------------------------------------------------------
-- SELECT stock_quantity FROM products WHERE product_id = 3;
-- CALL replenish_stock(3, 10);
-- SELECT stock_quantity FROM products WHERE product_id = 3;
-- SELECT * FROM inventory_logs WHERE product_id = 3 AND change_type = 'REPLENISHMENT' ORDER BY log_id DESC LIMIT 1;