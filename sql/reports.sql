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
-- Phase 3, Report 4: Bulk discount calculation
-- Applies a discount percentage to each order_details line item
-- based on quantity ordered, and shows the resulting discounted
-- line total alongside the original.
-- ============================================================

SELECT
    od.order_detail_id,
    od.order_id,
    p.product_name,
    od.quantity,
    od.unit_price,
    (od.quantity * od.unit_price) AS original_line_total,
    CASE
        WHEN od.quantity >= 10 THEN 0.15
        WHEN od.quantity >= 5  THEN 0.10
        ELSE 0
    END AS discount_rate,
    ROUND(
        (od.quantity * od.unit_price) *
        (1 - CASE
                WHEN od.quantity >= 10 THEN 0.15
                WHEN od.quantity >= 5  THEN 0.10
                ELSE 0
             END), 2
    ) AS discounted_line_total
FROM order_details od
JOIN products p ON od.product_id = p.product_id
ORDER BY od.order_id, od.order_detail_id;