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


-- =====================================================================
-- Sample data
-- =====================================================================

INSERT INTO category (description) VALUES
  ('Bottoms'),
  ('Dresses'),
  ('Outerwear'),
  ('Tops');

INSERT INTO format (type) VALUES
  ('Print at home (A4/US Letter)'),
  ('Copy shop (A0)'),
  ('Copy shop (US 36" wide)');

INSERT INTO fabric_structure (name) VALUES
  ('Woven'),
  ('Knit'),
  ('Stretch woven'),
  ('Nonwoven');

INSERT INTO fabric_type (name, fabric_structure_id)
SELECT d.name, fs.fabric_structure_id
FROM (VALUES
  ('lawn','Woven'),
  ('voile','Woven'),
  ('shirting','Woven'),
  ('double gauze','Woven'),
  ('challis','Woven'),
  ('crepe','Woven'),
  ('georgette','Woven'),
  ('chiffon','Woven'),
  ('poplin','Woven'),
  ('twill','Woven'),
  ('denim','Woven'),
  ('canvas','Woven'),
  ('drill','Woven'),
  ('corduroy','Woven'),
  ('flannel','Woven'),
  ('melton','Woven'),
  ('tweed','Woven'),
  ('velvet','Woven'),
  ('charmeuse','Woven'),
  ('crepe de chine','Woven'),
  ('batiste','Woven'),
  ('seersucker','Woven'),
  ('chambray','Woven'),
  ('quilting cotton','Woven'),
  ('muslin','Woven'),
  ('horsehair canvas','Woven'),
  ('weft interfacing','Woven'),
  ('pre-quilted','Woven'),
  ('fleece','Knit'),
  ('French terry','Knit'),
  ('ponte','Knit'),
  ('double knit','Knit'),
  ('knit interfacing','Knit'),
  ('fusible interfacing','Nonwoven'),
  ('batting','Nonwoven')
) AS d (name, structure)
JOIN fabric_structure fs ON fs.name = d.structure;

INSERT INTO fiber (name) VALUES
  ('Linen'),
  ('Cotton'),
  ('Rayon/viscose'),
  ('Silk'),
  ('Polyester'),
  ('Cupro'),
  ('Wool'),
  ('Hemp'),
  ('Lyocell (Tencel)'),
  ('Bamboo'),
  ('Spandex');


-- Patterns

INSERT INTO pattern (name, designer, difficulty_level, garment_type, raw_fabric_text, category_id)
SELECT d.name, d.designer, d.difficulty, d.garment_type, d.raw, c.category_id
FROM (VALUES
  ('Reggie Wrap Dress','Seamwork',NULL,'Wrap dress','Main fabric: lightweight to medium weight fabrics such as lawn, voile, shirting, linen, and double gauze. Supplies: 1 yard of lightweight fusible interfacing.','Dresses'),
  ('Quince Day Robe','Seamwork',NULL,'Robe / duster','Main fabric: lightweight to medium weight woven fabrics such as linen, linen blends, lawn, voile, rayon challis, silk, rayon crepe, or silk georgette.','Outerwear'),
  ('Mile End Sweatshirt','Closet Core Patterns',NULL,'Sweatshirt / hoodie','Choose thicker knit fabrics like cotton fleece, polar fleece, French terry, ponte, and double knits with at least 15% crosswise stretch. Optional: .25 yd (.25 m) contrast fabric for View B gathered band.','Tops'),
  ('Belle Woven Dress','Style Arc','Intermediate','Button-front maxi dress','Fabric suggestion: rayon, silk, crepe. Main fabric estimate cut on the open. Fuse estimate 25 cm / 10" of 90 cm / 36" interfacing.','Dresses'),
  ('Genra Shirt','Daughter Judy','Advanced Beginner','Button-up shirt / shirtdress','For best results choose a woven fabric; shirting/poplin/twill for an everyday look or silk/viscose/cupro for a slinkier look. Light weight interfacing 1/2 yd (optional).','Tops'),
  ('Worship Jeans','Daughter Judy','Intermediate','Jeans','Created for heavier weight (at least 12oz) non-stretch fabric; denim/twill/canvas, etc. Notions: light weight interfacing 1/2 yd, pocket lining 1/2 yd.','Bottoms'),
  ('Peppermint Wrap Skirt','In the Folds (Peppermint Magazine)','Beginner','Wrap skirt','For a soft silhouette: lightweight cotton, linen, viscose/rayon or silk. For a more structured silhouette: mid to heavy-weight fabrics such as cotton drill, linen, denim or wool. Optional small piece of lightweight iron-on fusing.','Bottoms'),
  ('Jasika Blazer','Closet Core Patterns',NULL,'Tailored blazer','Jacket body: medium to heavy weight suitings or lightweight coatings with surface texture such as wool melton, wool flannel, crepe and tweed; velvet and medium-heavy cotton and linen may also be used. Lining: rayon bemberg, charmeuse, crepe de chine. Pockets: sturdy cotton like shirting, quilting cotton or muslin (1/4 yd). Interfacing: weft (1.5 yd), knit (1 yd), horsehair canvas (1/4 yd).','Outerwear'),
  ('June Shorts & Pants','Helen''s Closet','Advanced Beginner','Elastic-waist shorts & pants','Light to medium weight woven fabrics with no stretch. Linen, cotton (lawn, poplin, voile, batiste, seersucker, shirting, chambray, quilting cotton, flannel), hemp, rayon/viscose challis or poplin, and Tencel. View A bias binding can be cut from 0.5 m/yd of contrast fabric.','Bottoms'),
  ('Mave Skirt','True Bias','Advanced Beginner','Tiered elastic-waist skirt','Main fabric: light to medium weight fabrics with drape that are 54" or wider, e.g. rayon challis, crepe, linen, cotton lawn, voile, silk, chiffon, and georgette. Lining (optional): light weight fabrics with drape, 54" or wider.','Bottoms'),
  ('West End Jacket','Cami Made Patterns (Peppermint Magazine)','Intermediate','Unisex chore jacket','Medium to heavy weight woven fabrics such as denim, cotton twill, cotton canvas, corduroy. Fusible interfacing for the collar.','Outerwear'),
  ('Wildwood Jacket & Vest','Helen''s Closet','Intermediate','Quilted jacket & vest','Light to mid-weight fabrics with no stretch (3-6 oz) for both the outer fabric and the lining. Cotton, flannel, linen, wool, and hemp are all good choices. Use the batting of your choice for the middle layer. Pre-quilted fabric is also a great option. All sizes and views require a twin size batting (72" x 90").','Outerwear')
) AS d (name, designer, difficulty, garment_type, raw, category)
JOIN category c ON c.description = d.category;

INSERT INTO pattern_format (pattern_id, format_id)
SELECT p.pattern_id, f.format_id
FROM (VALUES
  ('Quince Day Robe','Print at home (A4/US Letter)'),
  ('Mile End Sweatshirt','Print at home (A4/US Letter)'),
  ('Genra Shirt','Print at home (A4/US Letter)'),
  ('Worship Jeans','Print at home (A4/US Letter)'),
  ('Peppermint Wrap Skirt','Print at home (A4/US Letter)'),
  ('Peppermint Wrap Skirt','Copy shop (A0)'),
  ('Jasika Blazer','Print at home (A4/US Letter)'),
  ('June Shorts & Pants','Print at home (A4/US Letter)'),
  ('June Shorts & Pants','Copy shop (A0)'),
  ('Mave Skirt','Print at home (A4/US Letter)'),
  ('Mave Skirt','Copy shop (A0)'),
  ('Mave Skirt','Copy shop (US 36" wide)'),
  ('West End Jacket','Print at home (A4/US Letter)'),
  ('West End Jacket','Copy shop (A0)'),
  ('Wildwood Jacket & Vest','Print at home (A4/US Letter)'),
  ('Wildwood Jacket & Vest','Copy shop (A0)')
) AS d (pattern, format)
JOIN pattern p ON p.name = d.pattern
JOIN format f ON f.type = d.format;

-- Sizes: size_name = pattern short name + size label (e.g. 'Worship 16 JJ')
WITH ps (short_name, pattern) AS (VALUES
  ('Reggie','Reggie Wrap Dress'),
  ('Quince','Quince Day Robe'),
  ('Mile End','Mile End Sweatshirt'),
  ('Belle','Belle Woven Dress'),
  ('Genra','Genra Shirt'),
  ('Worship','Worship Jeans'),
  ('Peppermint Wrap Skirt','Peppermint Wrap Skirt'),
  ('Jasika','Jasika Blazer'),
  ('June','June Shorts & Pants'),
  ('Mave','Mave Skirt'),
  ('West End','West End Jacket'),
  ('Wildwood','Wildwood Jacket & Vest'))
