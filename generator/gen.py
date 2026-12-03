import sys
from data import P

def q(v):
    if v is None:
        return 'NULL'
    if isinstance(v, bool):
        return 'TRUE' if v else 'FALSE'
    if isinstance(v, (list, tuple)):
        return 'ARRAY[' + ', '.join(q(x) for x in v) + ']'
    if isinstance(v, (int, float)):
        return ('%.3f' % v).rstrip('0').rstrip('.')
    return "'" + str(v).replace("'", "''") + "'"

def values(rows, indent='  '):
    return ',\n'.join(indent + '(' + ','.join(q(x) for x in r) + ')' for r in rows)

out = []
w = out.append

DDL = r"""
-- =====================================================================
-- Sewing Pattern Library  |  PostgreSQL / Supabase build script
-- Builds the "sewing" schema, loads sample data transcribed from 12
-- pattern instruction PDFs, then creates indexes and report views.
-- Safe to run repeatedly: the schema is dropped and rebuilt each time.
--
-- Units: body and finished measurements are in inches; yardage is
-- stored in both yards and meters; fabric_width is in inches.
-- Patterns whose instructions name no print format have no format rows.
-- Small lookup tables (format, category, fabric_structure) hold fewer
-- than 10 rows because only these real values exist in the data.
-- =====================================================================

SET client_min_messages TO warning;   -- hide the cascade notices on re-run
DROP SCHEMA IF EXISTS sewing CASCADE;
CREATE SCHEMA sewing;
SET search_path TO sewing, public;

-- ---------------------------------------------------------------------
-- Lookup tables
-- ---------------------------------------------------------------------
CREATE TABLE category (
    category_id   INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    description   VARCHAR(50) NOT NULL UNIQUE
);

CREATE TABLE format (
    format_id     INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    type          VARCHAR(50) NOT NULL UNIQUE
);

CREATE TABLE fabric_structure (
    fabric_structure_id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name                VARCHAR(30) NOT NULL UNIQUE
);

CREATE TABLE fabric_type (
    fabric_type_id      INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    fabric_structure_id INT NOT NULL REFERENCES fabric_structure (fabric_structure_id),
    name                VARCHAR(50) NOT NULL UNIQUE
);

CREATE TABLE fiber (
    fiber_id      INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name          VARCHAR(50) NOT NULL UNIQUE
);

-- ---------------------------------------------------------------------
-- Pattern and its formats
-- ---------------------------------------------------------------------
CREATE TABLE pattern (
    pattern_id        INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    category_id       INT NOT NULL REFERENCES category (category_id),
    name              VARCHAR(100) NOT NULL UNIQUE,
    designer          VARCHAR(100) NOT NULL,
    difficulty_level  VARCHAR(20)
        CHECK (difficulty_level IN ('Beginner', 'Advanced Beginner', 'Intermediate', 'Advanced')),
    garment_type      VARCHAR(60),
    raw_fabric_text   TEXT
);

-- Association class between pattern and format (no extra attributes)
CREATE TABLE pattern_format (
    pattern_id  INT NOT NULL REFERENCES pattern (pattern_id) ON DELETE CASCADE,
    format_id   INT NOT NULL REFERENCES format (format_id),
    PRIMARY KEY (pattern_id, format_id)
);

-- ---------------------------------------------------------------------
-- Sizes, views and the size/view pairing (finished measurements)
-- ---------------------------------------------------------------------
CREATE TABLE size (
    size_id     INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    pattern_id  INT NOT NULL REFERENCES pattern (pattern_id) ON DELETE CASCADE,
    size_name   VARCHAR(60) NOT NULL UNIQUE,      -- includes the pattern name
    high_bust   NUMERIC(6,3) CHECK (high_bust > 0),
    bust        NUMERIC(6,3) CHECK (bust > 0),
    waist       NUMERIC(6,3) CHECK (waist > 0),
    hip         NUMERIC(6,3) CHECK (hip > 0)
);

CREATE TABLE view (
    view_id       INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    pattern_id    INT NOT NULL REFERENCES pattern (pattern_id) ON DELETE CASCADE,
    name          VARCHAR(100) NOT NULL UNIQUE,   -- includes the pattern name
    pant_cut      VARCHAR(40),
    sleeve_type   VARCHAR(20)
        CHECK (sleeve_type IN ('Sleeveless', 'Short', 'Elbow', 'Three-quarter', 'Long')),
    neckline      VARCHAR(60),
    closure_type  VARCHAR(60),
    pockets       VARCHAR(60),
    description   TEXT,                           -- how this view differs from the others
    UNIQUE (view_id, pattern_id)                  -- lets pattern_note check view/pattern match
);

-- Association class between size and view
CREATE TABLE pattern_size_view (
    pattern_size_view_id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    size_id           INT NOT NULL REFERENCES size (size_id) ON DELETE CASCADE,
    view_id           INT NOT NULL REFERENCES view (view_id) ON DELETE CASCADE,
    bust              NUMERIC(6,3),
    waist             NUMERIC(6,3),
    hip               NUMERIC(6,3),
    length            NUMERIC(6,3),
    inseam            NUMERIC(6,3),
    front_rise        NUMERIC(6,3),
    back_rise         NUMERIC(6,3),
    thigh             NUMERIC(6,3),
    leg_opening       NUMERIC(6,3),
    shoulder          NUMERIC(6,3),
    sleeve_length     NUMERIC(6,3),               -- finished length in inches
    bicep             NUMERIC(6,3),
    hem_circumference NUMERIC(6,3),
    UNIQUE (size_id, view_id)
);

CREATE TABLE view_image (
    view_image_id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    view_id       INT NOT NULL REFERENCES view (view_id) ON DELETE CASCADE,
    storage_path  VARCHAR(255) NOT NULL,          -- Supabase Storage path
    image_type    VARCHAR(20) NOT NULL
        CHECK (image_type IN ('line drawing', 'photo', 'detail')),
    sort_order    SMALLINT NOT NULL DEFAULT 1 CHECK (sort_order > 0),
    UNIQUE (view_id, sort_order)
);

-- ---------------------------------------------------------------------
-- Owner notes on a pattern, optionally tagged to one of its views
-- ---------------------------------------------------------------------
CREATE TABLE pattern_note (
    pattern_note_id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    pattern_id      INT NOT NULL REFERENCES pattern (pattern_id) ON DELETE CASCADE,
    view_id         INT,                          -- optional view tag
    title           VARCHAR(100) NOT NULL,
    body            TEXT NOT NULL,
    is_private      BOOLEAN NOT NULL DEFAULT FALSE,   -- private notes are hidden from viewers
    created_at      TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT now(),
    -- a tagged view must belong to the same pattern
    FOREIGN KEY (view_id, pattern_id) REFERENCES view (view_id, pattern_id) ON DELETE SET NULL (view_id)
);

CREATE TABLE note_image (
    note_image_id   INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    pattern_note_id INT NOT NULL REFERENCES pattern_note (pattern_note_id) ON DELETE CASCADE,
    storage_path    VARCHAR(255) NOT NULL,        -- Supabase Storage path
    caption         VARCHAR(200),
    sort_order      SMALLINT NOT NULL DEFAULT 1 CHECK (sort_order > 0),
    UNIQUE (pattern_note_id, sort_order)
);

-- ---------------------------------------------------------------------
-- Fabric requirements, recommended fabrics and yardage
-- ---------------------------------------------------------------------
CREATE TABLE fabric_requirement (
    fabric_requirement_id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    pattern_id            INT NOT NULL REFERENCES pattern (pattern_id) ON DELETE CASCADE,
    fabric_structure_id   INT NOT NULL REFERENCES fabric_structure (fabric_structure_id),
    role                  VARCHAR(40) NOT NULL,   -- main fabric, lining, interfacing...
    weight_cat_min        VARCHAR(10) CHECK (weight_cat_min IN ('light', 'medium', 'heavy')),
    weight_cat_max        VARCHAR(10) CHECK (weight_cat_max IN ('light', 'medium', 'heavy')),
    weight_oz_min         NUMERIC(4,1) CHECK (weight_oz_min > 0),
    weight_oz_max         NUMERIC(4,1) CHECK (weight_oz_max >= weight_oz_min),
    weight_unit           VARCHAR(10) CHECK (weight_unit IN ('oz/yd²', 'gsm')),
    stretch_required      BOOLEAN,
    min_stretch_perc      NUMERIC(4,1) CHECK (min_stretch_perc BETWEEN 0 AND 100),
    stretch_direction     VARCHAR(12)
        CHECK (stretch_direction IN ('crosswise', 'lengthwise', 'two-way', 'four-way')),
    non_stretch_required  BOOLEAN,
    extra_for_matching    BOOLEAN,
    notes                 TEXT,
    UNIQUE (pattern_id, role)
);

CREATE TABLE recommended_fabric (
    recommended_fabric_id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    fabric_requirement_id INT NOT NULL REFERENCES fabric_requirement (fabric_requirement_id) ON DELETE CASCADE,
    fabric_type_id        INT REFERENCES fabric_type (fabric_type_id),   -- optional
    fiber_id              INT REFERENCES fiber (fiber_id),               -- optional
    name                  VARCHAR(60) NOT NULL,
    UNIQUE (fabric_requirement_id, name)
);

CREATE TABLE fabric_qty_needed (
    fabric_qty_needed_id  INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    pattern_size_view_id  INT NOT NULL REFERENCES pattern_size_view (pattern_size_view_id) ON DELETE CASCADE,
    fabric_requirement_id INT NOT NULL REFERENCES fabric_requirement (fabric_requirement_id) ON DELETE CASCADE,
    fabric_width          NUMERIC(4,1) CHECK (fabric_width > 0),   -- inches; NULL when not width-specific
    yards_needed          NUMERIC(5,3) NOT NULL CHECK (yards_needed > 0),
    meters_needed         NUMERIC(5,3) CHECK (meters_needed > 0),
    UNIQUE NULLS NOT DISTINCT (pattern_size_view_id, fabric_requirement_id, fabric_width)
);
"""
w(DDL.strip('\n'))

