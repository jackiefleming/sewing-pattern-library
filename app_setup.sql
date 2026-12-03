-- =====================================================================
-- Sewing Pattern Library  |  Part B app setup (auth, roles, RLS, storage)
--
-- Run AFTER sewing_patterns.sql. That script drops the sewing schema
-- with CASCADE, which also removes every grant, RLS policy and trigger
-- on sewing tables, so re-run this file after every rebuild.
--
-- Safe to run repeatedly: every object is created with IF NOT EXISTS /
-- OR REPLACE, or dropped and recreated.
--
-- What it builds:
--   1. Schema "app" (kept apart from the domain tables) with
--      app.user_role and the helpers app.my_role() / app.is_owner().
--   2. A trigger that gives every new auth user the 'viewer' role.
--   3. Grants and row-level security on every sewing table.
--   4. security_invoker on the two report views so they obey RLS.
--   5. An updated_at trigger on sewing.pattern_note.
--   6. Storage buckets "view-images" (public) and "note-images"
--      (private) with their access policies.
--   7. The owner role for the owner test login, once that user exists.
-- =====================================================================

SET client_min_messages TO warning;

-- ---------------------------------------------------------------------
-- 1. Auth schema: roles live here, not in the sewing domain schema
-- ---------------------------------------------------------------------
CREATE SCHEMA IF NOT EXISTS app;

CREATE TABLE IF NOT EXISTS app.user_role (
    user_id    uuid PRIMARY KEY REFERENCES auth.users (id) ON DELETE CASCADE,
    role       text NOT NULL DEFAULT 'viewer' CHECK (role IN ('owner', 'viewer')),
    created_at timestamptz NOT NULL DEFAULT now()
);

-- Role of the logged-in user (NULL when logged out or no role row).
-- SECURITY DEFINER so policies can call it without reading user_role
-- through RLS; search_path is pinned so it cannot be hijacked.
CREATE OR REPLACE FUNCTION app.my_role()
RETURNS text
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = ''
AS $$
    SELECT ur.role FROM app.user_role ur WHERE ur.user_id = auth.uid();
$$;

CREATE OR REPLACE FUNCTION app.is_owner()
RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = ''
AS $$
    SELECT coalesce(app.my_role() = 'owner', false);
$$;

-- True for any logged-in user who has a role row (owner or viewer).
CREATE OR REPLACE FUNCTION app.has_role()
RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = ''
AS $$
    SELECT app.my_role() IS NOT NULL;
$$;

ALTER TABLE app.user_role ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS user_role_read_own ON app.user_role;
CREATE POLICY user_role_read_own ON app.user_role
    FOR SELECT TO authenticated
    USING (user_id = auth.uid());

REVOKE ALL ON SCHEMA app FROM PUBLIC, anon;
REVOKE ALL ON ALL TABLES IN SCHEMA app FROM PUBLIC, anon, authenticated;
REVOKE ALL ON ALL FUNCTIONS IN SCHEMA app FROM PUBLIC, anon;
GRANT USAGE ON SCHEMA app TO authenticated;
GRANT SELECT ON app.user_role TO authenticated;          -- own row only (RLS)
GRANT EXECUTE ON FUNCTION app.my_role(), app.is_owner(), app.has_role() TO authenticated;

-- ---------------------------------------------------------------------
-- 2. New sign-ups get the viewer role automatically
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION app.handle_new_user()
RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
    INSERT INTO app.user_role (user_id, role)
    VALUES (NEW.id, 'viewer')
    ON CONFLICT (user_id) DO NOTHING;
    RETURN NEW;
END;
$$;
REVOKE ALL ON FUNCTION app.handle_new_user() FROM PUBLIC, anon, authenticated;

DROP TRIGGER IF EXISTS on_auth_user_created_app_role ON auth.users;
CREATE TRIGGER on_auth_user_created_app_role
    AFTER INSERT ON auth.users
    FOR EACH ROW EXECUTE FUNCTION app.handle_new_user();

