USE inventory_order_system;

-- Sample seed data for products and customers

INSERT INTO products (product_name, category, price, stock_quantity, reorder_level) VALUES
('Wireless Mouse', 'Electronics', 19.99, 150, 20),
('Mechanical Keyboard', 'Electronics', 89.99, 60, 15),
('USB-C Cable 2m', 'Electronics', 9.99, 300, 50),
('Office Chair', 'Furniture', 149.50, 25, 5),
('Standing Desk', 'Furniture', 349.00, 12, 3),
('Notebook (A5)', 'Stationery', 4.50, 500, 100),
('Ballpoint Pen Pack (10)', 'Stationery', 6.25, 8, 30);

INSERT INTO customers (customer_name, email, phone) VALUES
('Amara Okafor', 'amara.okafor@example.com', '555-0101'),
('Kwame Mensah', 'kwame.mensah@example.com', '555-0102'),
('Zola Ndlovu', 'zola.ndlovu@example.com', NULL),
('Femi Adeyemi', 'femi.adeyemi@example.com', '555-0104');