-- Run both plans against the same extended dataset.
SELECT (SELECT COUNT(*) FROM orders) AS orders, (SELECT COUNT(*) FROM order_items) AS items, (SELECT COUNT(*) FROM payments) AS payments;
EXPLAIN FORMAT=JSON
WITH item_totals AS (
    SELECT order_id, SUM(quantity * unit_price) AS order_value
    FROM order_items GROUP BY order_id
),
payment_totals AS (
    SELECT order_id, SUM(amount) AS collected_payments
    FROM payments WHERE status = 'successful' GROUP BY order_id
)
SELECT o.order_id, c.customer_name,
    COALESCE(it.order_value, 0) AS order_value,
    COALESCE(pt.collected_payments, 0) AS collected_payments,
    COALESCE(it.order_value, 0) - COALESCE(pt.collected_payments, 0) AS outstanding_balance
FROM orders o
JOIN customers c ON c.customer_id = o.customer_id
LEFT JOIN item_totals it ON it.order_id = o.order_id
LEFT JOIN payment_totals pt ON pt.order_id = o.order_id
WHERE o.status <> 'cancelled'
ORDER BY o.order_id;

EXPLAIN FORMAT=JSON
SELECT o.order_id, c.customer_name,
    COALESCE(it.order_value, 0) AS order_value,
    COALESCE(pt.collected_payments, 0) AS collected_payments,
    COALESCE(it.order_value, 0) - COALESCE(pt.collected_payments, 0) AS outstanding_balance
FROM orders o
JOIN customers c ON c.customer_id = o.customer_id
LEFT JOIN (
    SELECT order_id, SUM(quantity * unit_price) AS order_value
    FROM order_items GROUP BY order_id
) it ON it.order_id = o.order_id
LEFT JOIN (
    SELECT order_id, SUM(amount) AS collected_payments
    FROM payments WHERE status = 'successful' GROUP BY order_id
) pt ON pt.order_id = o.order_id
WHERE o.status <> 'cancelled'
ORDER BY o.order_id;
