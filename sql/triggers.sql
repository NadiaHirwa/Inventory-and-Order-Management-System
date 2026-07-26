-- ============================================================
-- Phase 4, Step 2: Auto-deduct stock on order placement
-- Fires automatically every time a new row is inserted into
-- order_details — deducts stock and logs the change, with
-- no manual UPDATE/INSERT needed.
-- ============================================================

DELIMITER $$

CREATE TRIGGER trg_deduct_stock_after_order_detail
AFTER INSERT ON order_details
FOR EACH ROW
BEGIN
    UPDATE products
    SET stock_quantity = stock_quantity - NEW.quantity
    WHERE product_id = NEW.product_id;

    INSERT INTO inventory_logs (product_id, change_amount, change_type)
    VALUES (NEW.product_id, -NEW.quantity, 'ORDER');
END$$

DELIMITER ;



-- ============================================================
-- Phase 4, Step 3: Auto-calculate order total
-- Fires automatically every time a row is inserted into
-- order_details, recalculating that order's total_amount from
-- ALL its line items — no manual UPDATE orders needed anymore.
-- ============================================================

DELIMITER $$

CREATE TRIGGER trg_update_order_total_after_insert
AFTER INSERT ON order_details
FOR EACH ROW
BEGIN
    UPDATE orders
    SET total_amount = (
        SELECT SUM(quantity * unit_price)
        FROM order_details
        WHERE order_id = NEW.order_id
    )
    WHERE order_id = NEW.order_id;
END$$

DELIMITER ;