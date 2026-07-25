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