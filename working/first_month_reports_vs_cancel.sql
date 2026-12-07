WITH first_month AS (                                                  -- Build a temporary list with one row per customer
  SELECT c.customer_id,                                                -- The customer's ID
         c.plan,                                                       -- Their plan: Starter, Growth or Premium
         c.cancel_date,                                                -- When they cancelled (NULL if they're still a customer)
         u.reports_created                                             -- How many reports they built in their signup month
  FROM customers c                                                     -- Start from the customer list
  JOIN product_usage u                                                 -- Attach their monthly usage rows
    ON u.customer_id = c.customer_id                                   -- ...matching on the same customer
   AND u.month = substr(c.signup_date, 1, 7)                           -- ...but only the usage row for the month they signed up (YYYY-MM)
  WHERE c.signup_date < '2026-04-01'                                   -- Keep only customers who signed up before April 2026
)                                                                      -- End of the temporary list
SELECT plan,                                                           -- One group of rows per plan
       CASE WHEN reports_created >= 1                                  -- If they built at least one report in their first month...
            THEN 'Built 1+ reports'                                    -- ...label them as builders
            ELSE 'Built none' END AS first_month_group,                -- ...otherwise label them as non-builders
       COUNT(*) AS customers,                                          -- How many customers are in this plan-and-group
       SUM(cancel_date IS NOT NULL) AS cancelled,                      -- How many of them have a cancel date
       ROUND(100.0 * SUM(cancel_date IS NOT NULL) / COUNT(*), 1)       -- Cancelled divided by customers, as a percentage
         AS pct_cancelled                                              -- ...rounded to one decimal place
FROM first_month                                                       -- Read from the temporary list above
GROUP BY plan, first_month_group                                       -- Count separately for each plan and group
ORDER BY CASE plan WHEN 'Starter' THEN 1                               -- Sort plans from cheapest...
                   WHEN 'Growth' THEN 2                                -- ...through the middle plan...
                   ELSE 3 END,                                         -- ...to Premium last
         first_month_group;                                            -- Within each plan, show "Built 1+" before "Built none"
