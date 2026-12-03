import { useMemo, useState, type ReactNode } from 'react';
import { Link } from 'react-router-dom';
import { EMPTY_FILTERS, useApp, type Filters } from '../app-state';
import { buildCards, inseamApplies, inseamBounds, sortCards, type Card, type Facet } from '../filtering';
import {
  CATEGORY_ORDER, DIFFICULTY_ORDER, SLEEVE_ORDER, WIDTH_LABEL, fmtYards, hasMeasurements, mainStructures,
  viewCover, yardRange, type WidthGroup,
} from '../logic';
import { publicImageUrl } from '../supabase';
import type { Catalog } from '../types';

const SORTS: { value: Filters['sort']; label: string }[] = [
  { value: 'az', label: 'Name: A–Z' },
  { value: 'fabric', label: 'Least fabric needed' },
  { value: 'difficulty', label: 'Difficulty: easiest first' },
  { value: 'recent', label: 'Recently added' },
];

export default function CatalogPage() {
  const { catalog: cat, filters: f, setFilters } = useApp();
  const [railOpen, setRailOpen] = useState(false);
  const c = cat!;

  const cards = useMemo(() => sortCards(buildCards(c, f), f.sort), [c, f]);
  const bounds = useMemo(() => inseamBounds(c), [c]);
  const set = (patch: Partial<Filters>) => setFilters((old) => ({ ...old, ...patch }));

  const chips = activeChips(f, set);

  return (
    <div className="catalog">
      <div className="catalog-hero">
        <p className="eyebrow">The collection</p>
        <h1>All patterns</h1>
        <p className="muted">Every view is its own card. Enter your measurements to see your size and the fabric you’d need.</p>
      </div>

      <div className="catalog-body">
        <button className="btn btn-outline rail-toggle" aria-expanded={railOpen} aria-controls="filter-rail" onClick={() => setRailOpen(!railOpen)}>
          {railOpen ? 'Hide filters' : 'Filters'}{chips.length ? ` (${chips.length})` : ''}
        </button>

        <aside id="filter-rail" className={`filter-rail ${railOpen ? 'open' : ''}`} aria-label="Filters">
          <FilterRail cat={c} f={f} set={set} bounds={bounds} />
        </aside>

        <section className="results" aria-label="Results">
          <div className="results-bar">
            <p className="result-count" aria-live="polite">
              <strong>{cards.length}</strong> {cards.length === 1 ? 'view' : 'views'}
            </p>
            <label className="sort">
              <span>Sort by</span>
              <select value={f.sort} onChange={(e) => set({ sort: e.target.value as Filters['sort'] })}>
                {SORTS.map((s) => <option key={s.value} value={s.value}>{s.label}</option>)}
              </select>
            </label>
          </div>

          {chips.length > 0 && (
            <div className="chips" aria-label="Applied filters">
              {chips}
              <button className="btn-link" onClick={() => setFilters({ ...EMPTY_FILTERS, sort: f.sort })}>Clear all</button>
            </div>
          )}

          {cards.length === 0 ? (
            <div className="empty-state">
              <h2>No views match</h2>
              <p>
                {hasMeasurements(f.measurements)
                  ? 'No pattern has a size that fits all of those measurements with these filters. Try removing a filter.'
                  : 'Try removing a filter.'}
              </p>
            </div>
          ) : (
            <ul className="card-grid">
              {cards.map((card) => <li key={card.view.view_id}><ViewCard cat={c} card={card} f={f} /></li>)}
            </ul>
          )}
        </section>
      </div>
    </div>
  );
}

function ViewCard({ cat, card, f }: { cat: Catalog; card: Card; f: Filters }) {
  const img = viewCover(cat, card.view);
  const src = img ? publicImageUrl(img.storage_path) : null;
  const yards = yardRange(card.qty);
  return (
    <Link to={`/view/${card.view.view_id}`} className="card">
      <div className="card-img">
        {src ? <img src={src} alt={`${card.view.name}, line drawing`} loading="lazy" /> : <div className="img-missing">No drawing</div>}
        {card.pattern.difficulty_level && (
          <span className={`badge diff-${DIFFICULTY_ORDER.indexOf(card.pattern.difficulty_level)}`}>{card.pattern.difficulty_level}</span>
        )}
      </div>
      <div className="card-body">
        <p className="card-designer">{card.pattern.designer}</p>
        <h2 className="card-title">{card.pattern.name}</h2>
        <p className="card-view">{card.view.label}</p>
        {card.size ? (
          <p className="card-fit">
            <span className="fit-size">Your size: {card.size.label}</span>
            {yards && <span className="fit-yards">{yards}{f.yardsOn ? ` · ${WIDTH_LABEL[f.width]}` : ''}</span>}
          </p>
        ) : (
          yards && <p className="card-yards">Main fabric {yards}{f.yardsOn ? ` · ${WIDTH_LABEL[f.width]}` : ''}</p>
        )}
      </div>
    </Link>
  );
}

