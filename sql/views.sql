USE inventory_order_system;

-- ============================================================
-- Phase 5, View 1: Order summary
-- Wraps Phase 3's Report 1 query as a reusable view — customer
-- name, order date, total amount, and number of items per order.
--
-- Safely re-runnable: CREATE OR REPLACE VIEW updates the view's
-- definition in place if it already exists.
-- ============================================================

CREATE OR REPLACE VIEW vw_order_summary AS
SELECT
    c.customer_name,
    o.order_id,
    o.order_date,
    o.total_amount,
    SUM(od.quantity) AS number_of_items
FROM orders o
JOIN customers c  ON o.customer_id = c.customer_id
JOIN order_details od ON o.order_id = od.order_id
GROUP BY o.order_id, c.customer_name, o.order_date, o.total_amount;

-- ============================================================
-- Phase 5, View 2: Low-stock alert
-- Wraps Phase 3's Report 2 query — products whose stock has
-- fallen below their own reorder_level.
-- ============================================================

CREATE OR REPLACE VIEW vw_low_stock_products AS
SELECT
    product_id,
    product_name,
    category,
    stock_quantity,
    reorder_level,
    (reorder_level - stock_quantity) AS units_below_reorder_point
FROM products
WHERE stock_quantity < reorder_level;