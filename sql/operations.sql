-- Order placement transaction (Phase 2)
-- Canonical example: Customer 2 (Kwame Mensah) orders 3x USB-C Cable 2m, 1x Notebook (A5)

START TRANSACTION;

INSERT INTO orders (customer_id, total_amount)
VALUES (2, 0);

SET @new_order_id = LAST_INSERT_ID();

INSERT INTO order_details (order_id, product_id, quantity, unit_price)
VALUES
    (@new_order_id, 3, 3, 9.99),
    (@new_order_id, 6, 1, 4.50);

UPDATE products SET stock_quantity = stock_quantity - 3 WHERE product_id = 3;
UPDATE products SET stock_quantity = stock_quantity - 1 WHERE product_id = 6;

INSERT INTO inventory_logs (product_id, change_amount, change_type)
VALUES
    (3, -3, 'ORDER'),
    (6, -1, 'ORDER');

UPDATE orders
SET total_amount = (
    SELECT SUM(quantity * unit_price)
    FROM order_details
    WHERE order_id = @new_order_id
)
WHERE order_id = @new_order_id;

COMMIT;