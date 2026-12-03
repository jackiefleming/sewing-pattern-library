import type { Catalog, Qty, Size, View } from './types';

export interface Measurements {
  bust: number | null;
  waist: number | null;
  hip: number | null;
}

export const MAIN_ROLES = ['Main fabric', 'Outer fabric'];
export type WidthGroup = 'narrow' | 'wide';
export const WIDTH_LABEL: Record<WidthGroup, string> = { narrow: '45" or narrower', wide: '54"+' };

export function hasMeasurements(m: Measurements): boolean {
  return m.bust != null || m.waist != null || m.hip != null;
}

/**
 * Smallest size whose body measurements are all >= the user's, comparing only
 * measurements present on both sides (bottoms have no bust). Sizes are already
 * ordered by hip, then bust. Returns null when no size fits.
 */
export function matchSize(sizes: Size[], m: Measurements): Size | null {
  const keys = (['bust', 'waist', 'hip'] as const).filter((k) => m[k] != null);
  for (const s of sizes) {
    const compared = keys.filter((k) => s[k] != null);
    if (compared.length === 0) continue;
    if (compared.every((k) => (s[k] as number) >= (m[k] as number))) return s;
  }
  return null;
}

export function inWidthGroup(width: number | null, g: WidthGroup): boolean {
  if (width == null) return false;
  return g === 'narrow' ? width <= 45 : width >= 54;
}

/** Main/outer fabric rows for one size of one view. */
export function mainQty(cat: Catalog, viewId: number, sizeId: number): Qty[] {
  const sv = cat.svByView.get(viewId)?.find((x) => x.size_id === sizeId);
  if (!sv) return [];
  return (cat.qtyBySv.get(sv.pattern_size_view_id) ?? []).filter((q) =>
    MAIN_ROLES.includes(cat.reqById.get(q.fabric_requirement_id)?.role ?? ''),
  );
}

/** Main/outer fabric rows for every size of a view. */
export function allMainQty(cat: Catalog, viewId: number): Qty[] {
  return (cat.svByView.get(viewId) ?? []).flatMap((sv) =>
    (cat.qtyBySv.get(sv.pattern_size_view_id) ?? []).filter((q) =>
      MAIN_ROLES.includes(cat.reqById.get(q.fabric_requirement_id)?.role ?? ''),
    ),
  );
}

export function fmtYards(n: number): string {
  return (Math.round(n * 100) / 100).toString();
}

export function yardRange(rows: Qty[]): string | null {
  if (!rows.length) return null;
  const ys = rows.map((q) => q.yards_needed);
  const lo = Math.min(...ys);
  const hi = Math.max(...ys);
  return lo === hi ? `${fmtYards(lo)} yd` : `${fmtYards(lo)}–${fmtYards(hi)} yd`;
}

/** Main fabric structure(s) of a pattern, e.g. ["Woven"]. */
export function mainStructures(cat: Catalog, patternId: number): string[] {
  const s = new Set(
    (cat.reqsByPattern.get(patternId) ?? []).filter((r) => MAIN_ROLES.includes(r.role)).map((r) => r.structure),
  );
  return [...s].sort();
}

export const DIFFICULTY_ORDER = ['Beginner', 'Advanced Beginner', 'Intermediate', 'Advanced'];
export const SLEEVE_ORDER = ['Sleeveless', 'Short', 'Elbow', 'Three-quarter', 'Long'];
export const CATEGORY_ORDER = ['Dresses', 'Tops', 'Bottoms', 'Outerwear'];

export function sizeRange(sizes: Size[]): string {
  if (!sizes.length) return '';
  return `${sizes[0].label} to ${sizes[sizes.length - 1].label}`;
}

export function viewCover(cat: Catalog, v: View) {
  return cat.imagesByView.get(v.view_id)?.[0] ?? null;
}
