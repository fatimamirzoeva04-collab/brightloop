-- Cancel reasons with plan mix, tenure, and cross-table traits of the cancellers
SELECT c.cancel_reason, COUNT(*) AS n,
       SUM(c.plan = 'Starter') AS starter, SUM(c.plan = 'Growth') AS growth, SUM(c.plan = 'Premium') AS premium,
       ROUND(AVG(julianday(c.cancel_date) - julianday(c.signup_date)), 0) AS avg_days_tenure,
       SUM(EXISTS (SELECT 1 FROM support_tickets t WHERE t.customer_id = c.customer_id)) AS had_ticket,
       SUM(EXISTS (SELECT 1 FROM support_tickets t WHERE t.customer_id = c.customer_id AND t.category = 'integrations')) AS had_integ_ticket,
       SUM(EXISTS (SELECT 1 FROM support_tickets t WHERE t.customer_id = c.customer_id AND t.category = 'billing')) AS had_billing_ticket,
       SUM(EXISTS (SELECT 1 FROM monthly_billing b WHERE b.customer_id = c.customer_id AND b.status = 'failed')) AS had_failed_charge,
       SUM((SELECT MAX(integrations_connected) FROM product_usage u WHERE u.customer_id = c.customer_id) = 0) AS never_integrated
FROM customers c
WHERE c.cancel_date IS NOT NULL
GROUP BY c.cancel_reason
UNION ALL
-- Same traits for customers who never cancelled, as a baseline
SELECT '(still customers)', COUNT(*),
       SUM(c.plan = 'Starter'), SUM(c.plan = 'Growth'), SUM(c.plan = 'Premium'),
       ROUND(AVG(julianday('2026-07-31') - julianday(c.signup_date)), 0),
       SUM(EXISTS (SELECT 1 FROM support_tickets t WHERE t.customer_id = c.customer_id)),
       SUM(EXISTS (SELECT 1 FROM support_tickets t WHERE t.customer_id = c.customer_id AND t.category = 'integrations')),
       SUM(EXISTS (SELECT 1 FROM support_tickets t WHERE t.customer_id = c.customer_id AND t.category = 'billing')),
       SUM(EXISTS (SELECT 1 FROM monthly_billing b WHERE b.customer_id = c.customer_id AND b.status = 'failed')),
       SUM((SELECT MAX(integrations_connected) FROM product_usage u WHERE u.customer_id = c.customer_id) = 0)
FROM customers c
WHERE c.cancel_date IS NULL
ORDER BY n DESC;
