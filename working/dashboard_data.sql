-- All numbers for outputs/dashboard/index.html, returned as one JSON object.
-- Run with working/build_dashboard.ps1, which pastes the result into the page.
-- Rules: each billing customer-month counted once (March 2026 has 14 duplicate charges);
--        "customers at month end" = signed up on/before the last day and not cancelled by then.
WITH RECURSIVE
months(month) AS (                                                     -- The 12 months in the data
  SELECT '2025-08'
  UNION ALL
  SELECT strftime('%Y-%m', month || '-01', '+1 month') FROM months WHERE month < '2026-07'
),
mb AS (                                                                -- Month start and end dates
  SELECT month, month || '-01' AS d0, date(month || '-01', '+1 month', '-1 day') AS d1 FROM months
),
plans(plan, ord) AS (VALUES ('Starter', 1), ('Growth', 2), ('Premium', 3)),
bill AS (                                                              -- Billing, one row per customer-month (lowest billing_id kept)
  SELECT * FROM (
    SELECT b.*, ROW_NUMBER() OVER (PARTITION BY customer_id, month ORDER BY billing_id) AS rn
    FROM monthly_billing b
  ) WHERE rn = 1
),
monthly AS (                                                           -- Customers and cash by month
  SELECT mb.month,
    (SELECT COUNT(*) FROM customers c
      WHERE c.signup_date <= mb.d1 AND (c.cancel_date IS NULL OR c.cancel_date > mb.d1)) AS customers_end,
    (SELECT COUNT(*) FROM customers c WHERE substr(c.signup_date, 1, 7) = mb.month) AS signups,
    (SELECT COUNT(*) FROM customers c WHERE substr(c.cancel_date, 1, 7) = mb.month) AS cancels,
    (SELECT COUNT(*) FROM bill b WHERE b.month = mb.month) AS charges,
    (SELECT SUM(b.status = 'paid') FROM bill b WHERE b.month = mb.month) AS charges_paid,
    (SELECT SUM(b.status = 'failed') FROM bill b WHERE b.month = mb.month) AS charges_failed,
    (SELECT SUM(b.status = 'refunded') FROM bill b WHERE b.month = mb.month) AS charges_refunded,
    (SELECT ROUND(SUM(b.mrr), 2) FROM bill b WHERE b.month = mb.month) AS billed,
    (SELECT ROUND(SUM(b.amount_paid), 2) FROM bill b WHERE b.month = mb.month) AS cash,
    (SELECT ROUND(SUM(b.amount_paid), 2) FROM bill b WHERE b.month = mb.month AND b.plan = 'Starter') AS cash_starter,
    (SELECT ROUND(SUM(b.amount_paid), 2) FROM bill b WHERE b.month = mb.month AND b.plan = 'Growth') AS cash_growth,
    (SELECT ROUND(SUM(b.amount_paid), 2) FROM bill b WHERE b.month = mb.month AND b.plan = 'Premium') AS cash_premium,
    (SELECT COUNT(*) FROM customers c WHERE c.plan = 'Starter' AND c.signup_date <= mb.d1 AND (c.cancel_date IS NULL OR c.cancel_date > mb.d1)) AS cust_starter,
    (SELECT COUNT(*) FROM customers c WHERE c.plan = 'Growth'  AND c.signup_date <= mb.d1 AND (c.cancel_date IS NULL OR c.cancel_date > mb.d1)) AS cust_growth,
    (SELECT COUNT(*) FROM customers c WHERE c.plan = 'Premium' AND c.signup_date <= mb.d1 AND (c.cancel_date IS NULL OR c.cancel_date > mb.d1)) AS cust_premium
  FROM mb
),
churn AS (                                                             -- Monthly churn: customers at the start of the month who cancelled during it
  SELECT mb.month, p.plan, p.ord,
    COUNT(c.customer_id) AS start_customers,
    COALESCE(SUM(c.cancel_date BETWEEN mb.d0 AND mb.d1), 0) AS cancelled
  FROM mb CROSS JOIN (SELECT plan, ord FROM plans UNION ALL SELECT 'All', 0) p
  LEFT JOIN customers c
    ON (p.plan = 'All' OR c.plan = p.plan)
   AND c.signup_date < mb.d0
   AND (c.cancel_date IS NULL OR c.cancel_date >= mb.d0)
  GROUP BY mb.month, p.plan
),
july_reasons AS (                                                      -- Why July's churned customers left (same base as the churn rate)
  SELECT c.cancel_reason AS reason, COUNT(*) AS n,
         SUM(c.plan = 'Starter') AS starter, SUM(c.plan = 'Growth') AS growth, SUM(c.plan = 'Premium') AS premium
  FROM customers c
  WHERE c.signup_date < '2026-07-01' AND c.cancel_date BETWEEN '2026-07-01' AND '2026-07-31'
  GROUP BY c.cancel_reason
),
cohort AS (                                                            -- Customers who signed up before April 2026, with their signup-month usage
  SELECT c.customer_id, c.plan, c.cancel_date IS NOT NULL AS cancelled,
         u.reports_created >= 1 AS built_report,
         u.integrations_connected >= 1 AS has_integration
  FROM customers c
  JOIN product_usage u ON u.customer_id = c.customer_id AND u.month = substr(c.signup_date, 1, 7)
  WHERE c.signup_date < '2026-04-01'
),
stays AS (
  SELECT p.plan, p.ord,
    SUM(k.built_report = 1) AS rep_yes_n,      SUM(k.built_report = 1 AND k.cancelled) AS rep_yes_cancel,
    SUM(k.built_report = 0) AS rep_no_n,       SUM(k.built_report = 0 AND k.cancelled) AS rep_no_cancel,
    SUM(k.has_integration = 1) AS int_yes_n,   SUM(k.has_integration = 1 AND k.cancelled) AS int_yes_cancel,
    SUM(k.has_integration = 0) AS int_no_n,    SUM(k.has_integration = 0 AND k.cancelled) AS int_no_cancel
  FROM (SELECT plan, ord FROM plans UNION ALL SELECT 'All', 0) p
  JOIN cohort k ON (p.plan = 'All' OR k.plan = p.plan)
  GROUP BY p.plan
),
tix AS (                                                               -- Support topics
  SELECT category,
    COUNT(*) AS tickets,
    COUNT(satisfaction) AS rated,
    ROUND(AVG(satisfaction), 2) AS avg_sat,
    SUM(satisfaction <= 2) AS low,
    SUM(satisfaction >= 4) AS high,
    SUM(resolved_date IS NULL) AS still_open,
    ROUND(AVG(julianday(resolved_date) - julianday(opened_date)), 1) AS avg_days
  FROM support_tickets GROUP BY category
),
tix_monthly AS (                                                       -- Average satisfaction by topic and month (for trend lines)
  SELECT t.category, mb.month,
    COUNT(s.satisfaction) AS rated,
    ROUND(AVG(s.satisfaction), 2) AS avg_sat,
    COUNT(s.ticket_id) AS tickets
  FROM (SELECT DISTINCT category FROM support_tickets) t
  CROSS JOIN mb
  LEFT JOIN support_tickets s ON s.category = t.category AND substr(s.opened_date, 1, 7) = mb.month
  GROUP BY t.category, mb.month
)
SELECT json_object(
  'data_through', (SELECT MAX(d1) FROM mb),
  'billing_dupes_removed', (SELECT COUNT(*) FROM monthly_billing) - (SELECT COUNT(*) FROM bill),
  'billing_dupe_cash', ROUND((SELECT SUM(amount_paid) FROM monthly_billing) - (SELECT SUM(amount_paid) FROM bill), 2),
  'monthly', (SELECT json_group_array(json_object(
      'month', month, 'customers_end', customers_end, 'signups', signups, 'cancels', cancels,
      'charges', charges, 'charges_paid', charges_paid, 'charges_failed', charges_failed, 'charges_refunded', charges_refunded,
      'billed', billed, 'cash', cash,
      'cash_by_plan', json_object('Starter', cash_starter, 'Growth', cash_growth, 'Premium', cash_premium),
      'customers_by_plan', json_object('Starter', cust_starter, 'Growth', cust_growth, 'Premium', cust_premium)))
    FROM (SELECT * FROM monthly ORDER BY month)),
  'churn', (SELECT json_group_array(json_object('month', month, 'plan', plan, 'start', start_customers, 'cancelled', cancelled))
    FROM (SELECT * FROM churn ORDER BY ord, month)),
  'july_signup_and_cancel', (SELECT COUNT(*) FROM customers WHERE signup_date >= '2026-07-01' AND cancel_date BETWEEN '2026-07-01' AND '2026-07-31'),
  'july_reasons', (SELECT json_group_array(json_object('reason', reason, 'n', n, 'Starter', starter, 'Growth', growth, 'Premium', premium))
    FROM (SELECT * FROM july_reasons ORDER BY n DESC, reason)),
  'stays', (SELECT json_group_array(json_object('plan', plan,
      'rep_yes_n', rep_yes_n, 'rep_yes_cancel', rep_yes_cancel, 'rep_no_n', rep_no_n, 'rep_no_cancel', rep_no_cancel,
      'int_yes_n', int_yes_n, 'int_yes_cancel', int_yes_cancel, 'int_no_n', int_no_n, 'int_no_cancel', int_no_cancel))
    FROM (SELECT * FROM stays ORDER BY ord)),
  'support', (SELECT json_group_array(json_object('category', category, 'tickets', tickets, 'rated', rated, 'avg_sat', avg_sat,
      'low', low, 'high', high, 'still_open', still_open, 'avg_days', avg_days,
      'trend', (SELECT json_group_array(json_object('month', m.month, 'rated', m.rated, 'avg_sat', m.avg_sat, 'tickets', m.tickets))
                FROM (SELECT * FROM tix_monthly m2 WHERE m2.category = t1.category ORDER BY m2.month) m)))
    FROM (SELECT * FROM tix ORDER BY avg_sat) t1),
  'support_all', (SELECT json_object('tickets', COUNT(*), 'rated', COUNT(satisfaction), 'avg_sat', ROUND(AVG(satisfaction), 2),
      'low', SUM(satisfaction <= 2), 'still_open', SUM(resolved_date IS NULL)) FROM support_tickets)
) AS data;
