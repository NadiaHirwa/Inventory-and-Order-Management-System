-- ============================================================
-- Phase 3, Report 1: Order summary
-- Shows customer name, order date, total amount, and the total
-- number of items (units) purchased in each order.
-- ============================================================

SELECT
    c.customer_name,                      -- who placed the order
    o.order_id,
    o.order_date,
    o.total_amount,                       -- trusting the automated total from Phase 2
    SUM(od.quantity) AS number_of_items   -- total units across all line items in this order
FROM orders o
JOIN customers c  ON o.customer_id = c.customer_id
JOIN order_details od ON o.order_id = od.order_id
GROUP BY o.order_id, c.customer_name, o.order_date, o.total_amount
ORDER BY o.order_date;


-- ============================================================
-- Phase 3, Report 2: Low-stock alert
-- Flags every product whose current stock_quantity has fallen
-- below its own reorder_level — these need replenishment.
-- ============================================================

SELECT
    product_id,
    product_name,
    category,
    stock_quantity,
    reorder_level,
    (reorder_level - stock_quantity) AS units_below_reorder_point
FROM products
WHERE stock_quantity < reorder_level
ORDER BY units_below_reorder_point DESC;


-- ============================================================
-- Phase 3, Report 3: Customer spending tiers
-- Categorizes each customer into Bronze/Silver/Gold based on
-- their total spending across all orders.
-- ============================================================

SELECT
    c.customer_id,
    c.customer_name,
    COALESCE(SUM(o.total_amount), 0) AS total_spent,
    CASE
        WHEN COALESCE(SUM(o.total_amount), 0) >= 100 THEN 'Gold'
        WHEN COALESCE(SUM(o.total_amount), 0) >= 30  THEN 'Silver'
        ELSE 'Bronze'
    END AS customer_tier
FROM customers c
LEFT JOIN orders o ON c.customer_id = o.customer_id
GROUP BY c.customer_id, c.customer_name
ORDER BY total_spent DESC;


-- ============================================================
-- Phase 3, Report 4: Bulk discount calculation
-- Uses a CTE to compute each line item's discount_rate ONCE,
-- based on quantity ordered, then reuses that value afterward
-- instead of repeating the CASE logic (avoids the displayed
-- rate and the applied discount ever silently disagreeing).
-- ============================================================

WITH line_discounts AS (
    SELECT
        od.order_detail_id,
        od.order_id,
        od.product_id,
        od.quantity,
        od.unit_price,
        CASE
            WHEN od.quantity >= 10 THEN 0.15
            WHEN od.quantity >= 5  THEN 0.10
            ELSE 0
        END AS discount_rate
    FROM order_details od
)
SELECT
    ld.order_detail_id,
    ld.order_id,
    p.product_name,
    ld.quantity,
    ld.unit_price,
    (ld.quantity * ld.unit_price) AS original_line_total,
    ld.discount_rate,
    ROUND((ld.quantity * ld.unit_price) * (1 - ld.discount_rate), 2) AS discounted_line_total
FROM line_discounts ld
JOIN products p ON ld.product_id = p.product_id
ORDER BY ld.order_id, ld.order_detail_id;


-- ============================================================
-- Order placement transaction (Phase 2 pattern, reused)
-- Customer 3 (Zola Ndlovu) orders 12x Notebook (A5) — deliberately
-- a bulk quantity, to prove Report 4's 15% discount tier
-- (quantity >= 10) actually activates on real data.
-- ============================================================

START TRANSACTION;

INSERT INTO orders (customer_id, total_amount)
VALUES (3, 0);

SET @new_order_id = LAST_INSERT_ID();

INSERT INTO order_details (order_id, product_id, quantity, unit_price)
VALUES (@new_order_id, 6, 12, 4.50);

UPDATE products SET stock_quantity = stock_quantity - 12 WHERE product_id = 6;

INSERT INTO inventory_logs (product_id, change_amount, change_type)
VALUES (6, -12, 'ORDER');

UPDATE orders
SET total_amount = (
    SELECT SUM(quantity * unit_price)
    FROM order_details
    WHERE order_id = @new_order_id
)
WHERE order_id = @new_order_id;

COMMIT;