# ---------------- lookup data
cats = sorted({p['category'] for p in P})
fmts = []
for p in P:
    for f in p['formats']:
        if f not in fmts:
            fmts.append(f)
structures = ['Woven', 'Knit', 'Stretch woven', 'Nonwoven']
ftypes = {  # name -> structure
    'lawn':'Woven','voile':'Woven','shirting':'Woven','double gauze':'Woven','challis':'Woven','crepe':'Woven','georgette':'Woven',
    'chiffon':'Woven','poplin':'Woven','twill':'Woven','denim':'Woven','canvas':'Woven','drill':'Woven','corduroy':'Woven',
    'flannel':'Woven','melton':'Woven','tweed':'Woven','velvet':'Woven','charmeuse':'Woven','crepe de chine':'Woven',
    'batiste':'Woven','seersucker':'Woven','chambray':'Woven','quilting cotton':'Woven','muslin':'Woven',
    'horsehair canvas':'Woven','weft interfacing':'Woven','pre-quilted':'Woven',
    'fleece':'Knit','French terry':'Knit','ponte':'Knit','double knit':'Knit','knit interfacing':'Knit',
    'fusible interfacing':'Nonwoven','batting':'Nonwoven'}
fibers = []
for p in P:
    for r in p['reqs']:
        for _, t, fb in r['recs']:
            assert t is None or t in ftypes, t
            if fb and fb not in fibers:
                fibers.append(fb)