INSERT INTO size (pattern_id, size_name, high_bust, bust, waist, hip)
SELECT p.pattern_id, d.short_name || ' ' || d.label, d.high_bust, d.bust, d.waist, d.hip
FROM (VALUES
  ('Reggie','0',NULL,33,25,35),
  ('Reggie','2',NULL,34,26,36),
  ('Reggie','4',NULL,35,27,37),
  ('Reggie','6',NULL,36,28,38),
  ('Reggie','8',NULL,37,29,39),
  ('Reggie','10',NULL,38.5,30.5,40.5),
  ('Reggie','12',NULL,40,32,42),
  ('Reggie','14',NULL,42,34,44),
  ('Reggie','16',NULL,44,36,46),
  ('Reggie','18',NULL,46,39,49),
  ('Reggie','20',NULL,48,41,51),
  ('Reggie','22',NULL,50,43,53),
  ('Reggie','24',NULL,52,45,55),
  ('Reggie','26',NULL,54,47,57),
  ('Quince','0',NULL,33,25,35),
  ('Quince','2',NULL,34,26,36),
  ('Quince','4',NULL,35,27,37),
  ('Quince','6',NULL,36,28,38),
  ('Quince','8',NULL,37,29,39),
  ('Quince','10',NULL,38.5,30.5,40.5),
  ('Quince','12',NULL,40,32,42),
  ('Quince','14',NULL,42,34,44),
  ('Quince','16',NULL,44,36,46),
  ('Quince','18',NULL,46,39,50),
  ('Quince','20',NULL,48,41,52),
  ('Quince','22',NULL,50,43,54),
  ('Quince','24',NULL,52,45,56),
  ('Quince','26',NULL,54,47,58),
  ('Mile End','0 (0-20)',29,31,24,33),
  ('Mile End','2 (0-20)',30,32,25,34),
  ('Mile End','4 (0-20)',31,33,26,35),
  ('Mile End','6 (0-20)',32,34,27,36),
  ('Mile End','8 (0-20)',33,35,28,37),
  ('Mile End','10 (0-20)',34.5,36.5,29.5,38.5),
  ('Mile End','12 (0-20)',36,38,31,40),
  ('Mile End','14 (0-20)',38,40,33,42),
  ('Mile End','16 (0-20)',40,42,35,44),
  ('Mile End','18 (0-20)',42,44,37,46),
  ('Mile End','20 (0-20)',44,46,39,48),
  ('Mile End','14 (14-32)',38,42,35,45),
  ('Mile End','16 (14-32)',40,44,37,47),
  ('Mile End','18 (14-32)',42,46,39,49),
  ('Mile End','20 (14-32)',44,48,41,51),
  ('Mile End','22 (14-32)',46,50,43,53),
  ('Mile End','24 (14-32)',48,52,45,55),
  ('Mile End','26 (14-32)',50,54,47,57),
  ('Mile End','28 (14-32)',52,56,49,59),
  ('Mile End','30 (14-32)',54,58,51,61),
  ('Mile End','32 (14-32)',56,60,53,63),
  ('Belle','4',NULL,30.375,23.625,32.625),
  ('Belle','6',NULL,32.25,25.625,34.625),
  ('Belle','8',NULL,34.25,27.5,36.625),
  ('Belle','10',NULL,36.25,29.5,38.625),
  ('Belle','12',NULL,38.25,31.5,40.5),
  ('Belle','14',NULL,40.125,33.5,42.5),
  ('Belle','16',NULL,42.125,35.375,44.5),
  ('Genra','XS (DD 0)',30.5,32.5,25.5,35.5),
  ('Genra','S (DD 4)',33,35,28,38),
  ('Genra','M (DD 8)',35,37,30,40),
  ('Genra','L (DD 12)',37,39,32,42),
  ('Genra','XL (DD 16)',40,42,35,45),
  ('Genra','XXL (DD 20)',44,46,39,49),
  ('Genra','1X (JJ 16)',38,42,37,45.5),
  ('Genra','2X (JJ 20)',42,46,41,49.5),
  ('Genra','3X (JJ 24)',46,50,45,54),
  ('Genra','4X (JJ 28)',50,54,49.5,59),
  ('Genra','5X (JJ 32)',54,58,54,64),
  ('Worship','0 DD',NULL,NULL,25.5,35.5),
  ('Worship','2 DD',NULL,NULL,27,37),
  ('Worship','4 DD',NULL,NULL,28,38),
  ('Worship','6 DD',NULL,NULL,29,39),
  ('Worship','8 DD',NULL,NULL,30,40),
  ('Worship','10 DD',NULL,NULL,31,41),
  ('Worship','12 DD',NULL,NULL,32,42),
  ('Worship','14 DD',NULL,NULL,33.5,43.5),
  ('Worship','16 DD',NULL,NULL,35,45),
  ('Worship','18 DD',NULL,NULL,37,47),
  ('Worship','20 DD',NULL,NULL,39,49),
  ('Worship','16 JJ',NULL,NULL,37,45.5),
  ('Worship','18 JJ',NULL,NULL,39,47.5),
  ('Worship','20 JJ',NULL,NULL,41,49.5),
  ('Worship','22 JJ',NULL,NULL,43,51.75),
  ('Worship','24 JJ',NULL,NULL,45,54),
  ('Worship','26 JJ',NULL,NULL,47.25,56.5),
  ('Worship','28 JJ',NULL,NULL,49.5,59),
  ('Worship','30 JJ',NULL,NULL,51.75,61.5),
  ('Worship','32 JJ',NULL,NULL,54,64),
  ('Worship','34 JJ',NULL,NULL,56.25,66.5),
  ('Peppermint Wrap Skirt','A',NULL,NULL,24,33),
  ('Peppermint Wrap Skirt','B',NULL,NULL,26,35),
  ('Peppermint Wrap Skirt','C',NULL,NULL,28,37),
  ('Peppermint Wrap Skirt','D',NULL,NULL,29.875,39),
  ('Peppermint Wrap Skirt','E',NULL,NULL,31.875,41),
  ('Peppermint Wrap Skirt','F',NULL,NULL,33.875,42.875),
  ('Peppermint Wrap Skirt','G',NULL,NULL,36.75,45.75),
  ('Peppermint Wrap Skirt','H',NULL,NULL,39.75,48.875),
  ('Peppermint Wrap Skirt','I',NULL,NULL,42.75,51.75),
  ('Peppermint Wrap Skirt','J',NULL,NULL,45.625,54.75),
  ('Jasika','0',NULL,31,24,33),
  ('Jasika','2',NULL,32,25,34),
  ('Jasika','4',NULL,33,26,35),
  ('Jasika','6',NULL,34,27,36),
  ('Jasika','8',NULL,35,28,37),
  ('Jasika','10',NULL,36.5,29.5,38.5),
  ('Jasika','12',NULL,38,31,40),
  ('Jasika','14',NULL,40,33,42),
  ('Jasika','16',NULL,42,35,44),
  ('Jasika','18',NULL,44,37,46),
  ('Jasika','20',NULL,46,39,48),
  ('June','0',NULL,NULL,24,33),
  ('June','2',NULL,NULL,25,34),
  ('June','4',NULL,NULL,26,35),
  ('June','6',NULL,NULL,27,36),
  ('June','8',NULL,NULL,28,37),
  ('June','10',NULL,NULL,29,38.5),
  ('June','12',NULL,NULL,30,40),
  ('June','14',NULL,NULL,32,42),
  ('June','16',NULL,NULL,34,44),
  ('June','18',NULL,NULL,36,46),
  ('June','20',NULL,NULL,38,48),
  ('June','22',NULL,NULL,40,50),
  ('June','24',NULL,NULL,42,52),
  ('June','26',NULL,NULL,44,54),
  ('June','28',NULL,NULL,46,56),
  ('June','30',NULL,NULL,48,58),
  ('June','32',NULL,NULL,50,60),
  ('June','34',NULL,NULL,52,62),
  ('Mave','0',NULL,32,26,34),
  ('Mave','2',NULL,33,27,35),
  ('Mave','4',NULL,34,28,36),
  ('Mave','6',NULL,35,29,37),
  ('Mave','8',NULL,36,30,38),
  ('Mave','10',NULL,37.5,31.5,39.5),
  ('Mave','12',NULL,39,33,41),
  ('Mave','14',NULL,40.5,34.5,42.5),
  ('Mave','16',NULL,42.5,36.5,44.5),
  ('Mave','18',NULL,44.5,38.5,46.5),
  ('West End','A',NULL,31.5,25.25,34.25),
  ('West End','B',NULL,33,26.75,35.75),
  ('West End','C',NULL,35,28.75,37.75),
  ('West End','D',NULL,37,30.75,39.75),
  ('West End','E',NULL,39,32.75,41.75),
  ('West End','F',NULL,41,34.75,43.75),
  ('West End','G',NULL,43,36.5,45.75),
  ('West End','H',NULL,45.25,39,48),
  ('West End','I',NULL,47.75,41.25,50.5),
  ('West End','J',NULL,50,43.75,52.75),
  ('West End','K',NULL,52.25,46,55),
  ('West End','L',NULL,54.75,48.5,57.5),
  ('West End','M',NULL,57,50.75,59.75),
  ('Wildwood','0',NULL,31,24,33),
  ('Wildwood','2',NULL,32,25,34),
  ('Wildwood','4',NULL,33,26,35),
  ('Wildwood','6',NULL,34,27,36),
  ('Wildwood','8',NULL,35,28,37),
  ('Wildwood','10',NULL,36.5,29,38.5),
  ('Wildwood','12',NULL,38,30,40),
  ('Wildwood','14',NULL,40,32,42),
  ('Wildwood','16',NULL,42,34,44),
  ('Wildwood','18',NULL,44,36,46),
  ('Wildwood','20',NULL,46,38,48),
  ('Wildwood','22',NULL,48,40,50),
  ('Wildwood','24',NULL,50,42,52),
  ('Wildwood','26',NULL,52,44,54),
  ('Wildwood','28',NULL,54,46,56),
  ('Wildwood','30',NULL,56,48,58),
  ('Wildwood','32',NULL,58,50,60),
  ('Wildwood','34',NULL,60,52,62)
) AS d (short_name, label, high_bust, bust, waist, hip)
JOIN ps ON ps.short_name = d.short_name
JOIN pattern p ON p.name = ps.pattern;

INSERT INTO view (pattern_id, name, pant_cut, sleeve_type, neckline, closure_type, pockets, description)
SELECT p.pattern_id, d.name, d.pant_cut, d.sleeve_type, d.neckline, d.closure_type, d.pockets, d.description
FROM (VALUES
  ('Reggie Wrap Dress','Reggie View A',NULL,'Short','Wrap V-neck','Wrap with side tie','None','The only view: a wrap dress with gathered short sleeves finished with cuffs and a side tie.'),
  ('Quince Day Robe','Quince Version 1 (duster)',NULL,'Elbow','Open front with band','Waist tie','Patch pockets','Long duster length with patch pockets and a waist tie.'),
  ('Quince Day Robe','Quince Version 2 (jacket)',NULL,'Elbow','Open front with band','Waist tie','Patch pockets','Shorter hip-length jacket; same front band, patch pockets and tie as the duster.'),
  ('Mile End Sweatshirt','Mile End View A (crewneck)',NULL,'Long','Crew neck with band','Pullover','None','Classic crewneck with neckband, cuffs and hem band.'),
  ('Mile End Sweatshirt','Mile End View B (crewneck with gathered band)',NULL,'Long','Crew neck with band','Pullover','None','Crewneck with an added gathered band that can be cut from a contrast fabric.'),
  ('Mile End Sweatshirt','Mile End View C (hoodie with pocket)',NULL,'Long','Hood with crossover neckline','Pullover','Kangaroo pocket','Hoodie with a crossover neckline and a kangaroo pocket.'),
  ('Belle Woven Dress','Belle View A',NULL,'Three-quarter','V-neck','Button front','Side inseam pockets','The only view: button-front maxi dress with a shirred waist, shirred puff sleeves and side pockets.'),
  ('Genra Shirt','Genra View A (shirt)',NULL,'Long','Deep V with notched collar','Button front','None','Shirt length, with a deep V notched collar, dropped shoulders and cuffed long sleeves.'),
  ('Genra Shirt','Genra View B (dress)',NULL,'Long','Deep V with notched collar','Button front','None','Shirtdress: the same collar and sleeves extended to dress length.'),
  ('Worship Jeans','Worship View A (straight leg)','Straight',NULL,NULL,'Zip fly with button','Five-pocket','Straight-leg jeans with a zip fly and five pockets.'),
  ('Worship Jeans','Worship View B (flare leg)','Flare',NULL,NULL,'Zip fly with button','Five-pocket','Flare-leg jeans; same fly and pockets, with a wider leg opening.'),
  ('Peppermint Wrap Skirt','Peppermint Wrap Skirt View A',NULL,NULL,NULL,'Wrap with waist tie','None','The only view: a wrap skirt that closes with a waist tie.'),
  ('Jasika Blazer','Jasika View A (flap pockets)',NULL,'Long','Notched lapel collar','Single button','Flap welt pockets, chest welt','Flap welt pockets at the hip plus a chest welt pocket.'),
  ('Jasika Blazer','Jasika View B (welt pockets)',NULL,'Long','Notched lapel collar','Single button','Welt pockets','Simpler welt pockets with no flaps.'),
  ('June Shorts & Pants','June View A (petal shorts)','Petal shorts',NULL,NULL,'Elastic waist with drawstring','None','Petal shorts with curved, overlapping hems and bias-bound edges; no pockets.'),
  ('June Shorts & Pants','June View B (shorts)','Shorts',NULL,NULL,'Elastic waist with drawstring','Inseam pockets','Classic elastic-waist shorts with inseam pockets.'),
  ('June Shorts & Pants','June View C (wide-leg pants)','Wide leg',NULL,NULL,'Elastic waist with drawstring','Inseam pockets','Full-length wide-leg pants with inseam pockets.'),
  ('Mave Skirt','Mave Mini',NULL,NULL,NULL,'Elastic waist with drawstring','Inseam pockets','Shortest length (20" finished), tiered with inseam pockets.'),
  ('Mave Skirt','Mave Midi',NULL,NULL,NULL,'Elastic waist with drawstring','Inseam pockets','Mid-calf length (28.5" finished); the same tiers and pockets.'),
  ('Mave Skirt','Mave Maxi',NULL,NULL,NULL,'Elastic waist with drawstring','Inseam pockets','Longest length (37" finished); the same tiers and pockets.'),
  ('West End Jacket','West End View A',NULL,'Long','Rounded collar','Button front','Patch pockets','The only view: a unisex chore jacket with a rounded collar, button front and patch pockets.'),
  ('Wildwood Jacket & Vest','Wildwood View A vest, high-hip length',NULL,'Sleeveless','Collarless round neck','Snaps','Patch pockets','Quilted vest cropped at the high hip.'),
  ('Wildwood Jacket & Vest','Wildwood View A vest, low-hip length',NULL,'Sleeveless','Collarless round neck','Snaps','Patch pockets','Quilted vest at low-hip length.'),
  ('Wildwood Jacket & Vest','Wildwood View A vest, mid-thigh length',NULL,'Sleeveless','Collarless round neck','Snaps','Patch pockets','Quilted vest at mid-thigh length, the longest vest.'),
  ('Wildwood Jacket & Vest','Wildwood View B jacket, high-hip length',NULL,'Long','Collarless round neck','Snaps','Patch pockets','Quilted jacket with long sleeves, cropped at the high hip.'),
  ('Wildwood Jacket & Vest','Wildwood View B jacket, low-hip length',NULL,'Long','Collarless round neck','Snaps','Patch pockets','Quilted jacket with long sleeves at low-hip length.'),
  ('Wildwood Jacket & Vest','Wildwood View B jacket, mid-thigh length',NULL,'Long','Collarless round neck','Snaps','Patch pockets','Quilted jacket with long sleeves at mid-thigh length, the longest jacket.')
) AS d (pattern, name, pant_cut, sleeve_type, neckline, closure_type, pockets, description)
JOIN pattern p ON p.name = d.pattern;

