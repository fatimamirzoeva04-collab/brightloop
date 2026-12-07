SELECT CASE WHEN c.cancel_reason = 'Missing integrations'                         -- Split integration tickets by what happened to the customer:
            THEN 'later cancelled: Missing integrations'                         -- ...customers who later left over integrations
            WHEN c.cancel_date IS NULL THEN 'still a customer'                   -- ...customers who stayed
            ELSE 'cancelled for another reason' END AS customer_outcome,         -- ...customers who left for something else
       COUNT(*) AS tickets,                                                      -- How many integration tickets in the group
       COUNT(t.satisfaction) AS rated_tickets,                                   -- How many of those got a satisfaction rating
       ROUND(AVG(t.satisfaction), 2) AS avg_satisfaction,                        -- Average rating, 1 (bad) to 5 (great), blanks left out
       SUM(t.satisfaction <= 2) AS rated_1_or_2,                                 -- How many ratings were 1 or 2
       ROUND(AVG(julianday(t.resolved_date) - julianday(t.opened_date)), 1)      -- Average days from opening to closing...
         AS avg_days_to_resolve                                                  -- ...for tickets that were closed
FROM support_tickets t                                                           -- Read from support tickets
JOIN customers c ON c.customer_id = t.customer_id                                -- Attach each ticket's customer
WHERE t.category = 'integrations'                                                -- Only tickets about connecting other tools
GROUP BY customer_outcome                                                        -- One row per outcome group
ORDER BY tickets DESC;                                                           -- Largest group first
