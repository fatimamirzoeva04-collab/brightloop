-- Probe: JSON1 availability, SQLite version, and how integrations at end of signup month vs end of month 2 split the pre-April cohort
SELECT sqlite_version() AS v, json_object('a', 1) AS j, 'signup-month' AS when_, MIN(u.integrations_connected, 2) AS integ, COUNT(*) AS n, SUM(c.cancel_date IS NOT NULL) AS cancelled
FROM customers c JOIN product_usage u ON u.customer_id = c.customer_id AND u.month = substr(c.signup_date, 1, 7)
WHERE c.signup_date < '2026-04-01' GROUP BY 4
UNION ALL
SELECT NULL, NULL, 'month-2 (no row = cancelled first month)', COALESCE(MIN(u.integrations_connected, 2), -1), COUNT(*), SUM(c.cancel_date IS NOT NULL)
FROM customers c LEFT JOIN product_usage u ON u.customer_id = c.customer_id AND u.month = strftime('%Y-%m', substr(c.signup_date,1,7) || '-01', '+1 month')
WHERE c.signup_date < '2026-04-01' GROUP BY 4;
