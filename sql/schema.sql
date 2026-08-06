-- ============================================================
-- Create and select the database. Safe to re-run: CREATE
-- DATABASE IF NOT EXISTS won't fail if it already exists.
-- ============================================================

CREATE DATABASE IF NOT EXISTS inventory_order_system;

USE inventory_order_system;


-- Inventory and Order Management System
-- Reconciled MySQL schema (MySQL 8.0.46 — CHECK constraints fully enforced)
-- Safely re-runnable: all CREATE TABLE statements use IF NOT EXISTS.

CREATE TABLE IF NOT EXISTS products (
    product_id      INT PRIMARY KEY AUTO_INCREMENT,
    product_name    VARCHAR(150) NOT NULL,
    category        VARCHAR(80)  NOT NULL,
    price           DECIMAL(10,2) NOT NULL CHECK (price >= 0),
    stock_quantity  INT NOT NULL DEFAULT 0 CHECK (stock_quantity >= 0),
    reorder_level   INT NOT NULL DEFAULT 10 CHECK (reorder_level >= 0)
);

CREATE TABLE IF NOT EXISTS customers (
    customer_id     INT PRIMARY KEY AUTO_INCREMENT,
    customer_name   VARCHAR(150) NOT NULL,
    email           VARCHAR(150) UNIQUE NOT NULL,
    phone           VARCHAR(20)
);

CREATE TABLE IF NOT EXISTS orders (
    order_id        INT PRIMARY KEY AUTO_INCREMENT,
    customer_id     INT NOT NULL,
    order_date      DATETIME NOT NULL DEFAULT (NOW()),
    total_amount    DECIMAL(10,2) NOT NULL DEFAULT 0,
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
);

CREATE TABLE IF NOT EXISTS order_details (
    order_detail_id INT PRIMARY KEY AUTO_INCREMENT,
    order_id        INT NOT NULL,
    product_id      INT NOT NULL,
    quantity        INT NOT NULL CHECK (quantity > 0),
    unit_price      DECIMAL(10,2) NOT NULL CHECK (unit_price >= 0),
    FOREIGN KEY (order_id) REFERENCES orders(order_id),
    FOREIGN KEY (product_id) REFERENCES products(product_id)
);

CREATE TABLE IF NOT EXISTS inventory_logs (
    log_id          INT PRIMARY KEY AUTO_INCREMENT,
    product_id      INT NOT NULL,
    change_amount   INT NOT NULL,
    change_type     VARCHAR(20) NOT NULL,
    log_timestamp   DATETIME NOT NULL DEFAULT (NOW()),
    FOREIGN KEY (product_id) REFERENCES products(product_id)
);


-- ============================================================
-- customer_tiers: stores tier thresholds as data, replacing the
-- hardcoded 100/30 values previously duplicated between the
-- tier trigger and reports.sql's Report 3.
--
-- NOTE: the seed values below (Bronze/Silver/Gold) are kept here
-- in schema.sql, not seed_data.sql, because they are required
-- reference/configuration data the system depends on to function
-- correctly — unlike seed_data.sql's sample products/customers,
-- which are optional, disposable example data.
-- ============================================================

CREATE TABLE IF NOT EXISTS customer_tiers (
    tier_name   VARCHAR(10) PRIMARY KEY,
    min_spend   DECIMAL(10,2) NOT NULL CHECK (min_spend >= 0)
);

INSERT IGNORE INTO customer_tiers (tier_name, min_spend) VALUES
('Bronze', 0),
('Silver', 30),
('Gold', 100);


-- Phase 4: added to support automated customer tier tracking
-- NOTE: plain ADD COLUMN, not IF NOT EXISTS — that syntax proved
-- unreliable in this environment (see docs/data_corrections_log.md,
-- Incident 4). If re-running this script against a database that
-- already has this column, this line will need to be skipped manually.
ALTER TABLE customers
ADD COLUMN customer_tier VARCHAR(10) NOT NULL DEFAULT 'Bronze';

-- Added to support order cancellation lifecycle
-- Same note applies: plain ADD COLUMN, not IF NOT EXISTS
ALTER TABLE orders
ADD COLUMN status VARCHAR(20) NOT NULL DEFAULT 'PLACED';


ALTER TABLE customers
ADD CONSTRAINT chk_email_format
CHECK (email REGEXP '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$');


ALTER TABLE inventory_logs
ADD COLUMN resulting_stock INT NOT NULL DEFAULT 0;