for extra in ['Polyester', 'Bamboo', 'Spandex']:   # common fibers for future patterns
    if extra not in fibers:
        fibers.append(extra)

w('\n-- =====================================================================\n-- Sample data\n-- =====================================================================')
w('INSERT INTO category (description) VALUES\n' + values([(c,) for c in cats]) + ';')
w('INSERT INTO format (type) VALUES\n' + values([(f,) for f in fmts]) + ';')
w('INSERT INTO fabric_structure (name) VALUES\n' + values([(s,) for s in structures]) + ';')
w('INSERT INTO fabric_type (name, fabric_structure_id)\nSELECT d.name, fs.fabric_structure_id\nFROM (VALUES\n'
  + values(list(ftypes.items())) + '\n) AS d (name, structure)\nJOIN fabric_structure fs ON fs.name = d.structure;')
w('INSERT INTO fiber (name) VALUES\n' + values([(f,) for f in fibers]) + ';')

# ---------------- patterns
w('\n-- Patterns')
w('INSERT INTO pattern (name, designer, difficulty_level, garment_type, raw_fabric_text, category_id)\n'
  'SELECT d.name, d.designer, d.difficulty, d.garment_type, d.raw, c.category_id\nFROM (VALUES\n'
  + values([(p['name'], p['designer'], p['difficulty'], p['garment_type'], p['raw'], p['category']) for p in P])
  + '\n) AS d (name, designer, difficulty, garment_type, raw, category)\nJOIN category c ON c.description = d.category;')