-- Sample owner notes (labeled as samples); view_name NULL = whole pattern

INSERT INTO pattern_note (pattern_id, view_id, title, body, is_private)
SELECT p.pattern_id, v.view_id, d.title, d.body, d.is_private
FROM (VALUES
  ('June Shorts & Pants','June View C (wide-leg pants)','Sample note: linen pants plan','Planning View C in a mid-weight linen, size 12. Check the 57" yardage before buying.',FALSE),
  ('June Shorts & Pants',NULL,'Sample note: elastic','Buy the waistband elastic before cutting so the casing width matches.',FALSE),
  ('Jasika Blazer','Jasika View A (flap pockets)','Sample note: muslin first','Make a muslin of the body to check shoulder fit before cutting wool.',TRUE),
  ('Jasika Blazer',NULL,'Sample note: interfacing order','Order weft interfacing and horsehair canvas together to save shipping.',TRUE),
  ('Worship Jeans','Worship View B (flare leg)','Sample note: denim weight','Look for 12 oz+ rigid denim for the flare view.',FALSE),
  ('Wildwood Jacket & Vest','Wildwood View B jacket, low-hip length','Sample note: batting','Try cotton batting for washability; a twin size covers every view.',FALSE),
  ('Mave Skirt','Mave Midi','Sample note: fabric width','Needs 54" or wider fabric, so skip the 45" rayon in my stash.',FALSE),
  ('Mile End Sweatshirt','Mile End View C (hoodie with pocket)','Sample note: hoodie gift','Gift idea: View C in French terry.',TRUE),
  ('Reggie Wrap Dress',NULL,'Sample note: print placement','Buy extra fabric if using a large directional print.',FALSE),
  ('Belle Woven Dress','Belle View A','Sample note: shirring','Practice shirring with elastic thread on a scrap first.',FALSE),
  ('Genra Shirt','Genra View B (dress)','Sample note: dress version','View B in a drapey viscose for summer.',FALSE),
  ('West End Jacket',NULL,'Sample note: topstitching','Use topstitching thread and a denim needle.',TRUE)
) AS d (pattern, view_name, title, body, is_private)
JOIN pattern p ON p.name = d.pattern
LEFT JOIN view v ON v.name = d.view_name;

INSERT INTO note_image (pattern_note_id, storage_path, caption, sort_order)
SELECT n.pattern_note_id, d.storage_path, d.caption, d.sort_order
FROM (VALUES
  ('Sample note: linen pants plan','view-images/june-c-flats.png','Sample image',1),
  ('Sample note: muslin first','view-images/jasika-a-flats.png','Sample image',1),
  ('Sample note: muslin first','view-images/jasika-back-flats.png','Sample image',2),
  ('Sample note: denim weight','view-images/worship-b-flats.png','Sample image',1),
  ('Sample note: batting','view-images/wildwood-jacket-low-hip-flats.png','Sample image',1),
  ('Sample note: fabric width','view-images/mave-midi-flats.png','Sample image',1),
  ('Sample note: hoodie gift','view-images/mileend-c-flats.png','Sample image',1),
  ('Sample note: print placement','view-images/reggie-a-flats.png','Sample image',1),
  ('Sample note: shirring','view-images/belle-a-flats.png','Sample image',1),
  ('Sample note: dress version','view-images/genra-b-flats.png','Sample image',1),
  ('Sample note: topstitching','view-images/westend-a-flats.png','Sample image',1)
) AS d (note_title, storage_path, caption, sort_order)
JOIN pattern_note n ON n.title = d.note_title;

INSERT INTO view_image (view_id, storage_path, image_type, sort_order)
SELECT v.view_id, d.storage_path, d.image_type, d.sort_order
FROM (VALUES
  ('Reggie View A','view-images/reggie-a-flats.png','line drawing',1),
  ('Reggie View A','view-images/reggie-a-inside.png','detail',2),
  ('Quince Version 1 (duster)','view-images/quince-v1-flats.png','line drawing',1),
  ('Quince Version 2 (jacket)','view-images/quince-v2-flats.png','line drawing',1),
  ('Mile End View A (crewneck)','view-images/mileend-a-flats.png','line drawing',1),
  ('Mile End View B (crewneck with gathered band)','view-images/mileend-b-flats.png','line drawing',1),
  ('Mile End View C (hoodie with pocket)','view-images/mileend-c-flats.png','line drawing',1),
  ('Belle View A','view-images/belle-a-flats.png','line drawing',1),
  ('Genra View A (shirt)','view-images/genra-a-flats.png','line drawing',1),
  ('Genra View B (dress)','view-images/genra-b-flats.png','line drawing',1),
  ('Worship View A (straight leg)','view-images/worship-a-flats.png','line drawing',1),
  ('Worship View B (flare leg)','view-images/worship-b-flats.png','line drawing',1),
  ('Peppermint Wrap Skirt View A','view-images/wrap-a-flats.png','line drawing',1),
  ('Jasika View A (flap pockets)','view-images/jasika-a-flats.png','line drawing',1),
  ('Jasika View A (flap pockets)','view-images/jasika-back-flats.png','line drawing',2),
  ('Jasika View B (welt pockets)','view-images/jasika-b-flats.png','line drawing',1),
  ('Jasika View B (welt pockets)','view-images/jasika-back-flats.png','line drawing',2),
  ('June View A (petal shorts)','view-images/june-a-flats.png','line drawing',1),
  ('June View B (shorts)','view-images/june-b-flats.png','line drawing',1),
  ('June View C (wide-leg pants)','view-images/june-c-flats.png','line drawing',1),
  ('Mave Mini','view-images/mave-mini-flats.png','line drawing',1),
  ('Mave Midi','view-images/mave-midi-flats.png','line drawing',1),
  ('Mave Maxi','view-images/mave-maxi-flats.png','line drawing',1),
  ('West End View A','view-images/westend-a-flats.png','line drawing',1),
  ('Wildwood View A vest, high-hip length','view-images/wildwood-vest-high-hip-flats.png','line drawing',1),
  ('Wildwood View A vest, high-hip length','view-images/wildwood-a-b-details.png','detail',2),
  ('Wildwood View A vest, low-hip length','view-images/wildwood-vest-low-hip-flats.png','line drawing',1),
  ('Wildwood View A vest, low-hip length','view-images/wildwood-a-b-details.png','detail',2),
  ('Wildwood View A vest, mid-thigh length','view-images/wildwood-vest-mid-thigh-flats.png','line drawing',1),
  ('Wildwood View A vest, mid-thigh length','view-images/wildwood-a-b-details.png','detail',2),
  ('Wildwood View B jacket, high-hip length','view-images/wildwood-jacket-high-hip-flats.png','line drawing',1),
  ('Wildwood View B jacket, high-hip length','view-images/wildwood-a-b-details.png','detail',2),
  ('Wildwood View B jacket, low-hip length','view-images/wildwood-jacket-low-hip-flats.png','line drawing',1),
  ('Wildwood View B jacket, low-hip length','view-images/wildwood-a-b-details.png','detail',2),
  ('Wildwood View B jacket, mid-thigh length','view-images/wildwood-jacket-mid-thigh-flats.png','line drawing',1),
  ('Wildwood View B jacket, mid-thigh length','view-images/wildwood-a-b-details.png','detail',2)
) AS d (view_name, storage_path, image_type, sort_order)
JOIN view v ON v.name = d.view_name;

INSERT INTO fabric_requirement (pattern_id, fabric_structure_id, role, weight_cat_min, weight_cat_max, weight_oz_min, weight_oz_max, weight_unit, stretch_required, min_stretch_perc, stretch_direction, non_stretch_required, extra_for_matching, notes)
SELECT p.pattern_id, fs.fabric_structure_id, d.role, d.weight_cat_min, d.weight_cat_max, d.weight_oz_min::numeric, d.weight_oz_max::numeric, d.weight_unit, d.stretch_required::boolean, d.min_stretch_perc::numeric, d.stretch_direction, d.non_stretch_required::boolean, d.extra_for_matching::boolean, d.notes
FROM (VALUES
  ('Reggie Wrap Dress','Main fabric','Woven','light','medium',NULL,NULL,NULL,FALSE,NULL,NULL,NULL,TRUE,'Layouts are nondirectional; buy extra for napped or printed fabrics.'),
  ('Reggie Wrap Dress','Interfacing','Nonwoven','light','light',NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,'Lightweight fusible interfacing.'),
  ('Quince Day Robe','Main fabric','Woven','light','medium',NULL,NULL,NULL,FALSE,NULL,NULL,NULL,TRUE,'Pattern lists one combined bust/waist/sweep finished measurement. Layouts are nondirectional.'),
  ('Mile End Sweatshirt','Main fabric','Knit','medium','heavy',NULL,NULL,NULL,TRUE,15,'crosswise',NULL,NULL,'Stable knits with little stretch: substitute ribbing for neckband and cuffs.'),
  ('Mile End Sweatshirt','Contrast','Knit','medium','heavy',NULL,NULL,NULL,TRUE,NULL,NULL,NULL,NULL,'Optional, View B gathered band only; may substitute main fabric.'),
  ('Belle Woven Dress','Main fabric','Woven',NULL,NULL,NULL,NULL,NULL,FALSE,NULL,NULL,NULL,NULL,'Body measurements from the Style Arc website size chart.'),
  ('Belle Woven Dress','Interfacing','Nonwoven',NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,'"Fuse" estimate on 36" / 90 cm interfacing.'),
  ('Genra Shirt','Main fabric','Woven','light','medium',NULL,NULL,NULL,FALSE,NULL,NULL,NULL,TRUE,'Add yardage for heavy naps, directional prints, plaids and high-shrink natural fibers.'),
  ('Genra Shirt','Interfacing','Nonwoven','light','light',NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,'Optional.'),
  ('Worship Jeans','Main fabric','Woven','heavy','heavy',12,NULL,'oz/yd²',FALSE,NULL,NULL,TRUE,TRUE,'Rigid denim relaxes with wear; size down if using a lighter weight.'),
  ('Worship Jeans','Interfacing','Nonwoven','light','light',NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,'Waistband interfacing is optional.'),
  ('Worship Jeans','Pocketing','Woven','light','medium',NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,'Pocket lining.'),
  ('Peppermint Wrap Skirt','Main fabric','Woven','light','heavy',NULL,NULL,NULL,FALSE,NULL,NULL,NULL,TRUE,'Directional prints and lengthening need extra fabric.'),
  ('Peppermint Wrap Skirt','Interfacing','Nonwoven',NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,'Optional 1" x 3" scrap for the tie buttonhole; no yardage listed.'),
  ('Jasika Blazer','Main fabric','Woven','medium','heavy',NULL,NULL,NULL,FALSE,NULL,NULL,NULL,TRUE,'Smooth, tightly woven suitings like wool gabardine are hard to fuse with an iron and are not recommended.'),
  ('Jasika Blazer','Lining','Woven','light','light',NULL,NULL,NULL,FALSE,NULL,NULL,NULL,NULL,NULL),
  ('Jasika Blazer','Pocketing','Woven','medium','medium',NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL),
  ('Jasika Blazer','Weft interfacing','Woven','medium','medium',NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,'Used for the bulk of the jacket.'),
  ('Jasika Blazer','Knit interfacing','Knit','light','light',NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,'Top collar and lapel facing.'),
  ('Jasika Blazer','Horsehair canvas','Woven',NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,'Adds structure at the chest.'),
  ('June Shorts & Pants','Main fabric','Woven','light','medium',NULL,NULL,NULL,FALSE,NULL,NULL,TRUE,TRUE,'Extra fabric for napped/directional prints or lengthening more than 2".'),
  ('June Shorts & Pants','Contrast','Woven',NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,'Optional bias binding for View A.'),
  ('June Shorts & Pants','Interfacing','Nonwoven',NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,'2" x 3" scrap for drawstring buttonholes; no yardage listed.'),
  ('Mave Skirt','Main fabric','Woven','light','medium',NULL,NULL,NULL,FALSE,NULL,NULL,NULL,NULL,'Fabric must be 54" or wider. Size chart "chest" stored as bust.'),
  ('Mave Skirt','Lining','Woven','light','light',NULL,NULL,NULL,FALSE,NULL,NULL,NULL,NULL,'Optional; 54" or wider.'),
  ('West End Jacket','Main fabric','Woven','medium','heavy',NULL,NULL,NULL,FALSE,NULL,NULL,NULL,NULL,'Pattern lists one combined bust/hip finished measurement.'),
  ('West End Jacket','Interfacing','Nonwoven',NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,'Collar only; no yardage listed.'),
  ('Wildwood Jacket & Vest','Outer fabric','Woven','light','medium',3,6,'oz/yd²',FALSE,NULL,NULL,TRUE,NULL,'Source table typos read as sizes 20-34 (vest high-hip 57" and jacket mid-thigh 45").'),
  ('Wildwood Jacket & Vest','Lining','Woven','light','medium',3,6,'oz/yd²',FALSE,NULL,NULL,TRUE,NULL,'Same amount as the outer fabric.'),
  ('Wildwood Jacket & Vest','Batting','Nonwoven',NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,'Twin size batting, 72" x 90". Cotton/poly batting is machine washable; silk or wool batting needs gentle washing.')
) AS d (pattern, role, structure, weight_cat_min, weight_cat_max, weight_oz_min, weight_oz_max, weight_unit, stretch_required, min_stretch_perc, stretch_direction, non_stretch_required, extra_for_matching, notes)
JOIN pattern p ON p.name = d.pattern
JOIN fabric_structure fs ON fs.name = d.structure;

