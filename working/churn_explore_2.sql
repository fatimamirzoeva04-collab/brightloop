-- Early-warning test: for every full customer-month (not the signup month, not the cancel month),
-- does a signal in that month predict cancelling in the NEXT month?
WITH months AS (
  SELECT u.customer_id, u.month, u.active_users, u.logins, u.reports_created, u.integrations_connected,
         c.seats, c.plan,
         strftime('%Y-%m', u.month || '-01', '+1 month') AS next_month,
         c.cancel_date
  FROM product_usage u
  JOIN customers c ON c.customer_id = u.customer_id
  WHERE u.month <> substr(c.signup_date, 1, 7)                                  -- skip partial signup month
    AND (c.cancel_date IS NULL OR u.month < substr(c.cancel_date, 1, 7))        -- skip cancel month and anything after
    AND u.month <= '2026-06'                                                    -- need a next month to observe
),
bill AS (SELECT customer_id, month, MAX(status = 'failed') AS failed, MAX(status = 'refunded') AS refunded
         FROM monthly_billing GROUP BY customer_id, month),                    -- one row per customer-month (removes March dupes)
tix AS (SELECT customer_id, substr(opened_date, 1, 7) AS month, COUNT(*) AS n,
               MAX(category = 'integrations') AS integ, MAX(category = 'billing') AS billing_t, MAX(category = 'bug') AS bug,
               MIN(satisfaction) AS min_sat, MAX(resolved_date IS NULL) AS any_open
        FROM support_tickets GROUP BY 1, 2),
panel AS (
  SELECT m.*, COALESCE(b.failed, 0) AS failed, COALESCE(b.refunded, 0) AS refunded,
         COALESCE(t.n, 0) AS tickets, COALESCE(t.integ, 0) AS integ_ticket, COALESCE(t.billing_t, 0) AS billing_ticket,
         COALESCE(t.bug, 0) AS bug_ticket, t.min_sat,
         (m.cancel_date IS NOT NULL AND substr(m.cancel_date, 1, 7) = m.next_month) AS cancels_next
  FROM months m
  LEFT JOIN bill b ON b.customer_id = m.customer_id AND b.month = m.month
  LEFT JOIN tix t ON t.customer_id = m.customer_id AND t.month = m.month
)
SELECT 'all months' AS signal, 'all' AS value, COUNT(*) AS cust_months, SUM(cancels_next) AS cancelled_next, ROUND(100.0*AVG(cancels_next),1) AS pct FROM panel
UNION ALL SELECT 'reports_created = 0', reports_created = 0, COUNT(*), SUM(cancels_next), ROUND(100.0*AVG(cancels_next),1) FROM panel GROUP BY 2
UNION ALL SELECT 'active share of seats', CASE WHEN 1.0*active_users/seats < 0.25 THEN 'a <25%' WHEN 1.0*active_users/seats < 0.5 THEN 'b 25-49%' ELSE 'c 50%+' END, COUNT(*), SUM(cancels_next), ROUND(100.0*AVG(cancels_next),1) FROM panel GROUP BY 2
UNION ALL SELECT 'logins = 0', logins = 0, COUNT(*), SUM(cancels_next), ROUND(100.0*AVG(cancels_next),1) FROM panel GROUP BY 2
UNION ALL SELECT 'integrations', MIN(integrations_connected, 2), COUNT(*), SUM(cancels_next), ROUND(100.0*AVG(cancels_next),1) FROM panel GROUP BY 2
UNION ALL SELECT 'failed charge', failed, COUNT(*), SUM(cancels_next), ROUND(100.0*AVG(cancels_next),1) FROM panel GROUP BY 2
UNION ALL SELECT 'refunded charge', refunded, COUNT(*), SUM(cancels_next), ROUND(100.0*AVG(cancels_next),1) FROM panel GROUP BY 2
UNION ALL SELECT 'any ticket', tickets > 0, COUNT(*), SUM(cancels_next), ROUND(100.0*AVG(cancels_next),1) FROM panel GROUP BY 2
UNION ALL SELECT 'integrations ticket', integ_ticket, COUNT(*), SUM(cancels_next), ROUND(100.0*AVG(cancels_next),1) FROM panel GROUP BY 2
UNION ALL SELECT 'billing ticket', billing_ticket, COUNT(*), SUM(cancels_next), ROUND(100.0*AVG(cancels_next),1) FROM panel GROUP BY 2
UNION ALL SELECT 'bug ticket', bug_ticket, COUNT(*), SUM(cancels_next), ROUND(100.0*AVG(cancels_next),1) FROM panel GROUP BY 2
UNION ALL SELECT 'lowest satisfaction', COALESCE(CASE WHEN min_sat <= 2 THEN '1-2' ELSE '3-5' END, 'no rating'), COUNT(*), SUM(cancels_next), ROUND(100.0*AVG(cancels_next),1) FROM panel GROUP BY 2
UNION ALL SELECT 'plan', plan, COUNT(*), SUM(cancels_next), ROUND(100.0*AVG(cancels_next),1) FROM panel GROUP BY 2;