function FilterRail({ cat, f, set, bounds }: {
  cat: Catalog; f: Filters; set: (p: Partial<Filters>) => void; bounds: [number, number];
}) {
  const counts = (facet: Facet, get: (card: Card) => string[]) => {
    const m = new Map<string, number>();
    for (const card of buildCards(cat, f, facet)) for (const k of get(card)) m.set(k, (m.get(k) ?? 0) + 1);
    return m;
  };
  const structures = [...new Set([...cat.reqsByPattern.keys()].flatMap((id) => mainStructures(cat, id)))].sort();
  const designers = [...new Set([...cat.patterns.values()].map((p) => p.designer))].sort();
  const difficulties = [...DIFFICULTY_ORDER, 'Not stated'];

  const m = f.measurements;
  const setM = (k: keyof typeof m, v: string) => {
    const n = v === '' ? null : Number(v);
    set({ measurements: { ...m, [k]: n != null && Number.isFinite(n) && n > 0 ? n : null } });
  };

  return (
    <>
      <Group title="My measurements" hint="Body measurements, inches">
        <div className="measure-grid">
          {(['bust', 'waist', 'hip'] as const).map((k) => (
            <label key={k} className="field compact">
              <span>{k[0].toUpperCase() + k.slice(1)}</span>
              <input type="number" inputMode="decimal" min={10} max={80} step={0.25} value={m[k] ?? ''}
                     onChange={(e) => setM(k, e.target.value)} placeholder="in" />
            </label>
          ))}
        </div>
        <p className="hint">You’ll see the smallest size that fits all of them. Bottoms ignore bust.</p>
      </Group>

      <Group title="Fabric I have">
        <label className="check">
          <input type="checkbox" checked={f.yardsOn} onChange={(e) => set({ yardsOn: e.target.checked })} />
          <span>Only show views I have enough fabric for</span>
        </label>
        <div className={f.yardsOn ? '' : 'disabled-block'}>
          <label className="slider">
            <span className="slider-label">Up to <strong>{fmtYards(f.yards)} yd</strong></span>
            <input type="range" min={0} max={6} step={0.25} value={f.yards} disabled={!f.yardsOn}
                   aria-valuetext={`${f.yards} yards`} onChange={(e) => set({ yards: Number(e.target.value) })} />
          </label>
          <fieldset className="segmented" disabled={!f.yardsOn}>
            <legend className="sr-only">Fabric width</legend>
            {(['narrow', 'wide'] as WidthGroup[]).map((w) => (
              <label key={w} className={f.width === w ? 'on' : ''}>
                <input type="radio" name="width" value={w} checked={f.width === w} onChange={() => set({ width: w })} />
                {WIDTH_LABEL[w]}
              </label>
            ))}
          </fieldset>
        </div>
      </Group>

      <CheckGroup title="Category" options={CATEGORY_ORDER} selected={f.categories}
                  counts={counts('categories', (c) => [c.pattern.category])} onChange={(v) => set({ categories: v })} />

      <CheckGroup title="Fabric structure" hint="Main fabric" options={structures} selected={f.structures}
                  counts={counts('structures', (c) => mainStructures(cat, c.pattern.pattern_id))}
                  onChange={(v) => set({ structures: v })} />

      <CheckGroup title="Sleeve type" options={SLEEVE_ORDER} selected={f.sleeves}
                  counts={counts('sleeves', (c) => (c.view.sleeve_type ? [c.view.sleeve_type] : []))}
                  onChange={(v) => set({ sleeves: v })} />

      {inseamApplies(f) && (
        <Group title="Inseam" hint="Finished, inches (Worship and June only)">
          <label className="check">
            <input type="checkbox" checked={f.inseamOn}
                   onChange={(e) => set({ inseamOn: e.target.checked, inseam: e.target.checked ? bounds : f.inseam })} />
            <span>Filter by inseam</span>
          </label>
          <div className={f.inseamOn ? '' : 'disabled-block'}>
            <p className="slider-label"><strong>{f.inseam[0]}″ – {f.inseam[1]}″</strong></p>
            <label className="slider">
              <span className="sr-only">Shortest inseam</span>
              <input type="range" min={bounds[0]} max={bounds[1]} step={0.5} value={f.inseam[0]} disabled={!f.inseamOn}
                     onChange={(e) => set({ inseam: [Math.min(Number(e.target.value), f.inseam[1]), f.inseam[1]] })} />
            </label>
            <label className="slider">
              <span className="sr-only">Longest inseam</span>
              <input type="range" min={bounds[0]} max={bounds[1]} step={0.5} value={f.inseam[1]} disabled={!f.inseamOn}
                     onChange={(e) => set({ inseam: [f.inseam[0], Math.max(Number(e.target.value), f.inseam[0])] })} />
            </label>
          </div>
        </Group>
      )}

      <CheckGroup title="Difficulty" options={difficulties} selected={f.difficulties}
                  counts={counts('difficulties', (c) => [c.pattern.difficulty_level ?? 'Not stated'])}
                  onChange={(v) => set({ difficulties: v })} closed />

      <CheckGroup title="Designer" options={designers} selected={f.designers}
                  counts={counts('designers', (c) => [c.pattern.designer])}
                  onChange={(v) => set({ designers: v })} closed />
    </>
  );
}

