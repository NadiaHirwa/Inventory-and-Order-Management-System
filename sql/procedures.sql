USE inventory_order_system;

-- ============================================================
-- Phase 4, Step 1: Stock replenishment procedure
-- Called on-demand to top up a product's stock, logging the
-- change in inventory_logs with change_type = 'REPLENISHMENT'.
--
-- Wrapped in its own transaction (START TRANSACTION / COMMIT)
-- after testing revealed that calling this with a non-existent
-- product_id could leave the UPDATE applied with no corresponding
-- log entry, if the INSERT failed afterward. See
-- docs/data_corrections_log.md, Incident 3.
--
-- Safely re-runnable: DROP IF EXISTS before CREATE, since MySQL
-- has no CREATE PROCEDURE IF NOT EXISTS syntax.
-- ============================================================

DROP PROCEDURE IF EXISTS replenish_stock;

DELIMITER $$

CREATE PROCEDURE replenish_stock(
    IN p_product_id INT,
    IN p_replenish_amount INT
)
BEGIN
    START TRANSACTION;

    UPDATE products
    SET stock_quantity = stock_quantity + p_replenish_amount
    WHERE product_id = p_product_id;

    INSERT INTO inventory_logs (product_id, change_amount, change_type, resulting_stock)
    SELECT p_product_id, p_replenish_amount, 'REPLENISHMENT', stock_quantity
    FROM products WHERE product_id = p_product_id;

    COMMIT;
END$$

DELIMITER ;


-- ============================================================
-- cancel_order: reverses a placed order — restores stock for
-- every line item, logs each restoration honestly with
-- change_type = 'CANCELLATION', and marks the order CANCELLED.
-- Cannot cancel a non-existent or already-cancelled order.
--
-- Safely re-runnable: DROP IF EXISTS before CREATE.
-- ============================================================

DROP PROCEDURE IF EXISTS cancel_order;

DELIMITER $$

CREATE PROCEDURE cancel_order(
    IN p_order_id INT
)
BEGIN
    DECLARE current_status VARCHAR(20);

    SELECT status INTO current_status
    FROM orders WHERE order_id = p_order_id;

    IF current_status IS NULL THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Order does not exist';
    ELSEIF current_status = 'CANCELLED' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Order is already cancelled';
    ELSE
        START TRANSACTION;

        UPDATE products p
        JOIN order_details od ON p.product_id = od.product_id
        SET p.stock_quantity = p.stock_quantity + od.quantity
        WHERE od.order_id = p_order_id;

        INSERT INTO inventory_logs (product_id, change_amount, change_type, resulting_stock)
        SELECT od.product_id, od.quantity, 'CANCELLATION', p.stock_quantity
        FROM order_details od
        JOIN products p ON od.product_id = p.product_id
        WHERE od.order_id = p_order_id;

        UPDATE orders
        SET status = 'CANCELLED'
        WHERE order_id = p_order_id;

        COMMIT;
    END IF;
END$$

DELIMITER ;