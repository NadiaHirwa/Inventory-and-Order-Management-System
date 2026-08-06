USE inventory_order_system;

-- ============================================================
-- Phase 4, Step 2: Auto-deduct stock on order placement
-- Fires automatically every time a new row is inserted into
-- order_details — deducts stock and logs the change, with
-- no manual UPDATE/INSERT needed.
--
-- Safely re-runnable: DROP IF EXISTS before CREATE.
-- ============================================================

DROP TRIGGER IF EXISTS trg_deduct_stock_after_order_detail;

DELIMITER $$

CREATE TRIGGER trg_deduct_stock_after_order_detail
AFTER INSERT ON order_details
FOR EACH ROW
BEGIN
    UPDATE products
    SET stock_quantity = stock_quantity - NEW.quantity
    WHERE product_id = NEW.product_id;

    INSERT INTO inventory_logs (product_id, change_amount, change_type, resulting_stock)
    SELECT NEW.product_id, -NEW.quantity, 'ORDER', stock_quantity
    FROM products WHERE product_id = NEW.product_id;

END$$

DELIMITER ;



-- ============================================================
-- Phase 4, Step 3: Auto-calculate order total
-- Fires automatically every time a row is inserted into
-- order_details, recalculating that order's total_amount from
-- ALL its line items — no manual UPDATE orders needed anymore.
-- ============================================================

DROP TRIGGER IF EXISTS trg_update_order_total_after_insert;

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



-- ============================================================
-- Phase 4, Step 4 (REVISED): Auto-update customer tier
-- Now looks up thresholds from customer_tiers instead of a
-- hardcoded CASE, and excludes CANCELLED orders from the total
-- spend calculation (a cancelled order shouldn't count toward
-- a customer's tier).
-- ============================================================

DROP TRIGGER IF EXISTS trg_update_customer_tier_after_order_update;

DELIMITER $$

CREATE TRIGGER trg_update_customer_tier_after_order_update
AFTER UPDATE ON orders
FOR EACH ROW
BEGIN
    DECLARE customer_total DECIMAL(10,2);

    SELECT COALESCE(SUM(total_amount), 0) INTO customer_total
    FROM orders
    WHERE customer_id = NEW.customer_id
      AND status <> 'CANCELLED';

    UPDATE customers
    SET customer_tier = (
        SELECT tier_name
        FROM customer_tiers
        WHERE min_spend <= customer_total
        ORDER BY min_spend DESC
        LIMIT 1
    )
    WHERE customer_id = NEW.customer_id;
END$$

DELIMITER ;



-- ============================================================
-- Phase 4 addendum: Prevent overselling
-- Fires BEFORE an order_detail row is inserted, checking whether
-- enough stock actually exists. Raises a clear custom error if
-- not, rather than letting a generic CHECK constraint violation
-- occur deep inside the AFTER triggers.
--
-- KNOWN LIMITATION: this does not prevent an already-created
-- orders "shell" row from remaining uncommitted if the calling
-- session/application fails to ROLLBACK after this error. See
-- docs/architecture.md, "Known Limitation: Overselling and
-- Phantom Orders."
-- ============================================================

DROP TRIGGER IF EXISTS trg_check_stock_before_order;

DELIMITER $$

CREATE TRIGGER trg_check_stock_before_order
BEFORE INSERT ON order_details
FOR EACH ROW
BEGIN
    DECLARE available_stock INT;

    SELECT stock_quantity INTO available_stock
    FROM products WHERE product_id = NEW.product_id;

    IF available_stock < NEW.quantity THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Insufficient stock for requested quantity';
    END IF;
END$$

DELIMITER ;