INSERT INTO recommended_fabric (fabric_requirement_id, name, fabric_type_id, fiber_id)
SELECT fr.fabric_requirement_id, d.name, ft.fabric_type_id, fb.fiber_id
FROM (VALUES
  ('Reggie Wrap Dress','Main fabric','Lawn','lawn',NULL),
  ('Reggie Wrap Dress','Main fabric','Voile','voile',NULL),
  ('Reggie Wrap Dress','Main fabric','Shirting','shirting',NULL),
  ('Reggie Wrap Dress','Main fabric','Linen',NULL,'Linen'),
  ('Reggie Wrap Dress','Main fabric','Double gauze','double gauze','Cotton'),
  ('Reggie Wrap Dress','Interfacing','Lightweight fusible interfacing','fusible interfacing',NULL),
  ('Quince Day Robe','Main fabric','Linen',NULL,'Linen'),
  ('Quince Day Robe','Main fabric','Linen blend',NULL,'Linen'),
  ('Quince Day Robe','Main fabric','Lawn','lawn',NULL),
  ('Quince Day Robe','Main fabric','Voile','voile',NULL),
  ('Quince Day Robe','Main fabric','Rayon challis','challis','Rayon/viscose'),
  ('Quince Day Robe','Main fabric','Silk',NULL,'Silk'),
  ('Quince Day Robe','Main fabric','Rayon crepe','crepe','Rayon/viscose'),
  ('Quince Day Robe','Main fabric','Silk georgette','georgette','Silk'),
  ('Mile End Sweatshirt','Main fabric','Cotton fleece','fleece','Cotton'),
  ('Mile End Sweatshirt','Main fabric','Polar fleece','fleece','Polyester'),
  ('Mile End Sweatshirt','Main fabric','French terry','French terry',NULL),
  ('Mile End Sweatshirt','Main fabric','Ponte','ponte',NULL),
  ('Mile End Sweatshirt','Main fabric','Double knit','double knit',NULL),
  ('Belle Woven Dress','Main fabric','Rayon',NULL,'Rayon/viscose'),
  ('Belle Woven Dress','Main fabric','Silk',NULL,'Silk'),
  ('Belle Woven Dress','Main fabric','Crepe','crepe',NULL),
  ('Belle Woven Dress','Interfacing','Fusible interfacing','fusible interfacing',NULL),
  ('Genra Shirt','Main fabric','Shirting','shirting',NULL),
  ('Genra Shirt','Main fabric','Poplin','poplin',NULL),
  ('Genra Shirt','Main fabric','Twill','twill',NULL),
  ('Genra Shirt','Main fabric','Silk',NULL,'Silk'),
  ('Genra Shirt','Main fabric','Viscose',NULL,'Rayon/viscose'),
  ('Genra Shirt','Main fabric','Cupro',NULL,'Cupro'),
  ('Genra Shirt','Interfacing','Lightweight fusible interfacing','fusible interfacing',NULL),
  ('Worship Jeans','Main fabric','Denim','denim','Cotton'),
  ('Worship Jeans','Main fabric','Twill','twill',NULL),
  ('Worship Jeans','Main fabric','Canvas','canvas',NULL),
  ('Worship Jeans','Interfacing','Lightweight fusible interfacing','fusible interfacing',NULL),
  ('Peppermint Wrap Skirt','Main fabric','Lightweight cotton',NULL,'Cotton'),
  ('Peppermint Wrap Skirt','Main fabric','Linen',NULL,'Linen'),
  ('Peppermint Wrap Skirt','Main fabric','Viscose/rayon',NULL,'Rayon/viscose'),
  ('Peppermint Wrap Skirt','Main fabric','Silk',NULL,'Silk'),
  ('Peppermint Wrap Skirt','Main fabric','Cotton drill','drill','Cotton'),
  ('Peppermint Wrap Skirt','Main fabric','Denim','denim','Cotton'),
  ('Peppermint Wrap Skirt','Main fabric','Wool',NULL,'Wool'),
  ('Peppermint Wrap Skirt','Interfacing','Lightweight fusible interfacing','fusible interfacing',NULL),
  ('Jasika Blazer','Main fabric','Wool melton','melton','Wool'),
  ('Jasika Blazer','Main fabric','Wool flannel','flannel','Wool'),
  ('Jasika Blazer','Main fabric','Crepe','crepe',NULL),
  ('Jasika Blazer','Main fabric','Tweed','tweed','Wool'),
  ('Jasika Blazer','Main fabric','Velvet','velvet',NULL),
  ('Jasika Blazer','Main fabric','Medium-heavy cotton',NULL,'Cotton'),
  ('Jasika Blazer','Main fabric','Medium-heavy linen',NULL,'Linen'),
  ('Jasika Blazer','Lining','Rayon bemberg',NULL,'Cupro'),
  ('Jasika Blazer','Lining','Charmeuse','charmeuse',NULL),
  ('Jasika Blazer','Lining','Crepe de chine','crepe de chine','Silk'),
  ('Jasika Blazer','Pocketing','Shirting','shirting','Cotton'),
  ('Jasika Blazer','Pocketing','Quilting cotton','quilting cotton','Cotton'),
  ('Jasika Blazer','Pocketing','Muslin','muslin','Cotton'),
  ('Jasika Blazer','Weft interfacing','Weft fusible interfacing','weft interfacing',NULL),
  ('Jasika Blazer','Knit interfacing','Knit fusible interfacing','knit interfacing',NULL),
  ('Jasika Blazer','Horsehair canvas','Horsehair canvas','horsehair canvas',NULL),
  ('June Shorts & Pants','Main fabric','Linen',NULL,'Linen'),
  ('June Shorts & Pants','Main fabric','Cotton lawn','lawn','Cotton'),
  ('June Shorts & Pants','Main fabric','Cotton poplin','poplin','Cotton'),
  ('June Shorts & Pants','Main fabric','Cotton voile','voile','Cotton'),
  ('June Shorts & Pants','Main fabric','Batiste','batiste','Cotton'),
  ('June Shorts & Pants','Main fabric','Seersucker','seersucker','Cotton'),
  ('June Shorts & Pants','Main fabric','Chambray','chambray','Cotton'),
  ('June Shorts & Pants','Main fabric','Quilting cotton','quilting cotton','Cotton'),
  ('June Shorts & Pants','Main fabric','Cotton flannel','flannel','Cotton'),
  ('June Shorts & Pants','Main fabric','Hemp',NULL,'Hemp'),
  ('June Shorts & Pants','Main fabric','Rayon challis','challis','Rayon/viscose'),
  ('June Shorts & Pants','Main fabric','Tencel',NULL,'Lyocell (Tencel)'),
  ('June Shorts & Pants','Interfacing','Fusible interfacing','fusible interfacing',NULL),
  ('Mave Skirt','Main fabric','Rayon challis','challis','Rayon/viscose'),
  ('Mave Skirt','Main fabric','Crepe','crepe',NULL),
  ('Mave Skirt','Main fabric','Linen',NULL,'Linen'),
  ('Mave Skirt','Main fabric','Cotton lawn','lawn','Cotton'),
  ('Mave Skirt','Main fabric','Voile','voile',NULL),
  ('Mave Skirt','Main fabric','Silk',NULL,'Silk'),
  ('Mave Skirt','Main fabric','Chiffon','chiffon',NULL),
  ('Mave Skirt','Main fabric','Georgette','georgette',NULL),
  ('Mave Skirt','Lining','Rayon challis','challis','Rayon/viscose'),
  ('Mave Skirt','Lining','Cotton lawn','lawn','Cotton'),
  ('Mave Skirt','Lining','Voile','voile',NULL),
  ('Mave Skirt','Lining','Chiffon','chiffon',NULL),
  ('West End Jacket','Main fabric','Denim','denim','Cotton'),
  ('West End Jacket','Main fabric','Cotton twill','twill','Cotton'),
  ('West End Jacket','Main fabric','Cotton canvas','canvas','Cotton'),
  ('West End Jacket','Main fabric','Corduroy','corduroy',NULL),
  ('West End Jacket','Interfacing','Fusible interfacing','fusible interfacing',NULL),
  ('Wildwood Jacket & Vest','Outer fabric','Cotton',NULL,'Cotton'),
  ('Wildwood Jacket & Vest','Outer fabric','Flannel','flannel',NULL),
  ('Wildwood Jacket & Vest','Outer fabric','Linen',NULL,'Linen'),
  ('Wildwood Jacket & Vest','Outer fabric','Wool',NULL,'Wool'),
  ('Wildwood Jacket & Vest','Outer fabric','Hemp',NULL,'Hemp'),
  ('Wildwood Jacket & Vest','Outer fabric','Pre-quilted fabric','pre-quilted',NULL),
  ('Wildwood Jacket & Vest','Lining','Cotton',NULL,'Cotton'),
  ('Wildwood Jacket & Vest','Lining','Flannel','flannel',NULL),
  ('Wildwood Jacket & Vest','Lining','Linen',NULL,'Linen'),
  ('Wildwood Jacket & Vest','Lining','Wool',NULL,'Wool'),
  ('Wildwood Jacket & Vest','Lining','Hemp',NULL,'Hemp'),
  ('Wildwood Jacket & Vest','Lining','Pre-quilted fabric','pre-quilted',NULL),
  ('Wildwood Jacket & Vest','Batting','Cotton batting','batting','Cotton'),
  ('Wildwood Jacket & Vest','Batting','Polyester batting','batting','Polyester'),
  ('Wildwood Jacket & Vest','Batting','Wool batting','batting','Wool'),
  ('Wildwood Jacket & Vest','Batting','Silk batting','batting','Silk')
) AS d (pattern, role, name, fabric_type, fiber)
JOIN pattern p ON p.name = d.pattern
JOIN fabric_requirement fr ON fr.pattern_id = p.pattern_id AND fr.role = d.role
LEFT JOIN fabric_type ft ON ft.name = d.fabric_type
LEFT JOIN fiber fb ON fb.name = d.fiber;


-- Finished measurements (pattern_size_view), by pattern. Every view of a pattern comes
-- in every size. Measurements shared by all views are inserted once per size, then
-- view-specific ones are set.

-- Reggie Wrap Dress

