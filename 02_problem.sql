-- Deliberately flawed query
SELECT o.order_id, c.customer_name,
    SUM(oi.quantity * oi.unit_price) AS order_value,
    COALESCE(SUM(p.amount), 0) AS collected_payments,
    SUM(oi.quantity * oi.unit_price) - COALESCE(SUM(p.amount), 0) AS outstanding_balance
FROM orders o
JOIN customers c ON c.customer_id = o.customer_id
JOIN order_items oi ON oi.order_id = o.order_id
LEFT JOIN payments p ON p.order_id = o.order_id AND p.status = 'successful'
WHERE o.status <> 'cancelled'
GROUP BY o.order_id, c.customer_name
ORDER BY o.order_id;

-- Inspect join fan-out
SELECT o.order_id, oi.item_id, oi.product_name,
    oi.quantity * oi.unit_price AS item_value, p.payment_id, p.amount AS payment_amount
FROM orders o
JOIN order_items oi ON oi.order_id = o.order_id
LEFT JOIN payments p ON p.order_id = o.order_id AND p.status = 'successful'
WHERE o.order_id = 101
ORDER BY oi.item_id, p.payment_id;
