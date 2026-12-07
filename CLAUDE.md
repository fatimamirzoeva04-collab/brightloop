# Brightloop data project

## What this project is

Brightloop is a made-up software company for an NYU course (Class 3). Small and mid-sized businesses pay a monthly subscription for its reporting tool. Jordan Lee runs strategy, operations and analytics and reports to Sam Okafor, the general manager. In August 2025 Jordan started talks with Northwind, a supply-chain company, about connecting the two products. The company, the people and every number are fictional.

The data covers **August 1, 2025 through July 31, 2026**. Nothing after July 31, 2026 is in it.

What gets built from it:
1. A dashboard for Brightloop's office TV, with every number calculated from this data.
2. A website that hosts the dashboard, so anyone with the link can open it.
3. A data bot that connects to the database, answers questions with SQL, and shows the query it ran.

The numbers have to be right. Before you report a number, check how it was counted, and give the denominator ("out of how many?") for every percentage.

## Folder rules

| Folder | What goes there | Rule |
|---|---|---|
| `sources/` | The original data files and their README | **Read-only. Never edit, overwrite, rename, move or delete anything here.** The files carry the Windows read-only flag. Don't remove it. Open `brightloop.db` read-only (e.g. `file:sources/brightloop.db?mode=ro`). |
| `working/` | Scripts, notebooks, scratch queries, cleaned or derived copies of the data, intermediate files | Anything goes. If you need a changed version of a source file, copy it here first and change the copy. |
| `outputs/` | Finished deliverables: the dashboard, the website, charts, reports, answers to share | Only finished, shareable work. It should be possible to rebuild each output from `sources/` plus code in `working/`. |

## Working database

Use `working/brightloop.db` for queries. It is a byte-for-byte copy of `sources/brightloop.db`, because Python isn't installed on this computer, so it couldn't be built from the CSVs. Its tables are `customers`, `monthly_billing`, `product_usage` and `support_tickets`, with the same column names as the CSVs, and the row counts match the README. There is no `sqlite3` command-line tool either. Without installing anything, queries can run from PowerShell through Windows' built-in `C:\Windows\System32\winsqlite3.dll`.

## TV-wall dashboard (`outputs/dashboard/`)

- `outputs/dashboard/` is self-contained for upload: `index.html` (numbers embedded as JSON, no database needed), `tokens.css` (built from `../DESIGN.md`, plus dark "wall" tokens) and `fonts/` (Archivo and Martian Mono, Latin woff2 from Google Fonts, OFL).
- The numbers come from `working/dashboard_data.sql`. To refresh them, run `powershell -NoProfile -ExecutionPolicy Bypass -File working\build_dashboard.ps1`, which pastes the JSON into the page's `<script id="dash-data">` block.
- To preview locally, run `working/serve.ps1` (serves `outputs/` at http://localhost:8765/dashboard/). `?section=N&pause` pins a section. On the page: ←/→ switch sections, space pauses, f or double-click goes full screen.
- Rules the page follows: each billing customer-month is counted once, every percentage shows its count, and the data date is shown in the header.

## The data files (`sources/`)

All four tables connect through `customer_id`. Every billing row, usage row and ticket belongs to a customer in `customers.csv`. The full data dictionary is in [sources/README.md](sources/README.md).

| File | One row is | Rows |
|---|---|---|
| `customers.csv` | one customer | 2,329 |
| `monthly_billing.csv` | one monthly charge to a customer | 13,342 |
| `product_usage.csv` | one customer's activity in one month | 13,328 |
| `support_tickets.csv` | one support request a customer opened | 2,565 |
| `brightloop.db` | the four CSVs loaded into a SQLite database, one table each | 4 tables |
| `tv-wall-example.png` | a TV-wall dashboard from another made-up company, to show the target look | 1 image |
| `README.md` | the course's description of the data and its data dictionary | — |

### customers.csv
- `customer_id` (like `BL-10001`), `signup_date` (the day they started paying)
- `plan`: Starter, Growth or Premium. `monthly_price`: the list price **per account, not per seat** (Starter $29, Growth $79, Premium $199)
- `seats`: how many people at the customer can log in
- `acquisition_channel`: Organic search, Paid ads, Referral, Events or Outbound sales
- `cancel_date` / `cancel_reason`: blank means they're still a customer

### monthly_billing.csv
One charge for every calendar month someone is a customer, including the signup month (charged on signup day) and the cancel month (they keep access until it ends). Charges are not prorated.
- `billing_id` (like `INV-000001`), `customer_id`, `month` (`YYYY-MM`), `plan`, `seats`, `list_price`
- `discount`: dollars off. Customers from Events get 20% off their first 3 months. Growth and Premium customers from Outbound sales get a 10% negotiated discount.
- `mrr` = `list_price` − `discount`: what the customer was supposed to pay
- `amount_paid`: what Brightloop actually kept. It equals `mrr` when the charge went through and is 0 when it didn't.
- `status`: `paid`, `failed` (card declined, nothing collected) or `refunded` (charged, then the money was given back)
- Revenue that was billed (`mrr`) and cash that was collected (`amount_paid`) are different numbers. Say which one you're using.
- **Known data issue: duplicate March 2026 charges.** The README says one charge per customer per month, but 14 customers have two identical `2026-03` rows (INV-006768 to INV-006781 duplicate earlier March rows). Every other month is clean. Count each customer-month once, for example by keeping the lowest `billing_id`. Deduplicated March figures: 1,287 charges, $107,377.40 billed, $105,413.20 collected. The raw figures ($109,203.40 billed, $107,239.20 collected) are overstated by $1,826. See `working/billing_dupe_rows.sql`.

### product_usage.csv
- `customer_id`, `month` (`YYYY-MM`)
- `active_users`: seats that logged in at least once that month
- `logins`: total logins that month. `reports_created`: reports built that month (the product's main use)
- `integrations_connected`: tools connected at the **end** of the month (a point-in-time count, not new connections that month)
- `last_login_date`: blank if nobody logged in
- Signup and cancel months are partial months. Account for that when comparing usage.

### support_tickets.csv
- `ticket_id` (like `TKT-00001`), `customer_id`, `opened_date`
- `category`: `billing`, `integrations`, `onboarding`, `bug` or `how-to`
- `priority`: `low`, `medium`, `high` or `urgent`
- `resolved_date`: blank means the ticket was still open on July 31, 2026
- `satisfaction`: 1 (bad) to 5 (great). It's blank if the ticket is open or the customer didn't answer the survey, so leave blanks out of averages and report how many ratings the average is based on.