INSERT INTO pattern_size_view (size_id, view_id, bust, waist, hip, length, hem_circumference)
SELECT s.size_id, v.view_id, d.bust::numeric, d.waist::numeric, d.hip::numeric, d.length::numeric, d.hem_circumference::numeric
FROM (VALUES
  ('0',36,33.5,57,34.75,67),
  ('2',37,34.5,58,35.25,68),
  ('4',38,35.5,59,35.75,69),
  ('6',39,36.5,60,36.25,70),
  ('8',40,37.5,61,36.75,71),
  ('10',41,39,63,37.25,73),
  ('12',43,41,64,37.75,74),
  ('14',45,42,66,38.25,76),
  ('16',47,44,68,38.75,78),
  ('18',50,49,71,37,75),
  ('20',52,51,73,37.25,77),
  ('22',54,53,75,37.5,78),
  ('24',56,56,77,38.25,80),
  ('26',58,57,79,37.5,82)
) AS d (size_label, bust, waist, hip, length, hem_circumference)
JOIN pattern p ON p.name = 'Reggie Wrap Dress'
JOIN size s ON s.pattern_id = p.pattern_id AND s.size_name = 'Reggie ' || d.size_label
JOIN view v ON v.pattern_id = p.pattern_id;

-- Quince Day Robe

INSERT INTO pattern_size_view (size_id, view_id, bust, waist, hem_circumference)
SELECT s.size_id, v.view_id, d.bust::numeric, d.waist::numeric, d.hem_circumference::numeric
FROM (VALUES
  ('0',48.5,48.5,48.5),
  ('2',49.5,49.5,49.5),
  ('4',50.5,50.5,50.5),
  ('6',51.5,51.5,51.5),
  ('8',52.5,52.5,52.5),
  ('10',54.25,54.25,54.25),
  ('12',55.875,55.875,55.875),
  ('14',57.875,57.875,57.875),
  ('16',59.875,59.875,59.875),
  ('18',64,64,64),
  ('20',66,66,66),
  ('22',68,68,68),
  ('24',70,70,70),
  ('26',72,72,72)
) AS d (size_label, bust, waist, hem_circumference)
JOIN pattern p ON p.name = 'Quince Day Robe'
JOIN size s ON s.pattern_id = p.pattern_id AND s.size_name = 'Quince ' || d.size_label
JOIN view v ON v.pattern_id = p.pattern_id;

UPDATE pattern_size_view psv SET length = d.val
FROM unnest(ARRAY['0', '2', '4', '6', '8', '10', '12', '14', '16', '18', '20', '22', '24', '26']::text[], ARRAY[38.25, 38.75, 39.25, 39.75, 40.25, 40.75, 41.25, 41.75, 42.25, 43.75, 44.25, 44.75, 45.25, 45.75]::numeric[]) AS d (size_label, val), size s, view v
WHERE s.size_id = psv.size_id AND v.view_id = psv.view_id
  AND s.size_name = 'Quince ' || d.size_label AND v.name IN ('Quince Version 1 (duster)');

UPDATE pattern_size_view psv SET length = d.val
FROM unnest(ARRAY['0', '2', '4', '6', '8', '10', '12', '14', '16', '18', '20', '22', '24', '26']::text[], ARRAY[27.5, 27.75, 28, 28.25, 28.5, 28.75, 29, 29.25, 29.5, 29.25, 29.5, 29.75, 30, 30.25]::numeric[]) AS d (size_label, val), size s, view v
WHERE s.size_id = psv.size_id AND v.view_id = psv.view_id
  AND s.size_name = 'Quince ' || d.size_label AND v.name IN ('Quince Version 2 (jacket)');

-- Mile End Sweatshirt

INSERT INTO pattern_size_view (size_id, view_id, bust, waist, length, sleeve_length, bicep)
SELECT s.size_id, v.view_id, d.bust::numeric, d.waist::numeric, d.length::numeric, d.sleeve_length::numeric, d.bicep::numeric
FROM (VALUES
  ('0 (0-20)',41.8,41.5,20,27.5,14.2),
  ('2 (0-20)',42.8,42.5,20.3,27.7,14.6),
  ('4 (0-20)',43.8,43.5,20.5,27.9,15),
  ('6 (0-20)',44.8,44.5,20.8,28.1,15.5),
  ('8 (0-20)',45.8,45.5,21,28.3,16),
  ('10 (0-20)',47.3,47,21.3,28.5,16.7),
  ('12 (0-20)',48.8,48.5,21.5,28.7,17.5),
  ('14 (0-20)',50.8,50.5,21.8,29.1,18.4),
  ('16 (0-20)',52.8,52.5,22,29.4,19.3),
  ('18 (0-20)',54.8,54.5,22.3,29.7,20.2),
  ('20 (0-20)',56.8,56.5,22.5,30,21.1),
  ('14 (14-32)',51.3,51.3,22.2,28.8,18.1),
  ('16 (14-32)',53.3,53.3,22.6,29.1,18.9),
  ('18 (14-32)',55.3,55,23,29.4,19.8),
  ('20 (14-32)',57.3,57.3,23.3,29.7,20.7),
  ('22 (14-32)',59.3,59.3,23.7,30,21.6),
  ('24 (14-32)',61.3,61.3,24.1,30.3,22.5),
  ('26 (14-32)',63.3,63.3,24.5,30.6,23.4),
  ('28 (14-32)',65.3,65.3,24.8,30.9,24.3),
  ('30 (14-32)',67.3,67.3,25.2,31.2,25.1),
  ('32 (14-32)',69.3,69.3,25.6,31.5,26)
) AS d (size_label, bust, waist, length, sleeve_length, bicep)
JOIN pattern p ON p.name = 'Mile End Sweatshirt'
JOIN size s ON s.pattern_id = p.pattern_id AND s.size_name = 'Mile End ' || d.size_label
JOIN view v ON v.pattern_id = p.pattern_id;

-- Belle Woven Dress

INSERT INTO pattern_size_view (size_id, view_id, bust, waist, hip, shoulder, sleeve_length, hem_circumference)
SELECT s.size_id, v.view_id, d.bust::numeric, d.waist::numeric, d.hip::numeric, d.shoulder::numeric, d.sleeve_length::numeric, d.hem_circumference::numeric
FROM (VALUES
  ('4',39.75,25.625,53.125,13.5,19,76),
  ('6',41.75,27.5,55.125,14,19.25,78),
  ('8',43.75,29.5,57.125,14.5,19.5,79.875),
  ('10',45.625,31.5,59,15,19.625,81.875),
  ('12',47.625,33.5,61,15.375,19.875,83.875),
  ('14',49.625,35.375,63,15.875,20.125,85.875),
  ('16',51.625,37.375,65,16.375,20.375,87.75)
) AS d (size_label, bust, waist, hip, shoulder, sleeve_length, hem_circumference)
JOIN pattern p ON p.name = 'Belle Woven Dress'
JOIN size s ON s.pattern_id = p.pattern_id AND s.size_name = 'Belle ' || d.size_label
JOIN view v ON v.pattern_id = p.pattern_id;

-- Genra Shirt

INSERT INTO pattern_size_view (size_id, view_id, bust, sleeve_length, bicep, hem_circumference)
SELECT s.size_id, v.view_id, d.bust::numeric, d.sleeve_length::numeric, d.bicep::numeric, d.hem_circumference::numeric
FROM (VALUES
  ('XS (DD 0)',42,20.625,18.25,43.25),
  ('S (DD 4)',44.5,20.625,19,45.75),
  ('M (DD 8)',46.5,20.625,19.75,47.5),
  ('L (DD 12)',48.5,20.75,20.5,49.75),
  ('XL (DD 16)',51.5,20.75,21.375,52.75),
  ('XXL (DD 20)',55.5,20.875,22.125,56.75),
  ('1X (JJ 16)',54.5,21.5,23.25,55.5),
  ('2X (JJ 20)',58.5,21.625,24.5,59.5),
  ('3X (JJ 24)',63,21.625,26.125,64),
  ('4X (JJ 28)',68.75,21.75,28.5,69.75),
  ('5X (JJ 32)',74.5,21.875,30.75,75.5)
) AS d (size_label, bust, sleeve_length, bicep, hem_circumference)
JOIN pattern p ON p.name = 'Genra Shirt'
JOIN size s ON s.pattern_id = p.pattern_id AND s.size_name = 'Genra ' || d.size_label
JOIN view v ON v.pattern_id = p.pattern_id;

UPDATE pattern_size_view psv SET length = d.val
FROM unnest(ARRAY['XS (DD 0)', 'S (DD 4)', 'M (DD 8)', 'L (DD 12)', 'XL (DD 16)', 'XXL (DD 20)', '1X (JJ 16)', '2X (JJ 20)', '3X (JJ 24)', '4X (JJ 28)', '5X (JJ 32)']::text[], ARRAY[27.75, 28, 28.25, 28.5, 28.75, 29, 29.75, 30, 30.25, 30.5, 30.75]::numeric[]) AS d (size_label, val), size s, view v
WHERE s.size_id = psv.size_id AND v.view_id = psv.view_id
  AND s.size_name = 'Genra ' || d.size_label AND v.name IN ('Genra View A (shirt)');

UPDATE pattern_size_view psv SET length = d.val
FROM unnest(ARRAY['XS (DD 0)', 'S (DD 4)', 'M (DD 8)', 'L (DD 12)', 'XL (DD 16)', 'XXL (DD 20)', '1X (JJ 16)', '2X (JJ 20)', '3X (JJ 24)', '4X (JJ 28)', '5X (JJ 32)']::text[], ARRAY[50.25, 50.5, 50.75, 51, 51.25, 51.5, 52.25, 52.5, 52.75, 53, 53.25]::numeric[]) AS d (size_label, val), size s, view v
WHERE s.size_id = psv.size_id AND v.view_id = psv.view_id
  AND s.size_name = 'Genra ' || d.size_label AND v.name IN ('Genra View B (dress)');

-- Worship Jeans

INSERT INTO pattern_size_view (size_id, view_id, waist, hip, inseam, front_rise, back_rise, thigh)
SELECT s.size_id, v.view_id, d.waist::numeric, d.hip::numeric, d.inseam::numeric, d.front_rise::numeric, d.back_rise::numeric, d.thigh::numeric
FROM (VALUES
  ('0 DD',26.25,36,29,8.625,13,21.625),
  ('2 DD',27.75,37.5,29,8.75,13.25,22.625),
  ('4 DD',28.75,38.5,29,8.875,13.375,23.375),
  ('6 DD',29.75,39.5,29,9,13.5,24),
  ('8 DD',30.75,40.5,29,9.25,13.75,24.5),
  ('10 DD',31.75,41.5,29,9.375,14,25.25),
  ('12 DD',32.75,42.5,29,9.5,14.125,25.875),
  ('14 DD',34.25,44,29,9.625,14.375,26.875),
  ('16 DD',35.75,45.5,29,9.875,14.625,27.875),
  ('18 DD',37.75,47.5,29,10.125,14.875,29.25),
  ('20 DD',39.75,49.5,29,10.25,15.125,30.5),
  ('16 JJ',38.375,46.375,29.25,9.5,14.125,27.75),
  ('18 JJ',40.5,48.25,29.25,9.75,14.5,29.125),
  ('20 JJ',42.5,50.25,29.25,10,14.75,30.375),
  ('22 JJ',44.5,52.375,29.25,10.25,15,31.75),
  ('24 JJ',46.5,54.5,29.25,10.5,15.25,33.125),
  ('26 JJ',48.5,57,29.25,10.75,15.5,34.625),
  ('28 JJ',50.75,59.375,29.375,11,15.875,36.125),
  ('30 JJ',53,61.875,29.375,11.125,16.25,37.75),
  ('32 JJ',55.125,64.25,29.5,11.375,16.5,39.25),
  ('34 JJ',57.375,66.75,29.5,11.625,16.875,40.75)
) AS d (size_label, waist, hip, inseam, front_rise, back_rise, thigh)
JOIN pattern p ON p.name = 'Worship Jeans'
JOIN size s ON s.pattern_id = p.pattern_id AND s.size_name = 'Worship ' || d.size_label
JOIN view v ON v.pattern_id = p.pattern_id;

UPDATE pattern_size_view psv SET leg_opening = d.val
FROM unnest(ARRAY['0 DD', '2 DD', '4 DD', '6 DD', '8 DD', '10 DD', '12 DD', '14 DD', '16 DD', '18 DD', '20 DD', '16 JJ', '18 JJ', '20 JJ', '22 JJ', '24 JJ', '26 JJ', '28 JJ', '30 JJ', '32 JJ', '34 JJ']::text[], ARRAY[12.5, 13, 13.5, 14, 14.5, 15, 15.5, 16, 16.5, 17, 17.5, 17.125, 17.875, 18.625, 19.375, 20.125, 20.875, 21.625, 22.375, 23.125, 23.875]::numeric[]) AS d (size_label, val), size s, view v
WHERE s.size_id = psv.size_id AND v.view_id = psv.view_id
  AND s.size_name = 'Worship ' || d.size_label AND v.name IN ('Worship View A (straight leg)');

