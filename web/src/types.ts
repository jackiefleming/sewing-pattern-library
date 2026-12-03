export type Role = 'owner' | 'viewer';

export interface Pattern {
  pattern_id: number;
  name: string;
  designer: string;
  difficulty_level: string | null;
  garment_type: string | null;
  raw_fabric_text: string | null;
  category: string;
  formats: string[];
}

export interface View {
  view_id: number;
  pattern_id: number;
  name: string;
  label: string; // name without the pattern's short name, e.g. "View C (wide-leg pants)"
  pant_cut: string | null;
  sleeve_type: string | null;
  neckline: string | null;
  closure_type: string | null;
  pockets: string | null;
  description: string | null;
}

export interface ViewImage {
  view_image_id: number;
  view_id: number;
  storage_path: string;
  image_type: string;
  sort_order: number;
}

export interface Size {
  size_id: number;
  pattern_id: number;
  size_name: string;
  label: string; // e.g. "16 JJ"
  high_bust: number | null;
  bust: number | null;
  waist: number | null;
  hip: number | null;
}

export const FINISHED_FIELDS = [
  'bust', 'waist', 'hip', 'length', 'inseam', 'front_rise', 'back_rise', 'thigh',
  'leg_opening', 'shoulder', 'sleeve_length', 'bicep', 'hem_circumference',
] as const;
export type FinishedField = (typeof FINISHED_FIELDS)[number];

export type SizeView = {
  pattern_size_view_id: number;
  size_id: number;
  view_id: number;
} & Record<FinishedField, number | null>;

export interface FabricReq {
  fabric_requirement_id: number;
  pattern_id: number;
  role: string;
  structure: string;
  weight_cat_min: string | null;
  weight_cat_max: string | null;
  weight_oz_min: number | null;
  weight_oz_max: number | null;
  weight_unit: string | null;
  stretch_required: boolean | null;
  min_stretch_perc: number | null;
  stretch_direction: string | null;
  non_stretch_required: boolean | null;
  extra_for_matching: boolean | null;
  notes: string | null;
  recommended: string[];
}

export interface Qty {
  pattern_size_view_id: number;
  fabric_requirement_id: number;
  fabric_width: number | null;
  yards_needed: number;
  meters_needed: number | null;
}

export interface Note {
  pattern_note_id: number;
  pattern_id: number;
  view_id: number | null;
  title: string;
  body: string;
  is_private: boolean;
  created_at: string;
  updated_at: string;
  note_image: NoteImage[];
}

export interface NoteImage {
  note_image_id: number;
  pattern_note_id: number;
  storage_path: string;
  caption: string | null;
  sort_order: number;
}

export interface Catalog {
  patterns: Map<number, Pattern>;
  views: View[];
  viewById: Map<number, View>;
  imagesByView: Map<number, ViewImage[]>;
  sizesByPattern: Map<number, Size[]>; // ordered by hip, then bust
  sizeById: Map<number, Size>;
  svByView: Map<number, SizeView[]>;
  reqsByPattern: Map<number, FabricReq[]>;
  reqById: Map<number, FabricReq>;
  qtyBySv: Map<number, Qty[]>;
}
