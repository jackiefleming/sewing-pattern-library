# Grader notes: Sewing Pattern Library (Part B)

> Draft: the app URL and the requirement map are filled in once the web app is deployed.

## App URL

_TBD (GitHub Pages)_

## Test logins

| User type | Email | Password |
|---|---|---|
| Owner | `owner@sewing-test.dev` | `1234owner` |
| Viewer | `viewer@sewing-test.dev` | `1234viewer` |

## What each user type can do

| | Owner | Viewer |
|---|---|---|
| Browse, filter and open pattern views | Yes | Yes |
| See public notes and their photos | Yes | Yes (read-only) |
| See private notes | Yes | No |
| Add, edit, delete notes and photos | Yes | No |
| Dashboard | Yes | No |

Logged-out visitors see only the login page; the database gives the `anon` role no access to
the `sewing` schema at all.

These rules are enforced in the database, not only in the interface:

- Roles live in their own schema, `app` (`app.user_role`, linked to Supabase's `auth.users`),
  separate from the domain tables in `sewing`. New sign-ups get the `viewer` role by trigger.
- Every `sewing` table has row-level security. Viewers' queries on `pattern_note` return only
  non-private rows; `note_image` rows follow their note. Only the owner can write to the two note tables;
  no one can write to the other tables through the app.
- The report views `pattern_catalog` and `size_view_yardage` run with `security_invoker`, so RLS applies.
- Storage: `view-images` is a public bucket (line drawings). `note-images` is private: the owner manages it,
  and viewers can read only files attached to a non-private note (signed URLs).

## How to rebuild the database

In the Supabase SQL editor, run in this order:

1. `sewing_patterns.sql`: the Part A domain schema and data. It drops the `sewing` schema with
   `CASCADE`, which also removes the app's grants and policies, so always follow it with step 2.
2. `app_setup.sql`: auth schema, roles, RLS, grants, storage buckets and policies. Safe to re-run.
   On a brand-new project, first create the two test users (Authentication → Users), expose the `sewing`
   and `app` schemas (Project Settings → Data API), and upload the 30 line-drawing PNGs to the
   `view-images` bucket. The drawings are the designers' artwork, so they're kept out of this public repo.
3. Optional: `app_verify.sql` acts as a logged-out visitor, the viewer and the owner, tries reads and
   writes, rolls every write back, and shows PASS/FAIL for each check.

## Where each Part B requirement lives

_TBD_