-- Backfill any auth users created before the trigger existed.
INSERT INTO app.user_role (user_id, role)
SELECT id, 'viewer' FROM auth.users
ON CONFLICT (user_id) DO NOTHING;

-- ---------------------------------------------------------------------
-- 3. Grants on the sewing schema
--    Everyone logged in can read; only the two note tables take writes.
--    anon (logged-out visitors) gets nothing.
-- ---------------------------------------------------------------------
REVOKE ALL ON SCHEMA sewing FROM PUBLIC, anon;
REVOKE ALL ON ALL TABLES IN SCHEMA sewing FROM PUBLIC, anon, authenticated;
REVOKE ALL ON ALL SEQUENCES IN SCHEMA sewing FROM PUBLIC, anon, authenticated;

GRANT USAGE  ON SCHEMA sewing TO authenticated;
GRANT SELECT ON ALL TABLES IN SCHEMA sewing TO authenticated;   -- tables and views
GRANT INSERT, UPDATE, DELETE ON sewing.pattern_note, sewing.note_image TO authenticated;
GRANT USAGE ON ALL SEQUENCES IN SCHEMA sewing TO authenticated;

-- ---------------------------------------------------------------------
-- 3b. Row-level security on every sewing table
-- ---------------------------------------------------------------------
-- Reference tables: read-only for any user with a role.
DO $$
DECLARE
    t text;
BEGIN
    FOREACH t IN ARRAY ARRAY[
        'category', 'format', 'fabric_structure', 'fabric_type', 'fiber',
        'pattern', 'pattern_format', 'size', 'view', 'pattern_size_view',
        'view_image', 'fabric_requirement', 'recommended_fabric', 'fabric_qty_needed'
    ] LOOP
        EXECUTE format('ALTER TABLE sewing.%I ENABLE ROW LEVEL SECURITY', t);
        EXECUTE format('DROP POLICY IF EXISTS read_for_users ON sewing.%I', t);
        EXECUTE format(
            'CREATE POLICY read_for_users ON sewing.%I FOR SELECT TO authenticated USING (app.has_role())', t);
    END LOOP;
END;
$$;

-- pattern_note: owner sees and changes everything; viewers read public notes.
ALTER TABLE sewing.pattern_note ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS note_read        ON sewing.pattern_note;
DROP POLICY IF EXISTS note_owner_write ON sewing.pattern_note;
DROP POLICY IF EXISTS note_owner_edit  ON sewing.pattern_note;
DROP POLICY IF EXISTS note_owner_drop  ON sewing.pattern_note;

CREATE POLICY note_read ON sewing.pattern_note
    FOR SELECT TO authenticated
    USING (app.is_owner() OR (app.has_role() AND is_private = false));
CREATE POLICY note_owner_write ON sewing.pattern_note
    FOR INSERT TO authenticated
    WITH CHECK (app.is_owner());
CREATE POLICY note_owner_edit ON sewing.pattern_note
    FOR UPDATE TO authenticated
    USING (app.is_owner()) WITH CHECK (app.is_owner());
CREATE POLICY note_owner_drop ON sewing.pattern_note
    FOR DELETE TO authenticated
    USING (app.is_owner());

