import { useEffect, useMemo, useState } from 'react';
import { Link } from 'react-router-dom';
import { useApp } from '../app-state';
import { CATEGORY_ORDER, DIFFICULTY_ORDER, mainStructures } from '../logic';
import { supabase } from '../supabase';

interface Bar { label: string; value: number; detail?: string }

export default function Dashboard() {
  const { catalog } = useApp();
  const c = catalog!;
  const [notes, setNotes] = useState<{ total: number; priv: number; recent: { id: number; title: string; pattern: string; viewId: number | null; patternId: number; date: string; priv: boolean }[] } | null>(null);
  const [noteErr, setNoteErr] = useState<string | null>(null);

  useEffect(() => {
    (async () => {
      const { data, error } = await supabase
        .from('pattern_note')
        .select('pattern_note_id, pattern_id, view_id, title, is_private, updated_at')
        .order('updated_at', { ascending: false });
      if (error) return setNoteErr(error.message);
      setNotes({
        total: data.length,
        priv: data.filter((n) => n.is_private).length,
        recent: data.slice(0, 5).map((n) => ({
          id: n.pattern_note_id, title: n.title, patternId: n.pattern_id, viewId: n.view_id, priv: n.is_private,
          pattern: c.patterns.get(n.pattern_id)?.name ?? '',
          date: new Date(n.updated_at).toLocaleDateString(undefined, { month: 'short', day: 'numeric' }),
        })),
      });
    })();
  }, [c]);

  const stats = useMemo(() => {
    const patterns = [...c.patterns.values()];
    const countBy = (keys: string[], order?: string[]) => {
      const m = new Map<string, number>();
      keys.forEach((k) => m.set(k, (m.get(k) ?? 0) + 1));
      const bars = [...m].map(([label, value]) => ({ label, value }));
      return order
        ? bars.sort((a, b) => (order.indexOf(a.label) + 1 || 99) - (order.indexOf(b.label) + 1 || 99))
        : bars.sort((a, b) => b.value - a.value || a.label.localeCompare(b.label));
    };
    let sizes = 0;
    c.sizesByPattern.forEach((l) => (sizes += l.length));
    const inclusivity = patterns
      .map((p) => {
        const hips = (c.sizesByPattern.get(p.pattern_id) ?? []).map((s) => s.hip).filter((h): h is number => h != null);
        return { label: p.name, lo: Math.min(...hips), hi: Math.max(...hips) };
      })
      .filter((r) => Number.isFinite(r.lo))
      .sort((a, b) => b.hi - b.lo - (a.hi - a.lo));
    return {
      patterns: patterns.length,
      views: c.views.length,
      sizes,
      designers: new Set(patterns.map((p) => p.designer)).size,
      byCategory: countBy(patterns.map((p) => p.category), CATEGORY_ORDER),
      byStructure: countBy(patterns.flatMap((p) => mainStructures(c, p.pattern_id))),
      byDesigner: countBy(patterns.map((p) => p.designer)),
      byDifficulty: countBy(patterns.map((p) => p.difficulty_level ?? 'Not stated'), [...DIFFICULTY_ORDER, 'Not stated']),
      inclusivity,
    };
  }, [c]);

  return (
    <div className="dashboard">
      <div className="catalog-hero">
        <p className="eyebrow">Owner only</p>
        <h1>Library dashboard</h1>
        <p className="muted">What’s in the collection, and how far its sizes reach.</p>
      </div>

      <div className="kpis">
        <Kpi label="Patterns" value={stats.patterns} />
        <Kpi label="Views" value={stats.views} />
        <Kpi label="Sizes" value={stats.sizes} />
        <Kpi label="Designers" value={stats.designers} />
        <Kpi label="Notes" value={notes?.total} sub={notes ? `${notes.priv} private` : undefined} />
      </div>
      {noteErr && <p className="form-error">{noteErr}</p>}

      <div className="chart-grid">
        <BarChart title="Patterns by category" bars={stats.byCategory} unit="pattern" />
        <BarChart title="Patterns by main-fabric structure" bars={stats.byStructure} unit="pattern"
                  note="A pattern with both woven and knit options counts in each." />
        <BarChart title="Patterns by designer" bars={stats.byDesigner} unit="pattern" />
        <BarChart title="Patterns by difficulty" bars={stats.byDifficulty} unit="pattern" />
      </div>

      <RangeChart title="Size inclusivity: body hip range per pattern" rows={stats.inclusivity} />

      <section className="panel">
        <div className="panel-head"><h2>Recently edited notes</h2></div>
        {!notes ? <p className="muted">Loading…</p> : notes.recent.length === 0 ? <p className="muted">No notes yet.</p> : (
          <ul className="recent-notes">
            {notes.recent.map((n) => {
              const viewId = n.viewId ?? c.views.find((v) => v.pattern_id === n.patternId)?.view_id;
              return (
                <li key={n.id}>
                  <Link to={`/view/${viewId}`}>{n.title}</Link>
                  <span className="muted"> · {n.pattern} · {n.date}</span>
                  {n.priv && <span className="badge private">Private</span>}
                </li>
              );
            })}
          </ul>
        )}
      </section>
    </div>
  );
}

