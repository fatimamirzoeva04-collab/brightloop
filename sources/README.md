# Brightloop data · Class 3

Brightloop is a made-up software company. Small and mid-sized businesses pay a monthly subscription to use its reporting tool. You've met it before: Jordan Lee runs strategy, operations and analytics, and reports to Sam Okafor, the general manager. In August Jordan started talks with Northwind, a supply-chain company, about connecting the two products.

Everything here is fictional. The company, the people and every number were invented for this course.

The data covers August 1, 2025 through July 31, 2026. Nothing after July 31 is in these files.

## What you'll build with it

1. **A dashboard** for Brightloop's office TV, with every number calculated from this data.
2. **A website** that hosts the dashboard, so anyone with the link can open it.
3. **A data bot** that connects to the database, answers your questions with SQL, and shows you the query it ran.

All three depend on the numbers being right, so read the data dictionary below before you trust any answer.

## What's in this folder

| File | One row is | Rows |
|---|---|---|
| `customers.csv` | one customer (the same file you used in earlier classes, unchanged) | 2,329 |
| `monthly_billing.csv` | one monthly charge to a customer | 13,342 |
| `product_usage.csv` | one customer's activity in one month | 13,328 |
| `support_tickets.csv` | one support request a customer opened | 2,565 |
| `brightloop.db` | all four files, already loaded into a SQLite database | 4 tables |
| `tv-wall-example.png` | a picture of a TV-wall dashboard from another made-up company, to show the look you're aiming for | 1 image |

The four files connect through `customer_id`. Every billing row, usage row and ticket belongs to a customer in `customers.csv`. That's what lets you ask questions that cross files, like "what did customers who cancelled do in the month before they left?"

You don't need `brightloop.db` if your own setup builds a database from the CSVs. It's there in case yours won't, so you can still follow along.

## The data dictionary

### customers.csv

| Column | Meaning |
|---|---|
| `customer_id` | Brightloop's ID for the customer, like `BL-10001`. |
| `signup_date` | The day they started paying. |
| `plan` | Starter, Growth or Premium. |
| `monthly_price` | The list price for the whole account per month, in US dollars: Starter $29, Growth $79, Premium $199. It's per account, not per seat. |
| `seats` | How many people at the customer's company can log in. |
| `acquisition_channel` | How they found Brightloop: Organic search, Paid ads, Referral, Events or Outbound sales. |
| `cancel_date` | The day they cancelled. Blank means they're still a customer. |
| `cancel_reason` | The reason they picked when they cancelled. Blank if they haven't. |

### monthly_billing.csv

Brightloop charges each customer once for every calendar month they're a customer. That includes the month they sign up (charged on signup day) and the month they cancel (they keep access until that month ends). It doesn't prorate.

| Column | Meaning |
|---|---|
| `billing_id` | ID for the charge, like `INV-000001`. |
| `customer_id` | Who was charged. |
| `month` | The month the charge covers, written `YYYY-MM`. |
| `plan`, `seats` | The customer's plan and seats that month. |
| `list_price` | The plan's list price that month. |
| `discount` | Dollars taken off the list price. Customers from events got 20% off their first three months. Growth and Premium customers from outbound sales got a 10% negotiated discount. |
| `mrr` | Monthly recurring revenue for this charge: `list_price` minus `discount`. It's what the customer was supposed to pay. |
| `amount_paid` | What Brightloop actually kept. Same as `mrr` when the charge went through, 0 when it didn't. |
| `status` | `paid` (went through), `failed` (the card was declined, nothing collected), or `refunded` (charged, then the money was given back). |

### product_usage.csv

| Column | Meaning |
|---|---|
| `customer_id`, `month` | Whose activity, and which month (`YYYY-MM`). |
| `active_users` | How many of the customer's seats logged in at least once that month. |
| `logins` | Total logins across all their users that month. |
| `reports_created` | Reports the customer built that month. Building reports is the main thing Brightloop is for. |
| `integrations_connected` | How many other tools (accounting, e-commerce, spreadsheets and so on) the customer had connected to Brightloop at the end of the month. |
| `last_login_date` | The last day anyone at the customer logged in that month. Blank if nobody did. |

Signup and cancel months are partial: a customer who signed up on the 25th only had a week to use the product that month.

### support_tickets.csv

| Column | Meaning |
|---|---|
| `ticket_id` | ID for the ticket, like `TKT-00001`. |
| `customer_id` | Who opened it. |
| `opened_date` | The day it was opened. |
| `category` | `billing`, `integrations` (connecting other tools), `onboarding` (getting set up), `bug` (something broken) or `how-to` (a question about using the product). |
| `priority` | `low`, `medium`, `high` or `urgent`. |
| `resolved_date` | The day support closed it. Blank means it was still open on July 31. |
| `satisfaction` | The customer's rating of the help they got, 1 (bad) to 5 (great). Blank if the ticket is still open or the customer didn't answer the survey. |

## Five questions to start with

1. How many customers did Brightloop have at the end of each month, and how much money did it actually collect each month?
2. Which support topics come up most often, and which ones leave customers least happy?
3. What does a customer's first month look like? Does it tell you anything about who stays?
4. How has the number of connected integrations changed over the year, and is it different by plan?
5. Pick one customer who cancelled and tell their story using all four files. What happened in the months before they left?

Before you trust any answer, ask how it was counted. Ask "out of how many?" whenever you see a percentage.
