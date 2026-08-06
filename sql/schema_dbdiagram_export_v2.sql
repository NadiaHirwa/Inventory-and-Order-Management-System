CREATE TABLE `products` (
  `product_id` int PRIMARY KEY AUTO_INCREMENT,
  `product_name` varchar(150) NOT NULL,
  `category` varchar(80) NOT NULL,
  `price` decimal(10,2) NOT NULL,
  `stock_quantity` int NOT NULL DEFAULT 0,
  `reorder_level` int NOT NULL DEFAULT 10
);

CREATE TABLE `customers` (
  `customer_id` int PRIMARY KEY AUTO_INCREMENT,
  `customer_name` varchar(150) NOT NULL,
  `email` varchar(150) UNIQUE NOT NULL COMMENT 'CHECK constraint: must match email pattern',
  `phone` varchar(20),
  `customer_tier` varchar(10) NOT NULL DEFAULT 'Bronze'
);

CREATE TABLE `orders` (
  `order_id` int PRIMARY KEY AUTO_INCREMENT,
  `customer_id` int NOT NULL,
  `order_date` timestamp NOT NULL DEFAULT (now()),
  `total_amount` decimal(10,2) NOT NULL DEFAULT 0,
  `status` varchar(20) NOT NULL DEFAULT 'PLACED'
);

CREATE TABLE `order_details` (
  `order_detail_id` int PRIMARY KEY AUTO_INCREMENT,
  `order_id` int NOT NULL,
  `product_id` int NOT NULL,
  `quantity` int NOT NULL,
  `unit_price` decimal(10,2) NOT NULL
);

CREATE TABLE `inventory_logs` (
  `log_id` int PRIMARY KEY AUTO_INCREMENT,
  `product_id` int NOT NULL,
  `change_amount` int NOT NULL,
  `change_type` varchar(20) NOT NULL,
  `resulting_stock` int NOT NULL DEFAULT 0,
  `log_timestamp` timestamp NOT NULL DEFAULT (now())
);

CREATE TABLE `customer_tiers` (
  `tier_name` varchar(10) PRIMARY KEY,
  `min_spend` decimal(10,2) NOT NULL
);

ALTER TABLE `orders` ADD FOREIGN KEY (`customer_id`) REFERENCES `customers` (`customer_id`);

ALTER TABLE `order_details` ADD FOREIGN KEY (`order_id`) REFERENCES `orders` (`order_id`);

ALTER TABLE `order_details` ADD FOREIGN KEY (`product_id`) REFERENCES `products` (`product_id`);

ALTER TABLE `inventory_logs` ADD FOREIGN KEY (`product_id`) REFERENCES `products` (`product_id`);
