-- Usage trajectory: for cancellers, average share of seats active N full months before the cancel month,
-- using that month's billed seats. Baseline: stayers' full months.
WITH seat_m AS (SELECT customer_id, month, MAX(seats) AS seats FROM monthly_billing GROUP BY 1, 2),
u AS (
  SELECT u.customer_id, u.month, 1.0 * u.active_users / s.seats AS active_share, u.reports_created, u.logins,
         c.cancel_date, c.signup_date,
         CASE WHEN c.cancel_date IS NOT NULL THEN
           (CAST(substr(c.cancel_date,1,4) AS INT)*12 + CAST(substr(c.cancel_date,6,2) AS INT))
         - (CAST(substr(u.month,1,4) AS INT)*12 + CAST(substr(u.month,6,2) AS INT)) END AS months_before_cancel
  FROM product_usage u JOIN customers c USING (customer_id) JOIN seat_m s USING (customer_id, month)
  WHERE u.month <> substr(c.signup_date, 1, 7)
)
SELECT 'cancellers' AS grp, months_before_cancel AS k, COUNT(*) AS n,
       ROUND(100 * AVG(active_share), 1) AS avg_pct_seats_active, ROUND(AVG(logins), 1) AS avg_logins, ROUND(AVG(reports_created), 1) AS avg_reports,
       SUM(active_share < 0.5) AS months_under_half_active
FROM u WHERE months_before_cancel BETWEEN 1 AND 4 GROUP BY k
UNION ALL
SELECT 'stayers (all full months)', NULL, COUNT(*), ROUND(100 * AVG(active_share), 1), ROUND(AVG(logins), 1), ROUND(AVG(reports_created), 1), SUM(active_share < 0.5)
FROM u WHERE cancel_date IS NULL
UNION ALL
-- Fixed satisfaction grouping: lowest rating in a month vs cancelling next month (same panel rules as churn_explore_2)
SELECT 'sat panel', grp, COUNT(*), ROUND(100.0 * AVG(cancels_next), 1), SUM(cancels_next), NULL, NULL FROM (
  SELECT CASE WHEN t.min_sat IS NULL AND t.n IS NULL THEN 'c no ticket' WHEN t.min_sat IS NULL THEN 'd ticket, no rating'
              WHEN t.min_sat <= 2 THEN 'a rated 1-2' ELSE 'b rated 3-5' END AS grp,
         (c.cancel_date IS NOT NULL AND substr(c.cancel_date,1,7) = strftime('%Y-%m', u.month || '-01', '+1 month')) AS cancels_next
  FROM product_usage u JOIN customers c USING (customer_id)
  LEFT JOIN (SELECT customer_id, substr(opened_date,1,7) AS month, COUNT(*) AS n, MIN(satisfaction) AS min_sat
             FROM support_tickets GROUP BY 1, 2) t USING (customer_id, month)
  WHERE u.month <> substr(c.signup_date,1,7) AND (c.cancel_date IS NULL OR u.month < substr(c.cancel_date,1,7)) AND u.month <= '2026-06'
) GROUP BY grp
ORDER BY 1, 2;
