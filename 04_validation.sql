-- Run once after original setup and initial comparison.
INSERT INTO orders VALUES
(111, 1, '2026-11-26', 'completed'),
(112, 2, '2026-11-27', 'pending'),
(113, 3, '2026-11-28', 'completed');
INSERT INTO order_items VALUES
(21, 111, 'Keyboard', 1, 100.00),
(22, 112, 'Mouse', 1, 40.00),
(23, 113, 'Adapter', 1, 20.00);
INSERT INTO payments VALUES
(14, 111, 50.00, 'successful'),
(15, 111, 50.00, 'successful'),
(16, 113, 25.00, 'successful');
SELECT (SELECT COUNT(*) FROM orders) AS orders, (SELECT COUNT(*) FROM order_items) AS items, (SELECT COUNT(*) FROM payments) AS payments;
-- Rerun both solutions from 03_solutions.sql. Expected rows: see README.
SELECT COUNT(*) AS payment_count, SUM(CASE WHEN status = 'successful' THEN 1 ELSE 0 END) AS successful_count FROM payments;