w('INSERT INTO pattern_format (pattern_id, format_id)\nSELECT p.pattern_id, f.format_id\nFROM (VALUES\n'
  + values([(p['name'], f) for p in P for f in p['formats']])
  + '\n) AS d (pattern, format)\nJOIN pattern p ON p.name = d.pattern\nJOIN format f ON f.type = d.format;')

MEAS = ['bust','waist','hip','length','inseam','front_rise','back_rise','thigh','leg_opening','shoulder','sleeve_length','bicep','hem_circumference']
ATTRS = ['pant_cut','sleeve_type','neckline','closure_type','pockets','description']
counts = dict(psv=0, qty=0, img=0, rec=0)
qty_rows = []
RC = ['weight_cat_min','weight_cat_max','weight_oz_min','weight_oz_max','weight_unit','stretch_required',
      'min_stretch_perc','stretch_direction','non_stretch_required','extra_for_matching','notes']
CAST = {k: '::numeric' for k in ['weight_oz_min','weight_oz_max','min_stretch_perc']}
CAST.update({k: '::boolean' for k in ['stretch_required','non_stretch_required','extra_for_matching']})

# Child rows for all patterns are collected first and inserted in one statement
# per table; size and view names carry the pattern's short name.
sizes, views, imgs, reqs, recs = [], [], [], [], []
for p in P:
    for s_ in p['sizes']:
        sizes.append((p['short'], s_[0]) + tuple(s_[1:]))
    for c, label, a, ims in p['views']:
        vname = f"{p['short']} {label}"
        views.append((p['name'], vname) + tuple(a.get(k) for k in ATTRS))
        for i, (fn, t) in enumerate(ims, 1):
            imgs.append((vname, f"view-images/{fn}", t, i))
    for r in p['reqs']:
        reqs.append((p['name'], r['role'], r['structure']) + tuple(r.get(k) for k in RC))
        for n_, t, fb in r['recs']:
            recs.append((p['name'], r['role'], n_, t, fb))
counts['img'], counts['rec'] = len(imgs), len(recs)

w("-- Sizes: size_name = pattern short name + size label (e.g. 'Worship 16 JJ')\n"
  "WITH ps (short_name, pattern) AS (VALUES\n" + values([(p['short'], p['name']) for p in P]) + ")\n"
  "INSERT INTO size (pattern_id, size_name, high_bust, bust, waist, hip)\n"
  "SELECT p.pattern_id, d.short_name || ' ' || d.label, d.high_bust, d.bust, d.waist, d.hip\nFROM (VALUES\n"
  + values(sizes) + "\n) AS d (short_name, label, high_bust, bust, waist, hip)\n"
  "JOIN ps ON ps.short_name = d.short_name\nJOIN pattern p ON p.name = ps.pattern;")
