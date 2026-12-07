-- March 2026 collected revenue, counting each customer-month once (keep the earliest billing_id of any duplicate pair).
WITH one_per_customer AS (
  SELECT b.*
  FROM monthly_billing b
  WHERE b.month = '2026-03'
    AND b.billing_id = (SELECT MIN(b2.billing_id) FROM monthly_billing b2
                        WHERE b2.customer_id = b.customer_id AND b2.month = b.month)
)
SELECT 'deduplicated' AS version, COUNT(*) AS charges, COUNT(DISTINCT customer_id) AS customers,
       ROUND(SUM(mrr), 2) AS billed, ROUND(SUM(amount_paid), 2) AS collected
FROM one_per_customer
UNION ALL
SELECT 'raw', COUNT(*), COUNT(DISTINCT customer_id), ROUND(SUM(mrr), 2), ROUND(SUM(amount_paid), 2)
FROM monthly_billing WHERE month = '2026-03'
UNION ALL
-- Where the duplicate ID run sits: last March ID before it, and the IDs around it
SELECT 'ids: max non-dup Mar / min Apr / max Apr / max overall',
       (SELECT MAX(billing_id) FROM monthly_billing WHERE month = '2026-03' AND billing_id < 'INV-006768'),
       (SELECT MIN(billing_id) FROM monthly_billing WHERE month = '2026-04'),
       (SELECT MAX(billing_id) FROM monthly_billing WHERE month = '2026-04'),
       (SELECT MAX(billing_id) FROM monthly_billing);
