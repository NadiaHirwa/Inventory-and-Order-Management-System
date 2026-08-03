USE inventory_order_system;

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


