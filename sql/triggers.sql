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