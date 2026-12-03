/**
 * Gets a photo ready to upload: iPhone HEIC/HEIF photos become JPEG (only Safari can
 * show HEIC), and anything larger than MAX_SIDE px or MAX_KEEP_BYTES is scaled down
 * to a JPEG. Small JPEG/PNG/WebP files are uploaded as they are.
 */
const MAX_SIDE = 2000;
const MAX_KEEP_BYTES = 1.5 * 1024 * 1024;

export function isHeicFile(f: File): boolean {
  return /image\/hei[cf]/i.test(f.type) || /\.hei[cf]$/i.test(f.name);
}

export async function prepareImage(file: File): Promise<File> {
  const heic = isHeicFile(file);
  let bitmap: ImageBitmap;
  if (heic) {
    const { heicTo } = await import('heic-to'); // loaded only when needed (it's large)
    bitmap = await heicTo({ blob: file, type: 'bitmap' });
  } else {
    bitmap = await createImageBitmap(file, { imageOrientation: 'from-image' });
  }

  const longest = Math.max(bitmap.width, bitmap.height);
  if (!heic && longest <= MAX_SIDE && file.size <= MAX_KEEP_BYTES) {
    bitmap.close();
    return file;
  }

  const scale = Math.min(1, MAX_SIDE / longest);
  const canvas = document.createElement('canvas');
  canvas.width = Math.round(bitmap.width * scale);
  canvas.height = Math.round(bitmap.height * scale);
  const ctx = canvas.getContext('2d')!;
  ctx.fillStyle = '#fff'; // JPEG has no transparency
  ctx.fillRect(0, 0, canvas.width, canvas.height);
  ctx.drawImage(bitmap, 0, 0, canvas.width, canvas.height);
  bitmap.close();

  const blob = await new Promise<Blob>((resolve, reject) =>
    canvas.toBlob((b) => (b ? resolve(b) : reject(new Error('Could not convert the photo'))), 'image/jpeg', 0.85),
  );
  const base = file.name.replace(/\.[^.]+$/, '') || 'photo';
  return new File([blob], `${base}.jpg`, { type: 'image/jpeg' });
}