function Kpi({ label, value, sub }: { label: string; value: number | undefined; sub?: string }) {
  return (
    <div className="kpi">
      <p className="kpi-label">{label}</p>
      <p className="kpi-value">{value ?? '–'}</p>
      {sub && <p className="kpi-sub">{sub}</p>}
    </div>
  );
}

function BarChart({ title, bars, unit, note }: { title: string; bars: Bar[]; unit: string; note?: string }) {
  const [table, setTable] = useState(false);
  const max = Math.max(1, ...bars.map((b) => b.value));
  return (
    <section className="panel">
      <div className="panel-head">
        <h2>{title}</h2>
        <button className="btn-link small" onClick={() => setTable(!table)} aria-pressed={table}>{table ? 'Chart' : 'Table'}</button>
      </div>
      {table ? (
        <table className="data-table">
          <thead><tr><th scope="col">{title.replace('Patterns by ', '')}</th><th scope="col">Patterns</th></tr></thead>
          <tbody>{bars.map((b) => <tr key={b.label}><th scope="row">{b.label}</th><td>{b.value}</td></tr>)}</tbody>
        </table>
      ) : (
        <ul className="hbars" aria-label={title}>
          {bars.map((b) => (
            <li key={b.label} className="hbar-row" tabIndex={0}
                aria-label={`${b.label}: ${b.value} ${unit}${b.value === 1 ? '' : 's'}`}>
              <span className="hbar-label">{b.label}</span>
              <span className="hbar-track">
                <span className="hbar" style={{ width: `${(b.value / max) * 100}%` }} />
                <span className="hbar-value">{b.value}</span>
              </span>
              <span className="tip" role="tooltip">{b.label}<br /><strong>{b.value}</strong> {unit}{b.value === 1 ? '' : 's'}</span>
            </li>
          ))}
        </ul>
      )}
      {note && <p className="hint">{note}</p>}
    </section>
  );
}

function RangeChart({ title, rows }: { title: string; rows: { label: string; lo: number; hi: number }[] }) {
  const [table, setTable] = useState(false);
  const lo = Math.floor(Math.min(...rows.map((r) => r.lo)) / 5) * 5;
  const hi = Math.ceil(Math.max(...rows.map((r) => r.hi)) / 5) * 5;
  const pct = (v: number) => ((v - lo) / (hi - lo)) * 100;
  const ticks: number[] = [];
  for (let t = lo; t <= hi; t += 10) ticks.push(t);
  return (
    <section className="panel">
      <div className="panel-head">
        <h2>{title}</h2>
        <button className="btn-link small" onClick={() => setTable(!table)} aria-pressed={table}>{table ? 'Chart' : 'Table'}</button>
      </div>
      <p className="hint">Smallest to largest body hip measurement, inches. Sorted by widest range.</p>
      {table ? (
        <table className="data-table">
          <thead><tr><th scope="col">Pattern</th><th scope="col">Smallest hip</th><th scope="col">Largest hip</th><th scope="col">Range</th></tr></thead>
          <tbody>{rows.map((r) => <tr key={r.label}><th scope="row">{r.label}</th><td>{r.lo}″</td><td>{r.hi}″</td><td>{Math.round((r.hi - r.lo) * 10) / 10}″</td></tr>)}</tbody>
        </table>
      ) : (
        <div className="range-chart">
          <ul aria-label={title}>
            {rows.map((r) => (
              <li key={r.label} className="hbar-row" tabIndex={0} aria-label={`${r.label}: hip ${r.lo} to ${r.hi} inches`}>
                <span className="hbar-label">{r.label}</span>
                <span className="range-track">
                  {ticks.map((t) => <span key={t} className="gridline" style={{ left: `${pct(t)}%` }} />)}
                  <span className="range-bar" style={{ left: `${pct(r.lo)}%`, width: `${pct(r.hi) - pct(r.lo)}%` }} />
                </span>
                <span className="tip" role="tooltip">{r.label}<br />Hip <strong>{r.lo}″ – {r.hi}″</strong></span>
              </li>
            ))}
          </ul>
          <div className="range-axis" aria-hidden="true">
            <span className="hbar-label" />
            <span className="range-track">
              {ticks.map((t) => <span key={t} className="tick" style={{ left: `${pct(t)}%` }}>{t}″</span>)}
            </span>
          </div>
        </div>
      )}
    </section>
  );
}
