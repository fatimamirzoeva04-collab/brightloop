-- A) Integrations by plan: is "Missing integrations" a Starter-plan limit? Max integrations ever connected, per customer.
SELECT 'A max integrations' AS q, c.plan AS k1, mx AS k2, COUNT(*) AS n, SUM(c.cancel_date IS NOT NULL) AS cancelled, NULL AS x
FROM customers c JOIN (SELECT customer_id, MAX(integrations_connected) AS mx FROM product_usage GROUP BY 1) u USING (customer_id)
GROUP BY c.plan, mx
UNION ALL
-- B) Integrations tickets: how were they handled for cancellers vs stayers (satisfaction, days to resolve, still open)?
SELECT 'B integ tickets', CASE WHEN c.cancel_date IS NULL THEN 'stayed' ELSE 'cancelled: ' || c.cancel_reason END, c.plan,
       COUNT(*), ROUND(AVG(t.satisfaction), 2) || ' avg sat (n=' || COUNT(t.satisfaction) || ')',
       ROUND(AVG(julianday(t.resolved_date) - julianday(t.opened_date)), 1) || ' days to resolve; open=' || SUM(t.resolved_date IS NULL)
FROM support_tickets t JOIN customers c USING (customer_id)
WHERE t.category = 'integrations'
GROUP BY 2, 3
UNION ALL
-- C) "Missing integrations" cancellers: days from their first integrations ticket to cancel date
SELECT 'C ticket->cancel days', CASE WHEN d < 15 THEN 'a <15' WHEN d < 31 THEN 'b 15-30' WHEN d < 61 THEN 'c 31-60' ELSE 'd 61+' END, NULL, COUNT(*), NULL, NULL
FROM (SELECT julianday(c.cancel_date) - julianday(MIN(t.opened_date)) AS d
      FROM customers c JOIN support_tickets t USING (customer_id)
      WHERE c.cancel_reason = 'Missing integrations' AND t.category = 'integrations' AND t.opened_date <= c.cancel_date
      GROUP BY c.customer_id)
GROUP BY 2
ORDER BY 1, 2, 3;
