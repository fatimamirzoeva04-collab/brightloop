SELECT month, COUNT(*) AS rows_, COUNT(DISTINCT customer_id) AS customers, COUNT(*) - COUNT(DISTINCT customer_id) AS extra_rows
FROM monthly_billing GROUP BY month ORDER BY month;
