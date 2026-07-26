-- Inventory and Order Management System
-- Reconciled MySQL schema (MySQL 8.0.46 — CHECK constraints fully enforced)

CREATE TABLE products (
    product_id      INT PRIMARY KEY AUTO_INCREMENT,
    product_name    VARCHAR(150) NOT NULL,
    category        VARCHAR(80)  NOT NULL,
    price           DECIMAL(10,2) NOT NULL CHECK (price >= 0),
    stock_quantity  INT NOT NULL DEFAULT 0 CHECK (stock_quantity >= 0),
    reorder_level   INT NOT NULL DEFAULT 10 CHECK (reorder_level >= 0)
);

CREATE TABLE customers (
    customer_id     INT PRIMARY KEY AUTO_INCREMENT,
    customer_name   VARCHAR(150) NOT NULL,
    email           VARCHAR(150) UNIQUE NOT NULL,
    phone           VARCHAR(20)
);

CREATE TABLE orders (
    order_id        INT PRIMARY KEY AUTO_INCREMENT,
    customer_id     INT NOT NULL,
    order_date      DATETIME NOT NULL DEFAULT (NOW()),
    total_amount    DECIMAL(10,2) NOT NULL DEFAULT 0,
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
);

CREATE TABLE order_details (
    order_detail_id INT PRIMARY KEY AUTO_INCREMENT,
    order_id        INT NOT NULL,
    product_id      INT NOT NULL,
    quantity        INT NOT NULL CHECK (quantity > 0),
    unit_price      DECIMAL(10,2) NOT NULL CHECK (unit_price >= 0),
    FOREIGN KEY (order_id) REFERENCES orders(order_id),
    FOREIGN KEY (product_id) REFERENCES products(product_id)
);

CREATE TABLE inventory_logs (
    log_id          INT PRIMARY KEY AUTO_INCREMENT,
    product_id      INT NOT NULL,
    change_amount   INT NOT NULL,
    change_type     VARCHAR(20) NOT NULL,
    log_timestamp   DATETIME NOT NULL DEFAULT (NOW()),
    FOREIGN KEY (product_id) REFERENCES products(product_id)
);


-- Phase 4: added to support automated customer tier tracking
ALTER TABLE customers
ADD COLUMN customer_tier VARCHAR(10) NOT NULL DEFAULT 'Bronze';