-- note_image: readable only when its note is readable (the subquery runs
-- under pattern_note's own RLS); writes for the owner only.
ALTER TABLE sewing.note_image ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS note_image_read        ON sewing.note_image;
DROP POLICY IF EXISTS note_image_owner_write ON sewing.note_image;
DROP POLICY IF EXISTS note_image_owner_edit  ON sewing.note_image;
DROP POLICY IF EXISTS note_image_owner_drop  ON sewing.note_image;

CREATE POLICY note_image_read ON sewing.note_image
    FOR SELECT TO authenticated
    USING (EXISTS (SELECT 1 FROM sewing.pattern_note n
                   WHERE n.pattern_note_id = note_image.pattern_note_id));
CREATE POLICY note_image_owner_write ON sewing.note_image
    FOR INSERT TO authenticated
    WITH CHECK (app.is_owner());
CREATE POLICY note_image_owner_edit ON sewing.note_image
    FOR UPDATE TO authenticated
    USING (app.is_owner()) WITH CHECK (app.is_owner());
CREATE POLICY note_image_owner_drop ON sewing.note_image
    FOR DELETE TO authenticated
    USING (app.is_owner());

-- ---------------------------------------------------------------------
-- 4. Report views run with the caller's rights, so RLS applies to them
-- ---------------------------------------------------------------------
ALTER VIEW sewing.pattern_catalog   SET (security_invoker = true);
ALTER VIEW sewing.size_view_yardage SET (security_invoker = true);

-- ---------------------------------------------------------------------
-- 5. Keep pattern_note.updated_at current on every edit
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION app.touch_updated_at()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = ''
AS $$
BEGIN
    NEW.updated_at := now();
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS pattern_note_touch_updated_at ON sewing.pattern_note;
CREATE TRIGGER pattern_note_touch_updated_at
    BEFORE UPDATE ON sewing.pattern_note
    FOR EACH ROW EXECUTE FUNCTION app.touch_updated_at();

-- ---------------------------------------------------------------------
-- 6. Storage buckets and policies
--    storage_path in the sewing tables is '<bucket>/<object name>'.
-- ---------------------------------------------------------------------
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES
    ('view-images', 'view-images', true,  5242880,  ARRAY['image/png', 'image/jpeg', 'image/webp']),
    ('note-images', 'note-images', false, 10485760, ARRAY['image/png', 'image/jpeg', 'image/webp', 'image/heic'])
ON CONFLICT (id) DO UPDATE
    SET public             = EXCLUDED.public,
        file_size_limit    = EXCLUDED.file_size_limit,
        allowed_mime_types = EXCLUDED.allowed_mime_types;

-- view-images is public, so the line drawings load by public URL with no
-- read policy. Nobody writes to it from the app (it is loaded with the
-- service-role key, which bypasses RLS).

-- note-images is private: the owner manages it; viewers can read only
-- files attached to a non-private note. Served with signed URLs.
DROP POLICY IF EXISTS sewing_note_images_read         ON storage.objects;
DROP POLICY IF EXISTS sewing_note_images_owner_insert ON storage.objects;
DROP POLICY IF EXISTS sewing_note_images_owner_update ON storage.objects;
DROP POLICY IF EXISTS sewing_note_images_owner_delete ON storage.objects;

CREATE POLICY sewing_note_images_read ON storage.objects
    FOR SELECT TO authenticated
    USING (
        bucket_id = 'note-images'
        AND (
            app.is_owner()
            OR EXISTS (
                SELECT 1
                FROM sewing.note_image ni
                JOIN sewing.pattern_note pn ON pn.pattern_note_id = ni.pattern_note_id
                WHERE ni.storage_path = 'note-images/' || storage.objects.name
                  AND pn.is_private = false
            )
        )
    );
CREATE POLICY sewing_note_images_owner_insert ON storage.objects
    FOR INSERT TO authenticated
    WITH CHECK (bucket_id = 'note-images' AND app.is_owner());
CREATE POLICY sewing_note_images_owner_update ON storage.objects
    FOR UPDATE TO authenticated
    USING (bucket_id = 'note-images' AND app.is_owner())
    WITH CHECK (bucket_id = 'note-images' AND app.is_owner());
CREATE POLICY sewing_note_images_owner_delete ON storage.objects
    FOR DELETE TO authenticated
    USING (bucket_id = 'note-images' AND app.is_owner());

-- ---------------------------------------------------------------------
-- 7. Owner role for the owner test login (no-op until the user exists;
--    the viewer test login gets 'viewer' from the trigger above)
-- ---------------------------------------------------------------------
INSERT INTO app.user_role (user_id, role)
SELECT id, 'owner' FROM auth.users WHERE email = 'owner@sewing-test.dev'
ON CONFLICT (user_id) DO UPDATE SET role = 'owner';

-- Quick check: users and roles
SELECT u.email, r.role
FROM auth.users u
LEFT JOIN app.user_role r ON r.user_id = u.id
ORDER BY u.email;
