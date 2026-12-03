# Sewing Pattern Library

BYU MBA databases final project: a PostgreSQL database on Supabase (Part A) and a web app on
GitHub Pages that reads and writes it (Part B).

**Graders: start with [GRADER_NOTES.md](GRADER_NOTES.md)** for the app URL, test logins and where each requirement lives.

| Path | What it is |
|---|---|
| `sewing_patterns.sql` | Part A: builds the `sewing` schema, sample data, indexes and report views |
| `app_setup.sql` | Part B: auth schema `app`, user roles, row-level security, grants, storage buckets and policies |
| `app_verify.sql` | Acts as a logged-out visitor, the viewer and the owner, and shows PASS/FAIL for each access check |
| `generator/` | Python that writes `sewing_patterns.sql` from the transcribed pattern data |
| `sewing_patterns.drawio.pdf` | The ER diagram |
| `web/` | The web app: Vite + React + TypeScript + supabase-js, deployed by `.github/workflows/deploy.yml` |

Run the app locally: `cd web && npm install && npm run dev`.