w("INSERT INTO view (pattern_id, name, pant_cut, sleeve_type, neckline, closure_type, pockets, description)\n"
  "SELECT p.pattern_id, d.name, d.pant_cut, d.sleeve_type, d.neckline, d.closure_type, d.pockets, d.description\nFROM (VALUES\n"
  + values(views) + "\n) AS d (pattern, name, pant_cut, sleeve_type, neckline, closure_type, pockets, description)\nJOIN pattern p ON p.name = d.pattern;")
from data import NOTES
bykey = {p['key']: p for p in P}
nrows, irows = [], []
for k, code, title, body, priv, ims in NOTES:
    p = bykey[k]
    vname = None if code is None else f"{p['short']} " + [l for c, l, _, _ in p['views'] if c == code][0]
    nrows.append((p['name'], vname, title, body, priv))
    for i, path in enumerate(ims, 1):
        irows.append((title, path, 'Sample image', i))
w("-- Sample owner notes (labeled as samples); view_name NULL = whole pattern")
w("INSERT INTO pattern_note (pattern_id, view_id, title, body, is_private)\n"
  "SELECT p.pattern_id, v.view_id, d.title, d.body, d.is_private\nFROM (VALUES\n"
  + values(nrows) + "\n) AS d (pattern, view_name, title, body, is_private)\n"
  "JOIN pattern p ON p.name = d.pattern\nLEFT JOIN view v ON v.name = d.view_name;")
w("INSERT INTO note_image (pattern_note_id, storage_path, caption, sort_order)\n"
  "SELECT n.pattern_note_id, d.storage_path, d.caption, d.sort_order\nFROM (VALUES\n"
  + values(irows) + "\n) AS d (note_title, storage_path, caption, sort_order)\n"
  "JOIN pattern_note n ON n.title = d.note_title;")
w("INSERT INTO view_image (view_id, storage_path, image_type, sort_order)\nSELECT v.view_id, d.storage_path, d.image_type, d.sort_order\nFROM (VALUES\n"
  + values(imgs) + "\n) AS d (view_name, storage_path, image_type, sort_order)\nJOIN view v ON v.name = d.view_name;")
w(f"INSERT INTO fabric_requirement (pattern_id, fabric_structure_id, role, {', '.join(RC)})\n"
  f"SELECT p.pattern_id, fs.fabric_structure_id, d.role, {', '.join('d.' + k + CAST.get(k, '') for k in RC)}\nFROM (VALUES\n"
  + values(reqs) + f"\n) AS d (pattern, role, structure, {', '.join(RC)})\n"
  "JOIN pattern p ON p.name = d.pattern\nJOIN fabric_structure fs ON fs.name = d.structure;")
w("INSERT INTO recommended_fabric (fabric_requirement_id, name, fabric_type_id, fiber_id)\n"
  "SELECT fr.fabric_requirement_id, d.name, ft.fabric_type_id, fb.fiber_id\nFROM (VALUES\n"
  + values(recs) + "\n) AS d (pattern, role, name, fabric_type, fiber)\n"
  "JOIN pattern p ON p.name = d.pattern\nJOIN fabric_requirement fr ON fr.pattern_id = p.pattern_id AND fr.role = d.role\n"
  "LEFT JOIN fabric_type ft ON ft.name = d.fabric_type\nLEFT JOIN fiber fb ON fb.name = d.fiber;")

w("\n-- Finished measurements (pattern_size_view), by pattern. Every view of a pattern comes\n"
  "-- in every size. Measurements shared by all views are inserted once per size, then\n"
  "-- view-specific ones are set.")
