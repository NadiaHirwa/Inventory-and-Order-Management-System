-- ============================================================
-- Phase 4, Step 1: Stock replenishment procedure
-- Called on-demand to top up a product's stock, logging the
-- change in inventory_logs with change_type = 'REPLENISHMENT'.
-- ============================================================

DELIMITER $$

CREATE PROCEDURE replenish_stock(
    IN p_product_id INT,
    IN p_replenish_amount INT
)
BEGIN
    UPDATE products
    SET stock_quantity = stock_quantity + p_replenish_amount
    WHERE product_id = p_product_id;

    INSERT INTO inventory_logs (product_id, change_amount, change_type)
    VALUES (p_product_id, p_replenish_amount, 'REPLENISHMENT');
END$$

DELIMITER ;


-- ============================================================
-- Phase 4, Step 1: Stock replenishment procedure 
-- Called on-demand to top up a product's stock, logging the
-- change in inventory_logs with change_type = 'REPLENISHMENT'.
--
-- UPDATED: wrapped in its own transaction (START TRANSACTION /
-- COMMIT) after testing revealed calling this with a non-existent
-- product_id could leave the UPDATE applied with no corresponding
-- log entry, if the INSERT failed afterward. See
-- docs/data_corrections_log.md, Incident 3.
-- ============================================================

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

    INSERT INTO inventory_logs (product_id, change_amount, change_type)
    VALUES (p_product_id, p_replenish_amount, 'REPLENISHMENT');

    COMMIT;
END$$

DELIMITER ;