# Sewing pattern SQL generator

These two files rebuild `sewing_patterns.sql` from the pattern data.

- `data.py`: the pattern data transcribed from the instruction PDFs (sizes, views, finished measurements, fabric requirements, recommended fabrics, yardage). Edit this file to fix or add data.
- `gen.py`: the table definitions, indexes and report views, plus the code that turns `data.py` into SQL inserts.

## Usage

Requires Python 3 (no extra packages). Keep both files in the same folder, then run:

```
python3 gen.py ../sewing_patterns.sql
```

The script prints row counts and writes the SQL file.

## Notes

- Lists in `data.py` follow each pattern's size order, so every measurement and yardage list must have one value per size. `gen.py` stops with an error if a list's length doesn't match.
- Size and view names in the database are the pattern's `short` name plus the label (e.g. `Worship 16 JJ`).
- To change a table or a view, edit the SQL text inside `gen.py` (the `DDL` and `TAIL` strings).