for p in P:
    pre = q(p['short'] + ' ')
    vn = {code: f"{p['short']} {label}" for code, label, _, _ in p['views']}
    vlab = {c: label for c, label, _, _ in p['views']}
    labels = [s_[0] for s_ in p['sizes']]
    codes = [c for c, _, _, _ in p['views']]
    w(f"-- {p['name']}")
    for c in p['finished']:
        for m in p['finished'][c]:
            assert len(p['finished'][c][m]) == len(labels), (p['key'], c, m)
    colvals = {m: {c: tuple(p['finished'][c].get(m, [None] * len(labels))) for c in codes}
               for m in MEAS if any(m in f for f in p['finished'].values())}
    common = [m for m, d in colvals.items() if len(set(d.values())) == 1]
    specific = [m for m in colvals if m not in common]
    counts['psv'] += len(labels) * len(codes)
    rows = [(s_,) + tuple(colvals[m][codes[0]][i] for m in common) for i, s_ in enumerate(labels)]
    cl = ''.join(', ' + m for m in common)
    w(f"INSERT INTO pattern_size_view (size_id, view_id{cl})\n"
      f"SELECT s.size_id, v.view_id{''.join(', d.' + m + '::numeric' for m in common)}\nFROM (VALUES\n"
      + values(rows) + f"\n) AS d (size_label{cl})\n"
      f"JOIN pattern p ON p.name = {q(p['name'])}\n"
      f"JOIN size s ON s.pattern_id = p.pattern_id AND s.size_name = {pre} || d.size_label\n"
      "JOIN view v ON v.pattern_id = p.pattern_id;")
    for m in specific:
        groups = {}
        for c in codes:
            groups.setdefault(colvals[m][c], []).append(c)
        for vals, cs in groups.items():
            if all(x is None for x in vals):
                continue
            names = ', '.join(q(vn[c]) for c in cs)
            if len(set(vals)) == 1:
                w(f"UPDATE pattern_size_view psv SET {m} = {q(vals[0])} FROM view v\n"
                  f"WHERE v.view_id = psv.view_id AND v.name IN ({names});")
            else:
                w(f"UPDATE pattern_size_view psv SET {m} = d.val\nFROM unnest({q(labels)}::text[], {q(list(vals))}::numeric[]) AS d (size_label, val), size s, view v\n"
                  f"WHERE s.size_id = psv.size_id AND v.view_id = psv.view_id\n"
                  f"  AND s.size_name = {pre} || d.size_label AND v.name IN ({names});")
    roles = {r['role'] for r in p['reqs']}
    merged = {}
    for role, c, width, ys, ms in p['qty']:
        assert role in roles, role
        assert len(ys) == len(labels) == len(ms), (p['key'], role, c)
        i = 0
        while i < len(labels):
            j = i
            while j + 1 < len(labels) and (ys[j + 1], ms[j + 1]) == (ys[i], ms[i]):
                j += 1
            merged.setdefault((role, width, tuple(labels[i:j + 1]), ys[i], ms[i]), []).append(vlab[c])
            counts['qty'] += j - i + 1
            i = j + 1
    merged2 = {}
    for (role, width, sz, y, m), vs in merged.items():
        merged2.setdefault((tuple(vs), width, sz, y, m), []).append(role)
    for (vs, width, sz, y, m), rs in merged2.items():
        qty_rows.append((p['short'], '|'.join(vs), '|'.join(rs), width, '|'.join(sz), y, m))

w("\n-- Yardage. Each row lists '|'-separated views, roles and sizes that share the same\n"
  "-- amount; unnest() expands them into one fabric_qty_needed row per combination.")
w("INSERT INTO fabric_qty_needed (pattern_size_view_id, fabric_requirement_id, fabric_width, yards_needed, meters_needed)\n"
  "SELECT psv.pattern_size_view_id, fr.fabric_requirement_id, d.width::numeric, d.yards, d.meters\nFROM (VALUES\n"
  + values(qty_rows) + "\n) AS d (short_name, views, roles, width, sizes, yards, meters)\n"
  "CROSS JOIN LATERAL unnest(string_to_array(d.views, '|')) AS vl (view_label)\n"
  "CROSS JOIN LATERAL unnest(string_to_array(d.roles, '|')) AS rl (role)\n"
  "CROSS JOIN LATERAL unnest(string_to_array(d.sizes, '|')) AS sl (size_label)\n"
  "JOIN size s ON s.size_name = d.short_name || ' ' || sl.size_label\n"
  "JOIN view v ON v.pattern_id = s.pattern_id AND v.name = d.short_name || ' ' || vl.view_label\n"
  "JOIN pattern_size_view psv ON psv.size_id = s.size_id AND psv.view_id = v.view_id\n"
  "JOIN fabric_requirement fr ON fr.pattern_id = s.pattern_id AND fr.role = rl.role;")

