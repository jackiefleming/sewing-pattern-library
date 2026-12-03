-- =====================================================================
-- Sewing Pattern Library  |  RLS check (run after app_setup.sql)
--
-- Pretends to be each kind of visitor in turn (logged out, the viewer
-- test login, the owner test login) and tries reads and writes through
-- the same roles and policies the web app uses. Every write is undone,
-- so nothing changes. The result grid shows what each persona got next
-- to what it should get, with PASS or FAIL per row.
-- =====================================================================

DROP TABLE IF EXISTS pg_temp.rls_check;
CREATE TEMP TABLE rls_check (
    seq      int,
    persona  text,
    check_   text,
    expected text,
    got      text
);

DO $$
DECLARE
    v_owner  uuid := (SELECT id FROM auth.users WHERE email = 'owner@sewing-test.dev');
    v_viewer uuid := (SELECT id FROM auth.users WHERE email = 'viewer@sewing-test.dev');
    -- expected counts, read as the database owner before switching role
    n_pat   text := (SELECT count(*)::text FROM sewing.pattern);
    n_view  text := (SELECT count(*)::text FROM sewing.view);
    n_note  text := (SELECT count(*)::text FROM sewing.pattern_note);
    n_pub   text := (SELECT count(*)::text FROM sewing.pattern_note WHERE NOT is_private);
    n_priv  text := (SELECT count(*)::text FROM sewing.pattern_note WHERE is_private);
    n_img   text := (SELECT count(*)::text FROM sewing.note_image);
    n_img_p text := (SELECT count(*)::text FROM sewing.note_image ni
                     JOIN sewing.pattern_note pn USING (pattern_note_id) WHERE NOT pn.is_private);
    persona record;
    chk     record;
    got     text;
    n       bigint;
    seq     int := 0;
    results rls_check[] := '{}';
BEGIN
    IF v_owner IS NULL OR v_viewer IS NULL THEN
        RAISE EXCEPTION 'Create owner@sewing-test.dev and viewer@sewing-test.dev in Authentication first';
    END IF;

    FOR persona IN
        SELECT * FROM (VALUES (1, 'anon (logged out)', NULL::uuid),
                              (2, 'viewer', v_viewer),
                              (3, 'owner',  v_owner)) p(ord, name, uid)
        ORDER BY ord
    LOOP
        FOR chk IN
            SELECT * FROM (VALUES
              -- check name, SQL, is_write, expected for anon / viewer / owner
              (1,  'read patterns',          'SELECT count(*)::text FROM sewing.pattern',                 false, 'blocked', n_pat,     n_pat),
              (2,  'read views',             'SELECT count(*)::text FROM sewing.view',                    false, 'blocked', n_view,    n_view),
              (3,  'read pattern_catalog',   'SELECT count(*)::text FROM sewing.pattern_catalog',         false, 'blocked', n_pat,     n_pat),
              (4,  'read notes',             'SELECT count(*)::text FROM sewing.pattern_note',            false, 'blocked', n_pub,     n_note),
              (5,  'read private notes',     'SELECT count(*)::text FROM sewing.pattern_note WHERE is_private', false, 'blocked', '0', n_priv),
              (6,  'read note images',       'SELECT count(*)::text FROM sewing.note_image',              false, 'blocked', n_img_p,   n_img),
              (7,  'my role',                'SELECT coalesce(app.my_role(), ''none'')',                  false, 'blocked', 'viewer',  'owner'),
              (8,  'add a note',             'INSERT INTO sewing.pattern_note (pattern_id, title, body) SELECT min(pattern_id), ''RLS test'', ''x'' FROM sewing.pattern',
                                                                                                          true,  'blocked', 'blocked', '1'),
              (9,  'edit private notes',     'UPDATE sewing.pattern_note SET title = title || ''!'' WHERE is_private',
                                                                                                          true,  'blocked', '0',       n_priv),
              (10, 'delete all notes',       'DELETE FROM sewing.pattern_note',                           true,  'blocked', '0',       n_note),
              (11, 'add a note image',       'INSERT INTO sewing.note_image (pattern_note_id, storage_path, sort_order) SELECT min(pattern_note_id), ''note-images/test.png'', 99 FROM sewing.pattern_note',
                                                                                                          true,  'blocked', 'blocked', '1'),
              (12, 'edit a pattern',         'UPDATE sewing.pattern SET designer = designer',             true,  'blocked', 'blocked', 'blocked'),
              (13, 'read other users'' roles','SELECT count(*)::text FROM app.user_role WHERE user_id <> auth.uid()',
                                                                                                          false, 'blocked', '0',       '0')
            ) c(ord, name, qry, is_write, exp_anon, exp_viewer, exp_owner)
            ORDER BY ord
        LOOP
            -- become this persona for the next statement only
            PERFORM set_config('request.jwt.claims',
                CASE WHEN persona.uid IS NULL THEN '{"role":"anon"}'
                     ELSE json_build_object('sub', persona.uid, 'role', 'authenticated')::text END, true);
            PERFORM set_config('role', CASE WHEN persona.uid IS NULL THEN 'anon' ELSE 'authenticated' END, true);

            BEGIN
                IF chk.is_write THEN
                    EXECUTE chk.qry;
                    GET DIAGNOSTICS n = ROW_COUNT;
                    got := n::text;
                    RAISE EXCEPTION 'undo' USING ERRCODE = 'UNDO0';   -- roll the write back
                ELSE
                    EXECUTE chk.qry INTO got;
                END IF;
            EXCEPTION
                WHEN SQLSTATE 'UNDO0' THEN NULL;           -- write was allowed, now undone
                WHEN OTHERS THEN got := 'blocked';         -- permission or RLS error
            END;

            PERFORM set_config('role', 'none', true);      -- back to the database owner
            seq := seq + 1;
            results := results || ROW(seq, persona.name, chk.name,
                CASE persona.ord WHEN 1 THEN chk.exp_anon WHEN 2 THEN chk.exp_viewer ELSE chk.exp_owner END,
                got)::rls_check;
        END LOOP;
    END LOOP;

    INSERT INTO rls_check SELECT * FROM unnest(results);
END;
$$;

SELECT persona, check_ AS "check", expected, got,
       CASE WHEN expected = got THEN 'PASS' ELSE 'FAIL' END AS result
FROM rls_check
ORDER BY seq;
