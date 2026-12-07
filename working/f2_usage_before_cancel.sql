WITH seats_by_month AS (                                                         -- Seats each customer was billed for, per month
  SELECT customer_id, month, MAX(seats) AS seats                                 -- MAX collapses the duplicate March 2026 rows to one
  FROM monthly_billing                                                           -- Read from billing
  GROUP BY customer_id, month                                                    -- One row per customer-month
),                                                                               -- End of seats list
usage_months AS (                                                                -- One row per full month of usage
  SELECT u.customer_id,                                                          -- The customer
         1.0 * u.active_users / s.seats AS active_share,                         -- Share of their seats that logged in that month
         u.logins,                                                               -- Total logins that month
         u.reports_created,                                                      -- Reports built that month
         c.cancel_date,                                                          -- When they cancelled (NULL if they stayed)
         (CAST(substr(c.cancel_date, 1, 4) AS INT) * 12                          -- Cancel month as a count of months...
          + CAST(substr(c.cancel_date, 6, 2) AS INT))                            -- ...(year x 12 + month)...
         - (CAST(substr(u.month, 1, 4) AS INT) * 12                              -- ...minus this usage month as a count of months...
          + CAST(substr(u.month, 6, 2) AS INT)) AS months_before_cancel          -- ...= how many months before the cancel month this is
  FROM product_usage u                                                           -- Read from usage
  JOIN customers c ON c.customer_id = u.customer_id                              -- Attach the customer's signup and cancel dates
  JOIN seats_by_month s ON s.customer_id = u.customer_id AND s.month = u.month   -- Attach that month's billed seats
  WHERE u.month <> substr(c.signup_date, 1, 7)                                   -- Skip the signup month, which is only a partial month
)                                                                                -- End of usage list
SELECT 'cancellers, ' || months_before_cancel || ' month(s) before cancel month' -- Label: how far before cancelling
         AS which_months,                                                        -- ...as the row name
       COUNT(*) AS customer_months,                                              -- How many customer-months are averaged
       ROUND(100 * AVG(active_share), 1) AS avg_pct_seats_active,                -- Average share of seats that logged in
       ROUND(AVG(logins), 1) AS avg_logins,                                      -- Average logins
       ROUND(AVG(reports_created), 1) AS avg_reports                             -- Average reports built
FROM usage_months                                                                -- Read from the usage list
WHERE months_before_cancel BETWEEN 1 AND 4                                       -- The 4 full months before the cancel month
GROUP BY months_before_cancel                                                    -- One row per distance from cancelling
UNION ALL                                                                        -- Then add a comparison row
SELECT 'customers who never cancelled, all full months',                         -- Label for the baseline
       COUNT(*),                                                                 -- How many customer-months are averaged
       ROUND(100 * AVG(active_share), 1),                                        -- Their average share of seats active
       ROUND(AVG(logins), 1),                                                    -- Their average logins
       ROUND(AVG(reports_created), 1)                                            -- Their average reports built
FROM usage_months                                                                -- Read from the usage list
WHERE cancel_date IS NULL                                                        -- Only customers who are still customers
ORDER BY which_months DESC;                                                      -- Stayers first, then 4 -> 1 months before