TAIL = r"""
-- =====================================================================
-- Indexes on foreign keys and commonly filtered columns
-- (UNIQUE constraints already index size_name, view name, and the
--  leading column of each composite unique key.)
-- =====================================================================
CREATE INDEX idx_pattern_category      ON pattern (category_id);
CREATE INDEX idx_pattern_designer      ON pattern (designer);
CREATE INDEX idx_pattern_difficulty    ON pattern (difficulty_level);
CREATE INDEX idx_pattern_garment_type  ON pattern (garment_type);
CREATE INDEX idx_pattern_format_format ON pattern_format (format_id);
CREATE INDEX idx_size_pattern          ON size (pattern_id);
CREATE INDEX idx_size_hip              ON size (hip);
CREATE INDEX idx_size_bust             ON size (bust);
CREATE INDEX idx_view_pattern          ON view (pattern_id);
CREATE INDEX idx_view_pant_cut         ON view (pant_cut);
CREATE INDEX idx_view_closure_type     ON view (closure_type);
CREATE INDEX idx_psv_view              ON pattern_size_view (view_id);
CREATE INDEX idx_psv_inseam            ON pattern_size_view (inseam);
CREATE INDEX idx_psv_front_rise        ON pattern_size_view (front_rise);
CREATE INDEX idx_view_image_view       ON view_image (view_id);
CREATE INDEX idx_view_sleeve_type      ON view (sleeve_type);
CREATE INDEX idx_note_pattern          ON pattern_note (pattern_id);
CREATE INDEX idx_note_view             ON pattern_note (view_id);
CREATE INDEX idx_note_private          ON pattern_note (is_private);
CREATE INDEX idx_note_image_note       ON note_image (pattern_note_id);
CREATE INDEX idx_fabric_type_structure ON fabric_type (fabric_structure_id);
CREATE INDEX idx_fabreq_structure      ON fabric_requirement (fabric_structure_id);
CREATE INDEX idx_fabreq_role           ON fabric_requirement (role);
CREATE INDEX idx_recfab_type           ON recommended_fabric (fabric_type_id);
CREATE INDEX idx_recfab_fiber          ON recommended_fabric (fiber_id);
CREATE INDEX idx_qty_requirement       ON fabric_qty_needed (fabric_requirement_id);
CREATE INDEX idx_qty_yards             ON fabric_qty_needed (yards_needed);

-- =====================================================================
-- Report view: pattern catalog (one row per pattern)
-- Category, designer, formats, size range, view count, main-fabric
-- yardage range, fabric structures and recommended fabrics.
-- Each aggregate is computed in its own subquery so the joins do not
-- multiply rows.
-- =====================================================================
CREATE VIEW pattern_catalog AS
WITH fmt AS (
    SELECT pf.pattern_id, string_agg(f.type, ', ' ORDER BY f.type) AS formats
    FROM pattern_format pf JOIN format f ON f.format_id = pf.format_id
    GROUP BY pf.pattern_id
), sz AS (
    SELECT pattern_id,
           COUNT(*) AS size_count,
           (array_agg(size_name ORDER BY hip, size_name))[1]           AS smallest_size,
           (array_agg(size_name ORDER BY hip DESC, size_name DESC))[1] AS largest_size,
           MIN(hip) AS min_body_hip_in,
           MAX(hip) AS max_body_hip_in
    FROM size GROUP BY pattern_id
), vw AS (
    SELECT pattern_id, COUNT(*) AS view_count,
           string_agg(name, '; ' ORDER BY name) AS views
    FROM view GROUP BY pattern_id
), yd AS (
    SELECT fr.pattern_id,
           MIN(q.yards_needed) AS min_main_yards,
           MAX(q.yards_needed) AS max_main_yards
    FROM fabric_requirement fr
    JOIN fabric_qty_needed q ON q.fabric_requirement_id = fr.fabric_requirement_id
    WHERE fr.role IN ('Main fabric', 'Outer fabric')
    GROUP BY fr.pattern_id
), fab AS (
    SELECT fr.pattern_id,
           string_agg(DISTINCT fs.name, ', ') AS main_fabric_structure,
           bool_or(fr.stretch_required)       AS needs_stretch
    FROM fabric_requirement fr
    JOIN fabric_structure fs ON fs.fabric_structure_id = fr.fabric_structure_id
    WHERE fr.role IN ('Main fabric', 'Outer fabric')
    GROUP BY fr.pattern_id
), rec AS (
    SELECT fr.pattern_id, string_agg(DISTINCT rf.name, ', ') AS recommended_fabrics
    FROM fabric_requirement fr
    JOIN recommended_fabric rf ON rf.fabric_requirement_id = fr.fabric_requirement_id
    WHERE fr.role IN ('Main fabric', 'Outer fabric')
    GROUP BY fr.pattern_id
)
SELECT p.pattern_id,
       p.name                 AS pattern_name,
       p.designer,
       c.description          AS category,
       p.garment_type,
       p.difficulty_level,
       fmt.formats,
       vw.view_count,
       vw.views,
       sz.size_count,
       sz.smallest_size || ' to ' || sz.largest_size AS size_range,
       sz.min_body_hip_in,
       sz.max_body_hip_in,
       fab.main_fabric_structure,
       fab.needs_stretch,
       yd.min_main_yards,
       yd.max_main_yards,
       rec.recommended_fabrics
FROM pattern p
JOIN category c ON c.category_id = p.category_id
LEFT JOIN fmt ON fmt.pattern_id = p.pattern_id
LEFT JOIN sz  ON sz.pattern_id  = p.pattern_id
LEFT JOIN vw  ON vw.pattern_id  = p.pattern_id
LEFT JOIN yd  ON yd.pattern_id  = p.pattern_id
LEFT JOIN fab ON fab.pattern_id = p.pattern_id
LEFT JOIN rec ON rec.pattern_id = p.pattern_id;

-- =====================================================================
-- Detail view: one row per size/view/fabric/width with finished
-- measurements, for filtering (e.g. inseam, rise, yardage on hand).
-- =====================================================================
CREATE VIEW size_view_yardage AS
SELECT p.name            AS pattern_name,
       p.designer,
       s.size_name,
       v.name            AS view_name,
       v.pant_cut,
       v.neckline,
       v.sleeve_type,
       v.closure_type,
       s.bust            AS body_bust,
       s.waist           AS body_waist,
       s.hip             AS body_hip,
       psv.bust          AS finished_bust,
       psv.waist         AS finished_waist,
       psv.hip           AS finished_hip,
       psv.length        AS finished_length,
       psv.inseam,
       psv.front_rise,
       psv.sleeve_length AS finished_sleeve_length,
       fr.role           AS fabric_role,
       fs.name           AS fabric_structure,
       q.fabric_width,
       q.yards_needed,
       q.meters_needed
FROM pattern_size_view psv
JOIN size s               ON s.size_id = psv.size_id
JOIN view v               ON v.view_id = psv.view_id
JOIN pattern p            ON p.pattern_id = s.pattern_id
LEFT JOIN fabric_qty_needed q  ON q.pattern_size_view_id = psv.pattern_size_view_id
LEFT JOIN fabric_requirement fr ON fr.fabric_requirement_id = q.fabric_requirement_id
LEFT JOIN fabric_structure fs   ON fs.fabric_structure_id = fr.fabric_structure_id;

-- Quick check: show the catalog report
SELECT * FROM pattern_catalog ORDER BY category, pattern_name;
"""
w(TAIL.strip('\n'))
open(sys.argv[1], 'w').write('\n\n'.join(out) + '\n')
print(counts, file=sys.stderr)
