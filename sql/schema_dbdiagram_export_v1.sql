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
  `email` varchar(150) UNIQUE NOT NULL,
  `phone` varchar(20)
);

CREATE TABLE `orders` (
  `order_id` int PRIMARY KEY AUTO_INCREMENT,
  `customer_id` int NOT NULL,
  `order_date` datetime NOT NULL DEFAULT (now()),
  `total_amount` decimal(10,2) NOT NULL DEFAULT 0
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
  `log_timestamp` datetime NOT NULL DEFAULT (now())
);

ALTER TABLE `orders` ADD FOREIGN KEY (`customer_id`) REFERENCES `customers` (`customer_id`);

ALTER TABLE `order_details` ADD FOREIGN KEY (`order_id`) REFERENCES `orders` (`order_id`);

ALTER TABLE `order_details` ADD FOREIGN KEY (`product_id`) REFERENCES `products` (`product_id`);

ALTER TABLE `inventory_logs` ADD FOREIGN KEY (`product_id`) REFERENCES `products` (`product_id`);