function Group({ title, hint, children, closed }: { title: string; hint?: string; children: ReactNode; closed?: boolean }) {
  return (
    <details className="filter-group" open={!closed}>
      <summary>
        <span className="group-title">{title}</span>
        {hint && <span className="group-hint">{hint}</span>}
      </summary>
      <div className="group-body">{children}</div>
    </details>
  );
}

function CheckGroup({ title, hint, options, selected, counts, onChange, closed }: {
  title: string; hint?: string; options: string[]; selected: string[]; counts: Map<string, number>;
  onChange: (v: string[]) => void; closed?: boolean;
}) {
  const toggle = (o: string) => onChange(selected.includes(o) ? selected.filter((x) => x !== o) : [...selected, o]);
  return (
    <Group title={title} hint={hint} closed={closed && selected.length === 0}>
      {options.map((o) => {
        const n = counts.get(o) ?? 0;
        return (
          <label key={o} className={`check ${n === 0 && !selected.includes(o) ? 'zero' : ''}`}>
            <input type="checkbox" checked={selected.includes(o)} onChange={() => toggle(o)} />
            <span>{o}</span>
            <span className="count">{n}</span>
          </label>
        );
      })}
    </Group>
  );
}

function activeChips(f: Filters, set: (p: Partial<Filters>) => void): ReactNode[] {
  const chips: ReactNode[] = [];
  const chip = (key: string, label: string, onRemove: () => void) =>
    chips.push(
      <button key={key} className="chip" onClick={onRemove} aria-label={`Remove filter: ${label}`}>
        {label} <span aria-hidden="true">×</span>
      </button>,
    );
  (['bust', 'waist', 'hip'] as const).forEach((k) => {
    const v = f.measurements[k];
    if (v != null) chip(k, `${k[0].toUpperCase() + k.slice(1)} ${v}″`, () => set({ measurements: { ...f.measurements, [k]: null } }));
  });
  if (f.yardsOn) chip('yards', `≤ ${fmtYards(f.yards)} yd, ${WIDTH_LABEL[f.width]}`, () => set({ yardsOn: false }));
  const list = (key: 'categories' | 'structures' | 'sleeves' | 'difficulties' | 'designers') =>
    f[key].forEach((v) => chip(`${key}-${v}`, v, () => set({ [key]: f[key].filter((x) => x !== v) })));
  list('categories');
  list('structures');
  list('sleeves');
  if (f.inseamOn && inseamApplies(f)) chip('inseam', `Inseam ${f.inseam[0]}–${f.inseam[1]}″`, () => set({ inseamOn: false }));
  list('difficulties');
  list('designers');
  return chips;
}
