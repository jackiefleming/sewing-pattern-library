# Grader notes: Sewing Pattern Library (Part B)

## App URL

**https://jackiefleming.github.io/sewing-pattern-library/**

Source: https://github.com/jackiefleming/sewing-pattern-library (the app is in `web/`).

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

| Requirement | Where to look in the app | How it's built |
|---|---|---|
| **1. Logins and user types** | The login page appears first. The header shows your email and role badge. Sign in as each user and compare: the viewer has no Dashboard link, no "Add note" button, no Edit/Delete links, and no private notes. Typing `#/dashboard` as the viewer sends you back to the library. | Supabase Auth plus the `app` schema (`app.user_role`, `app.is_owner()`). The RLS policies are in `app_setup.sql`, and `app_verify.sql` proves them. The UI reads the role from `app.user_role`. |
| **2. Quality view** | **All patterns** (the home page): a retail-style grid with one card per view (26 cards). The left filter rail has: my measurements (bust/waist/hip, which shows "Your size" and the yardage for that size), fabric on hand (yards slider and fabric width), category, fabric structure, sleeve type, inseam range (bottoms), difficulty and designer. It also has applied-filter chips, a result count and four sorts. Click a card for that view's page: gallery, details, fabric requirements, yardage table, finished measurements and size chart (your size highlighted), other views, and notes. | `web/src/pages/CatalogPage.tsx`, `web/src/filtering.ts`, `web/src/logic.ts` (size matching: the smallest size whose body measurements are all at least yours), `web/src/pages/ViewPage.tsx` |
| **3. Form** | As the owner, open any view and click **Add note**, or **Edit** on a note. Fields: title (required, up to 100 characters), note text (required), which view it's about (or the whole pattern), a Private checkbox, and photos with captions. It validates inline, shows a saving state and a success toast, and asks for confirmation before a delete. iPhone HEIC photos are converted to JPEG before upload. | `web/src/pages/NoteForm.tsx` writes `sewing.pattern_note` and `sewing.note_image`, and uploads to the private `note-images` bucket. A trigger sets `updated_at` on edit. |
| **4. Dashboard** | As the owner, click **Dashboard** in the header. Tiles show patterns, views, sizes, designers and notes (with the private count). Bar charts show patterns by category, main-fabric structure, designer and difficulty, each with a Table toggle. A size-range chart shows each pattern's body hip range, and a list shows recently edited notes. | `web/src/pages/Dashboard.tsx` |

Notes in the sample data start with "Sample note:". Four of them are private, so the owner sees more
notes than the viewer.