UPDATE pattern_size_view psv SET leg_opening = d.val
FROM unnest(ARRAY['0 DD', '2 DD', '4 DD', '6 DD', '8 DD', '10 DD', '12 DD', '14 DD', '16 DD', '18 DD', '20 DD', '16 JJ', '18 JJ', '20 JJ', '22 JJ', '24 JJ', '26 JJ', '28 JJ', '30 JJ', '32 JJ', '34 JJ']::text[], ARRAY[20.25, 20.75, 21.25, 21.75, 22.25, 22.75, 23.25, 23.75, 24.25, 24.75, 25.25, 24.75, 25.5, 26.25, 27, 27.75, 28.5, 29.25, 30, 30.75, 31.5]::numeric[]) AS d (size_label, val), size s, view v
WHERE s.size_id = psv.size_id AND v.view_id = psv.view_id
  AND s.size_name = 'Worship ' || d.size_label AND v.name IN ('Worship View B (flare leg)');

-- Peppermint Wrap Skirt

INSERT INTO pattern_size_view (size_id, view_id, waist, hip, length)
SELECT s.size_id, v.view_id, d.waist::numeric, d.hip::numeric, d.length::numeric
FROM (VALUES
  ('A',24,34.875,30.5),
  ('B',26,36.75,30.75),
  ('C',28,38.75,30.875),
  ('D',29.875,40.75,31.125),
  ('E',31.875,42.75,31.25),
  ('F',33.875,44.625,31.5),
  ('G',36.75,47.625,31.75),
  ('H',39.75,50.625,31.875),
  ('I',42.75,53.5,32.125),
  ('J',45.625,56.5,32.25)
) AS d (size_label, waist, hip, length)
JOIN pattern p ON p.name = 'Peppermint Wrap Skirt'
JOIN size s ON s.pattern_id = p.pattern_id AND s.size_name = 'Peppermint Wrap Skirt ' || d.size_label
JOIN view v ON v.pattern_id = p.pattern_id;

-- Jasika Blazer

INSERT INTO pattern_size_view (size_id, view_id, bust, waist, hip, length, shoulder, sleeve_length, bicep)
SELECT s.size_id, v.view_id, d.bust::numeric, d.waist::numeric, d.hip::numeric, d.length::numeric, d.shoulder::numeric, d.sleeve_length::numeric, d.bicep::numeric
FROM (VALUES
  ('0',35,30.5,36.25,26.5,14.75,23.75,11.5),
  ('2',36,31.5,37.25,26.75,15,23.875,11.875),
  ('4',37,32.5,38.25,27,15.25,24,12.25),
  ('6',38,33.5,39.25,27.125,15.5,24.125,12.625),
  ('8',39,34.5,40.25,27.25,15.75,24.25,13),
  ('10',40.5,36,41.75,27.5,16,24.375,13.5),
  ('12',42,37.5,43.25,27.7,16.375,24.5,14),
  ('14',44,39.5,45.25,27.875,16.75,24.625,14.5),
  ('16',46,41.5,47.25,28,17.25,24.75,15),
  ('18',48,43.5,49.25,28.25,17.75,24.875,15.75),
  ('20',50,45.5,51.25,28.4,18.25,25,16.25)
) AS d (size_label, bust, waist, hip, length, shoulder, sleeve_length, bicep)
JOIN pattern p ON p.name = 'Jasika Blazer'
JOIN size s ON s.pattern_id = p.pattern_id AND s.size_name = 'Jasika ' || d.size_label
JOIN view v ON v.pattern_id = p.pattern_id;

-- June Shorts & Pants

INSERT INTO pattern_size_view (size_id, view_id, waist, hip, front_rise, back_rise, thigh)
SELECT s.size_id, v.view_id, d.waist::numeric, d.hip::numeric, d.front_rise::numeric, d.back_rise::numeric, d.thigh::numeric
FROM (VALUES
  ('0',31.5,35.8,9.8,14.4,21.5),
  ('2',32.5,36.8,10.1,14.4,22.3),
  ('4',33.5,37.8,10.4,15.1,23),
  ('6',34.5,38.8,10.8,15.4,23.8),
  ('8',35.5,39.8,11.1,15.8,24.5),
  ('10',37,40.3,11.4,16.1,25.5),
  ('12',38.5,41.8,11.8,16.5,26.5),
  ('14',40.5,43.8,12.1,16.9,27.7),
  ('16',42.5,45.8,12.4,17.3,28.9),
  ('18',44.5,47.8,12.8,17.6,30.1),
  ('20',46.5,49.8,13.1,18,31.3),
  ('22',48.5,51.8,13.5,18.4,32.5),
  ('24',50.5,53.8,13.8,18.8,33.6),
  ('26',52.5,55.8,14.1,19.1,34.9),
  ('28',54.5,57.8,14.5,19.5,36),
  ('30',56.5,59.8,14.9,19.9,37.3),
  ('32',58.5,61.8,15.3,20.1,38.4),
  ('34',60.5,63.8,15.6,20.5,39.6)
) AS d (size_label, waist, hip, front_rise, back_rise, thigh)
JOIN pattern p ON p.name = 'June Shorts & Pants'
JOIN size s ON s.pattern_id = p.pattern_id AND s.size_name = 'June ' || d.size_label
JOIN view v ON v.pattern_id = p.pattern_id;

UPDATE pattern_size_view psv SET inseam = 3 FROM view v
WHERE v.view_id = psv.view_id AND v.name IN ('June View A (petal shorts)', 'June View B (shorts)');

UPDATE pattern_size_view psv SET inseam = 26 FROM view v
WHERE v.view_id = psv.view_id AND v.name IN ('June View C (wide-leg pants)');

-- Mave Skirt

INSERT INTO pattern_size_view (size_id, view_id, waist, hip)
SELECT s.size_id, v.view_id, d.waist::numeric, d.hip::numeric
FROM (VALUES
  ('0',37,42),
  ('2',38,43),
  ('4',39,44),
  ('6',40,45),
  ('8',41,46),
  ('10',42.5,47.5),
  ('12',44,49),
  ('14',45.5,50.5),
  ('16',47.5,52.5),
  ('18',49.5,54.5)
) AS d (size_label, waist, hip)
JOIN pattern p ON p.name = 'Mave Skirt'
JOIN size s ON s.pattern_id = p.pattern_id AND s.size_name = 'Mave ' || d.size_label
JOIN view v ON v.pattern_id = p.pattern_id;

UPDATE pattern_size_view psv SET length = 20 FROM view v
WHERE v.view_id = psv.view_id AND v.name IN ('Mave Mini');

UPDATE pattern_size_view psv SET length = 28.5 FROM view v
WHERE v.view_id = psv.view_id AND v.name IN ('Mave Midi');

UPDATE pattern_size_view psv SET length = 37 FROM view v
WHERE v.view_id = psv.view_id AND v.name IN ('Mave Maxi');

-- West End Jacket

INSERT INTO pattern_size_view (size_id, view_id, bust, hip, length, bicep)
SELECT s.size_id, v.view_id, d.bust::numeric, d.hip::numeric, d.length::numeric, d.bicep::numeric
FROM (VALUES
  ('A',40.125,40.125,23.5,15.125),
  ('B',41.75,41.75,23.5,15.5),
  ('C',43.75,43.75,23.5,16),
  ('D',45.625,45.625,23.5,16.625),
  ('E',47.625,47.625,23.5,17.25),
  ('F',49.625,49.625,23.5,17.875),
  ('G',51.625,51.625,23.5,19),
  ('H',53.875,53.875,23.5,19.625),
  ('I',56.25,56.25,23.5,20.375),
  ('J',58.625,58.625,23.5,21.125),
  ('K',61,61,23.5,22),
  ('L',63.375,63.375,23.5,22.75),
  ('M',65.75,65.75,23.5,23.5)
) AS d (size_label, bust, hip, length, bicep)
JOIN pattern p ON p.name = 'West End Jacket'
JOIN size s ON s.pattern_id = p.pattern_id AND s.size_name = 'West End ' || d.size_label
JOIN view v ON v.pattern_id = p.pattern_id;

-- Wildwood Jacket & Vest

INSERT INTO pattern_size_view (size_id, view_id, bust, hip)
SELECT s.size_id, v.view_id, d.bust::numeric, d.hip::numeric
FROM (VALUES
  ('0',36.3,37.6),
  ('2',37.3,38.2),
  ('4',38.3,39.6),
  ('6',39.3,40.4),
  ('8',40.3,41.6),
  ('10',41.8,42.8),
  ('12',43.3,44.4),
  ('14',45.3,46.4),
  ('16',47.3,48.4),
  ('18',49.3,50.4),
  ('20',51.3,52.4),
  ('22',53.3,54.4),
  ('24',55.3,56.4),
  ('26',57.3,58.4),
  ('28',59.3,60.4),
  ('30',61.3,62.4),
  ('32',63.3,64.4),
  ('34',65.3,66.4)
) AS d (size_label, bust, hip)
JOIN pattern p ON p.name = 'Wildwood Jacket & Vest'
JOIN size s ON s.pattern_id = p.pattern_id AND s.size_name = 'Wildwood ' || d.size_label
JOIN view v ON v.pattern_id = p.pattern_id;

UPDATE pattern_size_view psv SET length = d.val
FROM unnest(ARRAY['0', '2', '4', '6', '8', '10', '12', '14', '16', '18', '20', '22', '24', '26', '28', '30', '32', '34']::text[], ARRAY[23.1, 23.4, 23.6, 23.9, 24.1, 24.4, 24.6, 24.9, 25.1, 25.4, 25.6, 25.9, 26.1, 26.4, 26.6, 26.9, 27.1, 27.4]::numeric[]) AS d (size_label, val), size s, view v
WHERE s.size_id = psv.size_id AND v.view_id = psv.view_id
  AND s.size_name = 'Wildwood ' || d.size_label AND v.name IN ('Wildwood View A vest, high-hip length', 'Wildwood View B jacket, high-hip length');

UPDATE pattern_size_view psv SET length = d.val
FROM unnest(ARRAY['0', '2', '4', '6', '8', '10', '12', '14', '16', '18', '20', '22', '24', '26', '28', '30', '32', '34']::text[], ARRAY[26.6, 26.9, 27.1, 27.4, 27.6, 27.9, 28.1, 28.4, 28.6, 28.9, 29.1, 29.4, 29.6, 29.9, 30.1, 30.4, 30.6, 30.9]::numeric[]) AS d (size_label, val), size s, view v
WHERE s.size_id = psv.size_id AND v.view_id = psv.view_id
  AND s.size_name = 'Wildwood ' || d.size_label AND v.name IN ('Wildwood View A vest, low-hip length', 'Wildwood View B jacket, low-hip length');

UPDATE pattern_size_view psv SET length = d.val
FROM unnest(ARRAY['0', '2', '4', '6', '8', '10', '12', '14', '16', '18', '20', '22', '24', '26', '28', '30', '32', '34']::text[], ARRAY[32.1, 32.4, 32.6, 32.9, 33.1, 33.4, 33.6, 33.9, 34.1, 34.4, 34.6, 34.9, 35.1, 35.4, 35.6, 35.9, 36.1, 36.4]::numeric[]) AS d (size_label, val), size s, view v
WHERE s.size_id = psv.size_id AND v.view_id = psv.view_id
  AND s.size_name = 'Wildwood ' || d.size_label AND v.name IN ('Wildwood View A vest, mid-thigh length', 'Wildwood View B jacket, mid-thigh length');

UPDATE pattern_size_view psv SET shoulder = d.val
FROM unnest(ARRAY['0', '2', '4', '6', '8', '10', '12', '14', '16', '18', '20', '22', '24', '26', '28', '30', '32', '34']::text[], ARRAY[3.2, 3.3, 3.4, 3.4, 3.5, 3.6, 3.7, 3.9, 4.1, 4.3, 4.5, 4.7, 4.9, 5, 5.2, 5.4, 5.6, 5.8]::numeric[]) AS d (size_label, val), size s, view v
WHERE s.size_id = psv.size_id AND v.view_id = psv.view_id
  AND s.size_name = 'Wildwood ' || d.size_label AND v.name IN ('Wildwood View A vest, high-hip length', 'Wildwood View A vest, low-hip length', 'Wildwood View A vest, mid-thigh length');

