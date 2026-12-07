WITH seats_by_month AS (                                                         -- Seats each customer was billed for, per month
  SELECT customer_id, month, MAX(seats) AS seats                                 -- MAX collapses the duplicate March 2026 rows to one
  FROM monthly_billing GROUP BY customer_id, month                               -- One row per customer-month
),                                                                               -- End of seats list
panel AS (                                                                       -- Every full customer-month we can check a "next month" for
  SELECT 1.0 * u.active_users / s.seats < 0.5 AS under_half_active,              -- 1 if fewer than half their seats logged in this month
         c.cancel_date IS NOT NULL                                               -- 1 if they cancelled...
           AND substr(c.cancel_date, 1, 7)                                       -- ...and the cancel month...
             = strftime('%Y-%m', u.month || '-01', '+1 month') AS cancels_next   -- ...is the month right after this one
  FROM product_usage u                                                           -- Read from usage
  JOIN customers c ON c.customer_id = u.customer_id                              -- Attach signup and cancel dates
  JOIN seats_by_month s ON s.customer_id = u.customer_id AND s.month = u.month   -- Attach that month's billed seats
  WHERE u.month <> substr(c.signup_date, 1, 7)                                   -- Skip the partial signup month
    AND (c.cancel_date IS NULL OR u.month < substr(c.cancel_date, 1, 7))         -- Skip the partial cancel month
    AND u.month <= '2026-06'                                                     -- July has no "next month" in the data
)                                                                                -- End of panel
SELECT CASE under_half_active WHEN 1 THEN 'under 50% of seats active'            -- Label the warning months...
            ELSE '50%+ of seats active' END AS this_month,                       -- ...and the healthy months
       COUNT(*) AS customer_months,                                              -- How many customer-months in the group
       SUM(cancels_next) AS cancelled_next_month,                                -- How many were followed by a cancellation
       ROUND(100.0 * AVG(cancels_next), 1) AS pct_cancelled_next_month           -- Cancelled next month / customer-months, as a %
FROM panel                                                                       -- Read from the panel
GROUP BY under_half_active                                                       -- One row per group
ORDER BY under_half_active DESC;                                                 -- Warning group first
