import { supabase } from './supabase';
import type { Catalog, FabricReq, Pattern, Qty, Size, SizeView, View, ViewImage } from './types';

/** Reads every row of a table, 1,000 at a time (the Data API's page size). */
async function fetchAll<T>(table: string, select: string, order: string): Promise<T[]> {
  const rows: T[] = [];
  const page = 1000;
  for (let from = 0; ; from += page) {
    const { data, error } = await supabase
      .from(table)
      .select(select)
      .order(order)
      .range(from, from + page - 1);
    if (error) throw new Error(`${table}: ${error.message}`);
    rows.push(...(data as T[]));
    if (!data || data.length < page) return rows;
  }
}

/** Strips the words a name shares with its pattern's name: "June View C" -> "View C". */
export function stripPrefix(name: string, patternName: string): string {
  const a = name.split(' ');
  const b = patternName.split(' ');
  let i = 0;
  while (i < a.length - 1 && i < b.length && a[i] === b[i]) i++;
  return a.slice(i).join(' ');
}

function group<T>(rows: T[], key: (r: T) => number): Map<number, T[]> {
  const m = new Map<number, T[]>();
  for (const r of rows) {
    const k = key(r);
    if (!m.has(k)) m.set(k, []);
    m.get(k)!.push(r);
  }
  return m;
}

type PatternRow = Omit<Pattern, 'category' | 'formats'> & {
  category: { description: string };
  pattern_format: { format: { type: string } }[];
};
type ReqRow = Omit<FabricReq, 'structure' | 'recommended'> & {
  fabric_structure: { name: string };
  recommended_fabric: { name: string }[];
};

export async function loadCatalog(): Promise<Catalog> {
  const [pRows, vRows, imgs, sRows, svs, rRows, qtys] = await Promise.all([
    fetchAll<PatternRow>(
      'pattern',
      'pattern_id, name, designer, difficulty_level, garment_type, raw_fabric_text, category(description), pattern_format(format(type))',
      'pattern_id',
    ),
    fetchAll<Omit<View, 'label'>>('view', '*', 'view_id'),
    fetchAll<ViewImage>('view_image', '*', 'view_image_id'),
    fetchAll<Omit<Size, 'label'>>('size', '*', 'size_id'),
    fetchAll<SizeView>('pattern_size_view', '*', 'pattern_size_view_id'),
    fetchAll<ReqRow>('fabric_requirement', '*, fabric_structure(name), recommended_fabric(name)', 'fabric_requirement_id'),
    fetchAll<Qty>(
      'fabric_qty_needed',
      'pattern_size_view_id, fabric_requirement_id, fabric_width, yards_needed, meters_needed',
      'fabric_qty_needed_id',
    ),
  ]);

  const patterns = new Map<number, Pattern>();
  for (const p of pRows) {
    patterns.set(p.pattern_id, {
      pattern_id: p.pattern_id,
      name: p.name,
      designer: p.designer,
      difficulty_level: p.difficulty_level,
      garment_type: p.garment_type,
      raw_fabric_text: p.raw_fabric_text,
      category: p.category.description,
      formats: p.pattern_format.map((f) => f.format.type).sort(),
    });
  }

  const views: View[] = vRows.map((v) => ({ ...v, label: stripPrefix(v.name, patterns.get(v.pattern_id)!.name) }));
  const sizes: Size[] = sRows.map((s) => ({ ...s, label: stripPrefix(s.size_name, patterns.get(s.pattern_id)!.name) }));
  sizes.sort((a, b) => (a.hip ?? 0) - (b.hip ?? 0) || (a.bust ?? 0) - (b.bust ?? 0) || a.size_id - b.size_id);

  const reqs: FabricReq[] = rRows.map(({ fabric_structure, recommended_fabric, ...r }) => ({
    ...r,
    structure: fabric_structure.name,
    recommended: recommended_fabric.map((x) => x.name).sort(),
  }));

  const imagesByView = group(imgs, (i) => i.view_id);
  imagesByView.forEach((list) => list.sort((a, b) => a.sort_order - b.sort_order));

  return {
    patterns,
    views,
    viewById: new Map(views.map((v) => [v.view_id, v])),
    imagesByView,
    sizesByPattern: group(sizes, (s) => s.pattern_id),
    sizeById: new Map(sizes.map((s) => [s.size_id, s])),
    svByView: group(svs, (sv) => sv.view_id),
    reqsByPattern: group(reqs, (r) => r.pattern_id),
    reqById: new Map(reqs.map((r) => [r.fabric_requirement_id, r])),
    qtyBySv: group(qtys, (q) => q.pattern_size_view_id),
  };
}