UPDATE pattern_size_view psv SET shoulder = d.val
FROM unnest(ARRAY['0', '2', '4', '6', '8', '10', '12', '14', '16', '18', '20', '22', '24', '26', '28', '30', '32', '34']::text[], ARRAY[3.7, 3.8, 3.9, 3.9, 4, 4.1, 4.2, 4.4, 4.6, 4.8, 5, 5.1, 5.4, 5.5, 5.7, 5.9, 6.1, 6.2]::numeric[]) AS d (size_label, val), size s, view v
WHERE s.size_id = psv.size_id AND v.view_id = psv.view_id
  AND s.size_name = 'Wildwood ' || d.size_label AND v.name IN ('Wildwood View B jacket, high-hip length', 'Wildwood View B jacket, low-hip length', 'Wildwood View B jacket, mid-thigh length');

UPDATE pattern_size_view psv SET sleeve_length = d.val
FROM unnest(ARRAY['0', '2', '4', '6', '8', '10', '12', '14', '16', '18', '20', '22', '24', '26', '28', '30', '32', '34']::text[], ARRAY[24.3, 24.4, 24.5, 24.6, 24.8, 24.9, 25, 25.1, 25.3, 25.4, 25.5, 25.6, 25.9, 26, 26.1, 26.3, 26.4, 26.5]::numeric[]) AS d (size_label, val), size s, view v
WHERE s.size_id = psv.size_id AND v.view_id = psv.view_id
  AND s.size_name = 'Wildwood ' || d.size_label AND v.name IN ('Wildwood View B jacket, high-hip length', 'Wildwood View B jacket, low-hip length', 'Wildwood View B jacket, mid-thigh length');

UPDATE pattern_size_view psv SET bicep = d.val
FROM unnest(ARRAY['0', '2', '4', '6', '8', '10', '12', '14', '16', '18', '20', '22', '24', '26', '28', '30', '32', '34']::text[], ARRAY[14.8, 15.4, 16, 16.5, 17.1, 17.8, 18.4, 19, 19.8, 20.5, 21.1, 21.9, 22.6, 23.3, 24, 24.8, 25.4, 26.1]::numeric[]) AS d (size_label, val), size s, view v
WHERE s.size_id = psv.size_id AND v.view_id = psv.view_id
  AND s.size_name = 'Wildwood ' || d.size_label AND v.name IN ('Wildwood View B jacket, high-hip length', 'Wildwood View B jacket, low-hip length', 'Wildwood View B jacket, mid-thigh length');


-- Yardage. Each row lists '|'-separated views, roles and sizes that share the same
-- amount; unnest() expands them into one fabric_qty_needed row per combination.

