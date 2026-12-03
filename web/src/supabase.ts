import { createClient } from '@supabase/supabase-js';

const url = import.meta.env.VITE_SUPABASE_URL as string;
const key = import.meta.env.VITE_SUPABASE_ANON_KEY as string;

// Publishable key only. Row-level security in the database decides what each user sees.
export const supabase = createClient(url, key, {
  db: { schema: 'sewing' },
  auth: { persistSession: true, autoRefreshToken: true },
});

/** Public URL for a line drawing, or null for a private note photo (needs a signed URL). */
export function publicImageUrl(storagePath: string): string | null {
  const [bucket, ...rest] = storagePath.split('/');
  if (bucket !== 'view-images') return null;
  return supabase.storage.from(bucket).getPublicUrl(rest.join('/')).data.publicUrl;
}

/** URLs for any storage paths: public for view-images, signed (1 hour) for note-images. */
export async function imageUrls(paths: string[]): Promise<Record<string, string>> {
  const out: Record<string, string> = {};
  const signed: string[] = [];
  for (const p of paths) {
    const pub = publicImageUrl(p);
    if (pub) out[p] = pub;
    else signed.push(p);
  }
  if (signed.length) {
    const names = signed.map((p) => p.split('/').slice(1).join('/'));
    const { data } = await supabase.storage.from('note-images').createSignedUrls(names, 3600);
    data?.forEach((d, i) => {
      if (d.signedUrl) out[signed[i]] = d.signedUrl;
    });
  }
  return out;
}
