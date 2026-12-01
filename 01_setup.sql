-- Run in a fresh, empty database.
CREATE TABLE customers (customer_id INT PRIMARY KEY, customer_name VARCHAR(100) NOT NULL);
CREATE TABLE orders (order_id INT PRIMARY KEY, customer_id INT NOT NULL, order_date DATE NOT NULL, status VARCHAR(20) NOT NULL, FOREIGN KEY (customer_id) REFERENCES customers(customer_id));
CREATE TABLE order_items (item_id INT PRIMARY KEY, order_id INT NOT NULL, product_name VARCHAR(100) NOT NULL, quantity INT NOT NULL, unit_price DECIMAL(10,2) NOT NULL, FOREIGN KEY (order_id) REFERENCES orders(order_id));
CREATE TABLE payments (payment_id INT PRIMARY KEY, order_id INT NOT NULL, amount DECIMAL(10,2) NOT NULL, status VARCHAR(20) NOT NULL, FOREIGN KEY (order_id) REFERENCES orders(order_id));
INSERT INTO customers VALUES (1,'Alice'),(2,'Bob'),(3,'Charlie'),(4,'Diana'),(5,'Eva');
INSERT INTO orders VALUES
(101,1,'2026-11-01','completed'),(102,1,'2026-11-05','completed'),
(103,2,'2026-11-06','completed'),(104,2,'2026-11-10','pending'),
(105,3,'2026-11-12','completed'),(106,3,'2026-11-15','completed'),
(107,4,'2026-11-18','pending'),(108,4,'2026-11-20','cancelled'),
(109,1,'2026-11-22','completed'),(110,2,'2026-11-25','completed');
INSERT INTO order_items VALUES
(1,101,'Keyboard',1,60.00),(2,101,'Mouse',1,40.00),
(3,102,'USB Cable',2,10.00),(4,102,'Adapter',1,20.00),
(5,103,'Monitor',1,180.00),(6,103,'HDMI Cable',2,10.00),
(7,104,'Webcam',1,50.00),(8,104,'USB Hub',1,30.00),
(9,105,'Headphones',1,75.00),(10,106,'Laptop Stand',1,35.00),
(11,106,'Mouse Pad',2,10.00),(12,107,'Speaker',2,25.00),
(13,108,'Keyboard',1,60.00),(14,109,'Monitor',1,180.00),
(15,109,'USB Cable',2,10.00),(16,109,'Adapter',1,20.00),
(17,110,'Mouse',2,40.00),(18,110,'Headphones',1,75.00),
(19,110,'USB Hub',1,30.00),(20,110,'USB Cable',1,10.00);
INSERT INTO payments VALUES
(1,101,70.00,'successful'),(2,101,30.00,'successful'),
(3,102,40.00,'successful'),(4,103,200.00,'failed'),
(5,103,200.00,'successful'),(6,104,30.00,'successful'),
(7,105,75.00,'successful'),(8,106,55.00,'successful'),
(9,107,50.00,'failed'),(10,109,100.00,'successful'),
(11,109,120.00,'successful'),(12,110,100.00,'successful'),
(13,110,95.00,'successful');
SELECT (SELECT COUNT(*) FROM orders) AS orders, (SELECT COUNT(*) FROM order_items) AS items, (SELECT COUNT(*) FROM payments) AS payments;