INSERT INTO fabric_qty_needed (pattern_size_view_id, fabric_requirement_id, fabric_width, yards_needed, meters_needed)
SELECT psv.pattern_size_view_id, fr.fabric_requirement_id, d.width::numeric, d.yards, d.meters
FROM (VALUES
  ('Reggie','View A','Main fabric',45,'0|2|4',3.75,3.4),
  ('Reggie','View A','Main fabric',45,'6|8',3.875,3.6),
  ('Reggie','View A','Main fabric',45,'10|12|14|16',4,3.7),
  ('Reggie','View A','Main fabric',45,'18|20',4.125,3.8),
  ('Reggie','View A','Main fabric',45,'22|24',4.25,3.9),
  ('Reggie','View A','Main fabric',45,'26',4.375,4),
  ('Reggie','View A','Main fabric',60,'0|2|4|6',3.375,3.1),
  ('Reggie','View A','Main fabric',60,'8|10|12|14|16',3.5,3.2),
  ('Reggie','View A','Main fabric',60,'18|20|22',3.75,3.4),
  ('Reggie','View A','Main fabric',60,'24|26',3.875,3.6),
  ('Reggie','View A','Interfacing',NULL,'0|2|4|6|8|10|12|14|16|18|20|22|24|26',1,0.91),
  ('Quince','Version 1 (duster)','Main fabric',45,'0',3.5,3.2),
  ('Quince','Version 1 (duster)','Main fabric',45,'2|4|6|8',3.625,3.3),
  ('Quince','Version 1 (duster)','Main fabric',45,'10|12',3.75,3.4),
  ('Quince','Version 1 (duster)','Main fabric',45,'14|16|18',4.125,3.8),
  ('Quince','Version 1 (duster)','Main fabric',45,'20|22|24|26',4.25,3.9),
  ('Quince','Version 1 (duster)','Main fabric',60,'0|2|4|6',2.625,2.4),
  ('Quince','Version 1 (duster)','Main fabric',60,'8|10|12',2.75,2.5),
  ('Quince','Version 1 (duster)','Main fabric',60,'14|16|18|20',3.875,3.6),
  ('Quince','Version 1 (duster)','Main fabric',60,'22|24|26',4,3.7),
  ('Quince','Version 2 (jacket)','Main fabric',45,'0|2|4|6',3,2.7),
  ('Quince','Version 2 (jacket)','Main fabric',45,'8|10|12',3.125,2.9),
  ('Quince','Version 2 (jacket)','Main fabric',45,'14',3.25,3),
  ('Quince','Version 2 (jacket)','Main fabric',45,'16|18|20|22',3.375,3.1),
  ('Quince','Version 2 (jacket)','Main fabric',45,'24|26',3.5,3.2),
  ('Quince','Version 2 (jacket)','Main fabric',60,'0|2',2.125,2),
  ('Quince','Version 2 (jacket)','Main fabric',60,'4|6|8|10|12',2.25,2.1),
  ('Quince','Version 2 (jacket)','Main fabric',60,'14|16',3,2.7),
  ('Quince','Version 2 (jacket)','Main fabric',60,'18|20|22|24',3.125,2.9),
  ('Quince','Version 2 (jacket)','Main fabric',60,'26',3.25,3),
  ('Mile End','View A (crewneck)|View B (crewneck with gathered band)','Main fabric',58,'0 (0-20)|2 (0-20)|4 (0-20)|6 (0-20)|8 (0-20)',1.5,1.4),
  ('Mile End','View A (crewneck)|View B (crewneck with gathered band)','Main fabric',58,'10 (0-20)|12 (0-20)|14 (0-20)',1.75,1.6),
  ('Mile End','View A (crewneck)|View B (crewneck with gathered band)','Main fabric',58,'16 (0-20)|18 (0-20)|20 (0-20)',2,1.85),
  ('Mile End','View A (crewneck)|View B (crewneck with gathered band)','Main fabric',58,'14 (14-32)|16 (14-32)|18 (14-32)',1.75,1.6),
  ('Mile End','View A (crewneck)|View B (crewneck with gathered band)','Main fabric',58,'20 (14-32)|22 (14-32)|24 (14-32)|26 (14-32)|28 (14-32)|30 (14-32)|32 (14-32)',2,1.85),
  ('Mile End','View C (hoodie with pocket)','Main fabric',58,'0 (0-20)|2 (0-20)|4 (0-20)|6 (0-20)|8 (0-20)',1.75,1.6),
  ('Mile End','View C (hoodie with pocket)','Main fabric',58,'10 (0-20)|12 (0-20)|14 (0-20)',2,1.85),
  ('Mile End','View C (hoodie with pocket)','Main fabric',58,'16 (0-20)|18 (0-20)|20 (0-20)|14 (14-32)|16 (14-32)|18 (14-32)|20 (14-32)|22 (14-32)',2.25,2),
  ('Mile End','View C (hoodie with pocket)','Main fabric',58,'24 (14-32)|26 (14-32)',2.5,2.3),
  ('Mile End','View C (hoodie with pocket)','Main fabric',58,'28 (14-32)|30 (14-32)|32 (14-32)',2.75,2.5),
  ('Mile End','View B (crewneck with gathered band)','Contrast',NULL,'0 (0-20)|2 (0-20)|4 (0-20)|6 (0-20)|8 (0-20)|10 (0-20)|12 (0-20)|14 (0-20)|16 (0-20)|18 (0-20)|20 (0-20)|14 (14-32)|16 (14-32)|18 (14-32)|20 (14-32)|22 (14-32)|24 (14-32)|26 (14-32)|28 (14-32)|30 (14-32)|32 (14-32)',0.25,0.25),
  ('Belle','View A','Main fabric',58,'4|6|8|10|12|14|16',3.5,3.3),
  ('Belle','View A','Interfacing',36,'4|6|8|10|12|14|16',0.28,0.25),
  ('Genra','View A (shirt)','Main fabric',45,'XS (DD 0)|S (DD 4)|M (DD 8)',2.625,2.4),
  ('Genra','View A (shirt)','Main fabric',45,'L (DD 12)|XL (DD 16)|XXL (DD 20)',2.875,2.6),
  ('Genra','View A (shirt)','Main fabric',45,'1X (JJ 16)|2X (JJ 20)',3,2.7),
  ('Genra','View A (shirt)','Main fabric',45,'3X (JJ 24)|4X (JJ 28)|5X (JJ 32)',4,3.7),
  ('Genra','View A (shirt)','Main fabric',58,'XS (DD 0)|S (DD 4)|M (DD 8)|L (DD 12)|XL (DD 16)|XXL (DD 20)',2,1.8),
  ('Genra','View A (shirt)','Main fabric',58,'1X (JJ 16)|2X (JJ 20)',2.25,2.1),
  ('Genra','View A (shirt)','Main fabric',58,'3X (JJ 24)|4X (JJ 28)|5X (JJ 32)',2.875,2.6),
  ('Genra','View B (dress)','Main fabric',45,'XS (DD 0)|S (DD 4)|M (DD 8)',3.5,3.2),
  ('Genra','View B (dress)','Main fabric',45,'L (DD 12)|XL (DD 16)|XXL (DD 20)|1X (JJ 16)|2X (JJ 20)',4.375,4),
  ('Genra','View B (dress)','Main fabric',45,'3X (JJ 24)|4X (JJ 28)|5X (JJ 32)',5.25,4.8),
  ('Genra','View B (dress)','Main fabric',58,'XS (DD 0)|S (DD 4)|M (DD 8)',2.5,2.3),
  ('Genra','View B (dress)','Main fabric',58,'L (DD 12)|XL (DD 16)|XXL (DD 20)',3.375,3.1),
  ('Genra','View B (dress)','Main fabric',58,'1X (JJ 16)|2X (JJ 20)',3.25,3),
  ('Genra','View B (dress)','Main fabric',58,'3X (JJ 24)|4X (JJ 28)|5X (JJ 32)',4.5,4.1),
  ('Genra','View A (shirt)|View B (dress)','Interfacing',NULL,'XS (DD 0)|S (DD 4)|M (DD 8)|L (DD 12)|XL (DD 16)|XXL (DD 20)|1X (JJ 16)|2X (JJ 20)|3X (JJ 24)|4X (JJ 28)|5X (JJ 32)',0.5,0.46),
  ('Worship','View A (straight leg)|View B (flare leg)','Main fabric',30,'0 DD|2 DD|4 DD|6 DD',2.75,2.5),
  ('Worship','View A (straight leg)|View B (flare leg)','Main fabric',30,'8 DD|10 DD|12 DD',3.75,3.4),
  ('Worship','View A (straight leg)|View B (flare leg)','Main fabric',30,'14 DD|16 DD|18 DD|20 DD|16 JJ|18 JJ|20 JJ|22 JJ|24 JJ|26 JJ',4.5,4.1),
  ('Worship','View A (straight leg)|View B (flare leg)','Main fabric',30,'28 JJ|30 JJ|32 JJ|34 JJ',4.75,4.3),
  ('Worship','View A (straight leg)|View B (flare leg)','Main fabric',58,'0 DD|2 DD|4 DD|6 DD',1.5,1.4),
  ('Worship','View A (straight leg)|View B (flare leg)','Main fabric',58,'8 DD|10 DD|12 DD',2,1.8),
  ('Worship','View A (straight leg)|View B (flare leg)','Main fabric',58,'14 DD|16 DD|18 DD|20 DD|16 JJ|18 JJ|20 JJ|22 JJ|24 JJ|26 JJ',2.25,2.1),
  ('Worship','View A (straight leg)|View B (flare leg)','Main fabric',58,'28 JJ|30 JJ|32 JJ|34 JJ',2.375,2.2),
  ('Worship','View A (straight leg)|View B (flare leg)','Interfacing|Pocketing',NULL,'0 DD|2 DD|4 DD|6 DD|8 DD|10 DD|12 DD|14 DD|16 DD|18 DD|20 DD|16 JJ|18 JJ|20 JJ|22 JJ|24 JJ|26 JJ|28 JJ|30 JJ|32 JJ|34 JJ',0.5,0.46),
  ('Peppermint Wrap Skirt','View A','Main fabric',45,'A',2.1,1.9),
  ('Peppermint Wrap Skirt','View A','Main fabric',45,'B',2.3,2.1),
  ('Peppermint Wrap Skirt','View A','Main fabric',45,'C',2.4,2.2),
  ('Peppermint Wrap Skirt','View A','Main fabric',45,'D',2.5,2.3),
  ('Peppermint Wrap Skirt','View A','Main fabric',45,'E',2.8,2.5),
  ('Peppermint Wrap Skirt','View A','Main fabric',45,'F',2.9,2.6),
  ('Peppermint Wrap Skirt','View A','Main fabric',45,'G|H|I|J',3,2.7),
  ('Peppermint Wrap Skirt','View A','Main fabric',60,'A|B|C',1.9,1.7),
  ('Peppermint Wrap Skirt','View A','Main fabric',60,'D|E|F|G',2,1.8),
  ('Peppermint Wrap Skirt','View A','Main fabric',60,'H',2.1,1.9),
  ('Peppermint Wrap Skirt','View A','Main fabric',60,'I',2.4,2.2),
  ('Peppermint Wrap Skirt','View A','Main fabric',60,'J',2.7,2.4),
  ('Jasika','View A (flap pockets)|View B (welt pockets)','Main fabric',45,'0|2|4|6|8',2.5,2.3),
  ('Jasika','View A (flap pockets)|View B (welt pockets)','Main fabric',45,'10|12|14',2.75,2.5),
  ('Jasika','View A (flap pockets)|View B (welt pockets)','Main fabric',45,'16|18|20',3,2.75),
  ('Jasika','View A (flap pockets)|View B (welt pockets)','Main fabric',58,'0|2|4|6|8',1.75,1.6),
  ('Jasika','View A (flap pockets)|View B (welt pockets)','Main fabric',58,'10|12|14',2,1.85),
  ('Jasika','View A (flap pockets)|View B (welt pockets)','Main fabric',58,'16|18|20',2.25,2),
  ('Jasika','View A (flap pockets)|View B (welt pockets)','Lining',45,'0|2|4|6|8',1.5,1.4),
  ('Jasika','View A (flap pockets)|View B (welt pockets)','Lining',45,'10|12|14|16|18|20',2.25,2),
  ('Jasika','View A (flap pockets)|View B (welt pockets)','Lining',58,'0|2|4|6|8|10|12|14',1.5,1.4),
  ('Jasika','View A (flap pockets)|View B (welt pockets)','Lining',58,'16|18|20',1.75,1.6),
  ('Jasika','View A (flap pockets)|View B (welt pockets)','Pocketing|Horsehair canvas',NULL,'0|2|4|6|8|10|12|14|16|18|20',0.25,0.25),
  ('Jasika','View A (flap pockets)|View B (welt pockets)','Weft interfacing',NULL,'0|2|4|6|8|10|12|14|16|18|20',1.5,1.4),
  ('Jasika','View A (flap pockets)|View B (welt pockets)','Knit interfacing',NULL,'0|2|4|6|8|10|12|14|16|18|20',1,0.8),
  ('June','View A (petal shorts)','Main fabric',57,'0|2|4|6|8',1.1,1),
  ('June','View A (petal shorts)','Main fabric',57,'10|12|14|16|18|20',1.4,1.3),
  ('June','View A (petal shorts)','Main fabric',57,'22|24',1.6,1.5),
  ('June','View A (petal shorts)','Main fabric',57,'26|28|30|32|34',1.8,1.6),
  ('June','View A (petal shorts)','Main fabric',45,'0|2|4|6|8',1.3,1.2),
  ('June','View A (petal shorts)','Main fabric',45,'10|12|14',1.6,1.5),
  ('June','View A (petal shorts)','Main fabric',45,'16|18|20',1.9,1.7),
  ('June','View A (petal shorts)','Main fabric',45,'22|24|26|28|30|32|34',2.5,2.3),
  ('June','View B (shorts)','Main fabric',57,'0|2|4|6|8|10|12|14',1.3,1.2),
  ('June','View B (shorts)','Main fabric',57,'16|18|20',1.5,1.4),
  ('June','View B (shorts)','Main fabric',57,'22|24|26|28|30|32|34',1.8,1.6),
  ('June','View B (shorts)','Main fabric',45,'0|2|4|6|8|10|12|14',1.3,1.2),
  ('June','View B (shorts)','Main fabric',45,'16|18|20',1.6,1.5),
  ('June','View B (shorts)','Main fabric',45,'22|24|26|28|30|32|34',2,1.8),
  ('June','View C (wide-leg pants)','Main fabric',57,'0|2|4|6|8|10|12|14',2.5,2.3),
  ('June','View C (wide-leg pants)','Main fabric',57,'16|18|20',2.8,2.6),
  ('June','View C (wide-leg pants)','Main fabric',57,'22|24|26|28|30|32|34',3,2.7),
  ('June','View C (wide-leg pants)','Main fabric',45,'0|2|4|6|8',2.5,2.3),
  ('June','View C (wide-leg pants)','Main fabric',45,'10|12|14',2.7,2.5),
  ('June','View C (wide-leg pants)','Main fabric',45,'16|18|20',3,2.7),
  ('June','View C (wide-leg pants)','Main fabric',45,'22|24|26|28|30|32|34',3.5,3.2),
  ('June','View A (petal shorts)','Contrast',NULL,'0|2|4|6|8|10|12|14|16|18|20|22|24|26|28|30|32|34',0.5,0.5),
  ('Mave','Mini','Main fabric',54,'0|2|4|6|8|10|12|14|16|18',1.6,1.5),
  ('Mave','Midi','Main fabric',54,'0|2|4|6|8|10|12|14|16|18',2,1.8),
  ('Mave','Maxi','Main fabric',54,'0|2|4|6|8|10|12|14|16|18',2.5,2.3),
  ('Mave','Mini','Lining',54,'0|2|4|6|8|10|12|14|16|18',1.4,1.3),
  ('Mave','Midi','Lining',54,'0|2|4|6|8|10|12|14|16|18',1.7,1.6),
  ('Mave','Maxi','Lining',54,'0|2|4|6|8|10|12|14|16|18',2.2,2),
  ('West End','View A','Main fabric',60,'A|B|C|D|E',1.875,1.7),
  ('West End','View A','Main fabric',60,'F|G|H|I|J|K|L|M',2.5,2.3),
  ('West End','View A','Main fabric',45,'A|B|C|D|E',3,2.7),
  ('West End','View A','Main fabric',45,'F|G|H|I|J|K|L|M',3.625,3.3),
  ('Wildwood','View A vest, high-hip length','Outer fabric|Lining',57,'0|2|4|6',0.9,0.8),
  ('Wildwood','View A vest, high-hip length','Outer fabric|Lining',57,'8|10|12|14|16|18',1.4,1.3),
  ('Wildwood','View A vest, high-hip length','Outer fabric|Lining',57,'20|22|24|26|28|30|32|34',1.7,1.5),
  ('Wildwood','View A vest, low-hip length','Outer fabric|Lining',57,'0|2|4|6',1,0.9),
  ('Wildwood','View A vest, low-hip length','Outer fabric|Lining',57,'8|10|12|14|16|18',1.6,1.5),
  ('Wildwood','View A vest, low-hip length','Outer fabric|Lining',57,'20|22|24|26|28|30|32|34',2,1.8),
  ('Wildwood','View A vest, mid-thigh length','Outer fabric|Lining',57,'0|2|4|6',1.3,1.2),
  ('Wildwood','View A vest, mid-thigh length','Outer fabric|Lining',57,'8|10|12|14|16|18',1.9,1.8),
  ('Wildwood','View A vest, mid-thigh length','Outer fabric|Lining',57,'20|22|24|26|28|30|32|34',2.2,2),
  ('Wildwood','View A vest, high-hip length','Outer fabric|Lining',45,'0|2|4|6|8|10|12|14|16|18|20|22|24|26|28|30|32|34',1.8,1.6),
  ('Wildwood','View A vest, low-hip length','Outer fabric|Lining',45,'0|2|4|6|8|10|12|14|16|18|20|22|24|26|28|30|32|34',2,1.8),
  ('Wildwood','View A vest, mid-thigh length','Outer fabric|Lining',45,'0|2|4|6|8|10|12|14|16|18|20|22|24|26|28|30|32|34',2.5,2.3),
  ('Wildwood','View B jacket, high-hip length','Outer fabric|Lining',57,'0|2|4|6|8|10',1.6,1.4),
  ('Wildwood','View B jacket, high-hip length','Outer fabric|Lining',57,'12|14|16|18|20|22|24|26|28|30|32|34',2.5,2.3),
  ('Wildwood','View B jacket, low-hip length','Outer fabric|Lining',57,'0|2|4|6|8|10',1.7,1.5),
  ('Wildwood','View B jacket, low-hip length','Outer fabric|Lining',57,'12|14|16|18|20|22|24|26|28|30|32|34',2.7,2.5),
  ('Wildwood','View B jacket, mid-thigh length','Outer fabric|Lining',57,'0|2|4|6|8|10',2,1.8),
  ('Wildwood','View B jacket, mid-thigh length','Outer fabric|Lining',57,'12|14|16|18|20|22|24|26|28|30|32|34',3,2.8),
  ('Wildwood','View B jacket, high-hip length','Outer fabric|Lining',45,'0|2|4|6|8|10',2.2,2),
  ('Wildwood','View B jacket, high-hip length','Outer fabric|Lining',45,'12|14|16|18',2.5,2.3),
  ('Wildwood','View B jacket, high-hip length','Outer fabric|Lining',45,'20|22|24|26|28|30|32|34',3.3,3),
  ('Wildwood','View B jacket, low-hip length','Outer fabric|Lining',45,'0|2|4|6|8|10',2.5,2.3),
  ('Wildwood','View B jacket, low-hip length','Outer fabric|Lining',45,'12|14|16|18',2.7,2.5),
  ('Wildwood','View B jacket, low-hip length','Outer fabric|Lining',45,'20|22|24|26|28|30|32|34',3.5,3.2),
  ('Wildwood','View B jacket, mid-thigh length','Outer fabric|Lining',45,'0|2|4|6|8|10',2.8,2.6),
  ('Wildwood','View B jacket, mid-thigh length','Outer fabric|Lining',45,'12|14|16|18',3,2.8),
  ('Wildwood','View B jacket, mid-thigh length','Outer fabric|Lining',45,'20|22|24|26|28|30|32|34',3.8,3.5),
  ('Wildwood','View A vest, high-hip length|View A vest, low-hip length|View A vest, mid-thigh length|View B jacket, high-hip length|View B jacket, low-hip length|View B jacket, mid-thigh length','Batting',72,'0|2|4|6|8|10|12|14|16|18|20|22|24|26|28|30|32|34',2.5,2.29)
) AS d (short_name, views, roles, width, sizes, yards, meters)
CROSS JOIN LATERAL unnest(string_to_array(d.views, '|')) AS vl (view_label)
CROSS JOIN LATERAL unnest(string_to_array(d.roles, '|')) AS rl (role)
CROSS JOIN LATERAL unnest(string_to_array(d.sizes, '|')) AS sl (size_label)
JOIN size s ON s.size_name = d.short_name || ' ' || sl.size_label
JOIN view v ON v.pattern_id = s.pattern_id AND v.name = d.short_name || ' ' || vl.view_label
JOIN pattern_size_view psv ON psv.size_id = s.size_id AND psv.view_id = v.view_id
JOIN fabric_requirement fr ON fr.pattern_id = s.pattern_id AND fr.role = rl.role;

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
