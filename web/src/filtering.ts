import type { Filters } from './app-state';
import type { Catalog, Pattern, Qty, Size, View } from './types';
import {
  DIFFICULTY_ORDER, allMainQty, hasMeasurements, inWidthGroup, mainQty, mainStructures, matchSize,
} from './logic';

export interface Card {
  view: View;
  pattern: Pattern;
  size: Size | null; // matched size, when measurements are entered
  qty: Qty[]; // main-fabric rows shown on the card (matched size, or all sizes)
  minYards: number | null;
}

/** Facets that can be cleared one at a time to compute option counts. */
export type Facet = 'structures' | 'sleeves' | 'categories' | 'difficulties' | 'designers';

export function buildCards(cat: Catalog, f: Filters, skip?: Facet): Card[] {
  const measuring = hasMeasurements(f.measurements);
  const inseamActive = f.inseamOn && inseamApplies(f);
  const out: Card[] = [];

  for (const view of cat.views) {
    const pattern = cat.patterns.get(view.pattern_id)!;

    if (skip !== 'categories' && f.categories.length && !f.categories.includes(pattern.category)) continue;
    if (skip !== 'difficulties' && f.difficulties.length && !f.difficulties.includes(pattern.difficulty_level ?? 'Not stated')) continue;
    if (skip !== 'designers' && f.designers.length && !f.designers.includes(pattern.designer)) continue;
    if (skip !== 'sleeves' && f.sleeves.length && !f.sleeves.includes(view.sleeve_type ?? '')) continue;
    if (skip !== 'structures' && f.structures.length &&
        !mainStructures(cat, pattern.pattern_id).some((s) => f.structures.includes(s))) continue;

    let size: Size | null = null;
    if (measuring) {
      size = matchSize(cat.sizesByPattern.get(pattern.pattern_id) ?? [], f.measurements);
      if (!size) continue; // no size fits: hide the view
    }

    const qty = size ? mainQty(cat, view.view_id, size.size_id) : allMainQty(cat, view.view_id);

    if (f.yardsOn && !qty.some((q) => inWidthGroup(q.fabric_width, f.width) && q.yards_needed <= f.yards)) continue;

    if (inseamActive) {
      const svs = (cat.svByView.get(view.view_id) ?? []).filter((sv) => !size || sv.size_id === size.size_id);
      if (!svs.some((sv) => sv.inseam != null && sv.inseam >= f.inseam[0] && sv.inseam <= f.inseam[1])) continue;
    }

    const shown = f.yardsOn ? qty.filter((q) => inWidthGroup(q.fabric_width, f.width)) : qty;
    out.push({
      view,
      pattern,
      size,
      qty: shown,
      minYards: shown.length ? Math.min(...shown.map((q) => q.yards_needed)) : null,
    });
  }
  return out;
}

/** The inseam filter only makes sense when bottoms can be in the results. */
export function inseamApplies(f: Filters): boolean {
  return f.categories.length === 0 || f.categories.includes('Bottoms');
}

export function sortCards(cards: Card[], sort: Filters['sort']): Card[] {
  const byName = (a: Card, b: Card) =>
    a.pattern.name.localeCompare(b.pattern.name) || a.view.view_id - b.view.view_id;
  const diff = (c: Card) => {
    const i = DIFFICULTY_ORDER.indexOf(c.pattern.difficulty_level ?? '');
    return i < 0 ? 99 : i;
  };
  const list = [...cards];
  switch (sort) {
    case 'fabric':
      return list.sort((a, b) => (a.minYards ?? 99) - (b.minYards ?? 99) || byName(a, b));
    case 'difficulty':
      return list.sort((a, b) => diff(a) - diff(b) || byName(a, b));
    case 'recent':
      return list.sort((a, b) => b.pattern.pattern_id - a.pattern.pattern_id || a.view.view_id - b.view.view_id);
    default:
      return list.sort(byName);
  }
}

export function inseamBounds(cat: Catalog): [number, number] {
  const vals: number[] = [];
  cat.svByView.forEach((list) => list.forEach((sv) => sv.inseam != null && vals.push(sv.inseam)));
  if (!vals.length) return [0, 40];
  return [Math.floor(Math.min(...vals)), Math.ceil(Math.max(...vals))];
}
