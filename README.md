# Brightloop data project

A course project (NYU) built on data from **Brightloop**, a made-up software company that sells a monthly reporting tool to small and mid-sized businesses. The company, the people and every number are fictional. The data covers 1 August 2025 to 31 July 2026.

**Live dashboard:** https://fatimamirzoeva04-collab.github.io/brightloop/

The dashboard is a dark 1920×1080 TV-wall screen for the office. It rotates every 12 seconds through four sections: customers and cash by month, July churn by plan, who stays after the first month, and support topics ranked by satisfaction. On a phone it stacks into one column. Keys: ←/→ switch sections, space pauses, f goes full screen.

## Folders

| Folder | What's in it |
|---|---|
| `sources/` | The original course data, never changed: four CSVs, the same data as a SQLite database, the course README with the data dictionary, and an example TV-wall image. |
| `working/` | Every query and script: the SQL behind each answer and the dashboard, a PowerShell helper that runs SQL through Windows' built-in SQLite, the dashboard build script and a local preview server. |
| `outputs/dashboard/` | The finished dashboard: `index.html` with its numbers embedded, `tokens.css`, and the Archivo and Martian Mono fonts (OFL). It needs no database or internet connection. |

`CLAUDE.md` (and its copy `AGENTS.md`) describes the data, its known issues and the folder rules in detail.

## How the numbers are counted

- Cash collected = `amount_paid`. Failed and refunded charges count as $0.
- March 2026 billing has 14 duplicate charges; each customer-month is counted once (see `working/billing_dupe_rows.sql`).
- Every percentage is shown with its count, such as "3.1% (52 of 1,651)".

## Rebuild the dashboard numbers (Windows, nothing to install)

```powershell
Copy-Item sources\brightloop.db working\brightloop.db   # only if working\brightloop.db is missing
powershell -NoProfile -ExecutionPolicy Bypass -File working\build_dashboard.ps1
```

This runs `working/dashboard_data.sql` and pastes the results into `outputs/dashboard/index.html`. Push to `main` and GitHub Pages republishes the site.

To preview locally: `powershell -NoProfile -ExecutionPolicy Bypass -File working\serve.ps1`, then open http://localhost:8765/dashboard/.
