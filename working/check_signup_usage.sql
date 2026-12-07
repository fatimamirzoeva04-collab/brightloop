SELECT
  COUNT(*) AS customers_before_apr2026,
  SUM(u.customer_id IS NULL) AS no_usage_row_in_signup_month,
  SUM(u.reports_created IS NULL OR u.reports_created = '') AS null_reports,
  SUM(c.cancel_date IS NULL) AS cancel_null,
  SUM(c.cancel_date = '') AS cancel_empty,
  MIN(c.signup_date) AS first_signup, MAX(c.signup_date) AS last_signup,
  typeof(c.signup_date) AS signup_type, typeof(u.reports_created) AS reports_type,
  SUM(c.cancel_date < c.signup_date) AS cancel_before_signup,
  (SELECT COUNT(*) FROM (SELECT customer_id, month FROM product_usage GROUP BY 1,2 HAVING COUNT(*) > 1)) AS dup_usage_rows,
  (SELECT group_concat(DISTINCT plan) FROM customers) AS plans
FROM customers c
LEFT JOIN product_usage u
  ON u.customer_id = c.customer_id AND u.month = substr(c.signup_date, 1, 7)
WHERE c.signup_date < '2026-04-01';
