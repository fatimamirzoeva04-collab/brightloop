SELECT b.*
FROM monthly_billing b
JOIN (SELECT customer_id, month FROM monthly_billing GROUP BY 1, 2 HAVING COUNT(*) > 1) d
  ON d.customer_id = b.customer_id AND d.month = b.month
ORDER BY b.month, b.customer_id, b.billing_id;
