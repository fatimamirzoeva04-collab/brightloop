SELECT status, COUNT(*) AS charges, ROUND(SUM(mrr), 2) AS billed, ROUND(SUM(amount_paid), 2) AS collected
FROM monthly_billing WHERE month = '2026-03' GROUP BY status
UNION ALL
SELECT 'TOTAL', COUNT(*), ROUND(SUM(mrr), 2), ROUND(SUM(amount_paid), 2)
FROM monthly_billing WHERE month = '2026-03';
