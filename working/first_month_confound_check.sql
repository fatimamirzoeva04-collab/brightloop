-- Side check: do the two groups differ in signup day-of-month (less time to build) or signup month (less time to cancel)?
SELECT CASE WHEN u.reports_created >= 1 THEN 'Built 1+ reports' ELSE 'Built none' END AS grp,
       COUNT(*) AS customers,
       ROUND(AVG(CAST(substr(c.signup_date, 9, 2) AS INTEGER)), 1) AS avg_signup_day_of_month,
       SUM(CAST(substr(c.signup_date, 9, 2) AS INTEGER) >= 25) AS signed_up_25th_or_later,
       ROUND(AVG(julianday('2026-07-31') - julianday(c.signup_date)), 0) AS avg_days_observed
FROM customers c
JOIN product_usage u ON u.customer_id = c.customer_id AND u.month = substr(c.signup_date, 1, 7)
WHERE c.signup_date < '2026-04-01'
GROUP BY grp;
