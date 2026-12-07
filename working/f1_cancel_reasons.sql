SELECT c.cancel_reason,                                                          -- The reason the customer picked when cancelling
       COUNT(*) AS cancelled,                                                    -- How many customers gave that reason
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS pct_of_cancels,     -- That count as a share of all cancellations
       SUM(c.plan = 'Starter') AS starter,                                       -- How many of them were on Starter
       SUM(NOT EXISTS (SELECT 1 FROM product_usage u                             -- How many never had an integration connected...
                       WHERE u.customer_id = c.customer_id                       -- ...in any of their usage rows...
                         AND u.integrations_connected > 0)) AS never_integrated, -- ...i.e. zero integrations the whole time
       SUM(EXISTS (SELECT 1 FROM support_tickets t                               -- How many opened at least one ticket...
                   WHERE t.customer_id = c.customer_id                           -- ...belonging to this customer...
                     AND t.category = 'integrations')) AS had_integration_ticket -- ...about connecting other tools
FROM customers c                                                                 -- Read from the customer list
WHERE c.cancel_date IS NOT NULL                                                  -- Only customers who cancelled
GROUP BY c.cancel_reason                                                         -- One row per cancel reason
ORDER BY cancelled DESC;                                                         -- Biggest reason first
