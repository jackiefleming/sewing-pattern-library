import { useEffect, useState, type FormEvent } from 'react';
import { useApp } from '../app-state';
import Modal from '../Modal';
import { supabase } from '../supabase';
import { isHeicFile, prepareImage } from '../photo';
import PhotoImg from '../PhotoImg';
import type { Note } from '../types';

const MAX_TITLE = 100;
const MAX_CAPTION = 200;
const MAX_BYTES = 30 * 1024 * 1024; // before conversion; uploads are scaled down
const TYPES = ['image/png', 'image/jpeg', 'image/webp', 'image/heic', 'image/heif'];
const ACCEPT = [...TYPES, '.heic', '.heif'].join(',');

interface NewPhoto { file: File; preview: string; caption: string }
interface OldPhoto { note_image_id: number; storage_path: string; caption: string; sort_order: number; remove: boolean }

export default function NoteForm({ patternId, defaultViewId, note, urls, onClose, onSaved }: {
  patternId: number; defaultViewId: number; note: Note | null; urls: Record<string, string>;
  onClose: () => void; onSaved: (msg: string) => void;
}) {
  const { catalog } = useApp();
  const views = catalog!.views.filter((v) => v.pattern_id === patternId);
  const pattern = catalog!.patterns.get(patternId)!;

  const [title, setTitle] = useState(note?.title ?? '');
  const [body, setBody] = useState(note?.body ?? '');
  const [viewId, setViewId] = useState<string>(note ? (note.view_id == null ? '' : String(note.view_id)) : String(defaultViewId));
  const [isPrivate, setIsPrivate] = useState(note?.is_private ?? false);
  const [oldPhotos, setOldPhotos] = useState<OldPhoto[]>(
    (note?.note_image ?? []).map((i) => ({ ...i, caption: i.caption ?? '', remove: false })),
  );
  const [newPhotos, setNewPhotos] = useState<NewPhoto[]>([]);
  const [touched, setTouched] = useState<Record<string, boolean>>({});
  const [fileError, setFileError] = useState<string | null>(null);
  const [saving, setSaving] = useState(false);
  const [saveError, setSaveError] = useState<string | null>(null);
  const [converting, setConverting] = useState(0);

  useEffect(() => () => newPhotos.forEach((p) => URL.revokeObjectURL(p.preview)), []); // eslint-disable-line

  const errors = {
    title: !title.trim() ? 'Give the note a title.' : title.length > MAX_TITLE ? `Keep the title to ${MAX_TITLE} characters.` : null,
    body: !body.trim() ? 'Write something in the note.' : null,
  };
  const valid = !errors.title && !errors.body;

  async function addFiles(files: FileList | null) {
    if (!files) return;
    const picked = Array.from(files);
    const bad: string[] = [];
    const good = picked.filter((f) => {
      if (!TYPES.includes(f.type) && !isHeicFile(f)) bad.push(`${f.name} isn’t a PNG, JPEG, WebP or HEIC image`);
      else if (f.size > MAX_BYTES) bad.push(`${f.name} is over 30 MB`);
      else return true;
      return false;
    });
    setConverting((n) => n + good.length);
    // Convert as each file is picked, so the preview shows exactly what will be uploaded.
    await Promise.all(good.map(async (f) => {
      try {
        const ready = await prepareImage(f);
        setNewPhotos((p) => [...p, { file: ready, preview: URL.createObjectURL(ready), caption: '' }]);
      } catch {
        bad.push(`${f.name} couldn’t be read as an image`);
      } finally {
        setConverting((n) => n - 1);
      }
    }));
    setFileError(bad.length ? bad.join('. ') + '.' : null);
  }

  async function submit(e: FormEvent) {
    e.preventDefault();
    setTouched({ title: true, body: true });
    if (!valid || converting > 0) return;
    setSaving(true);
    setSaveError(null);
    try {
      const row = {
        pattern_id: patternId,
        view_id: viewId === '' ? null : Number(viewId),
        title: title.trim(),
        body: body.trim(),
        is_private: isPrivate,
      };

      // 1. The note itself (updated_at is set by a database trigger on edit)
      let noteId = note?.pattern_note_id;
      if (noteId) {
        const { error } = await supabase.from('pattern_note').update(row).eq('pattern_note_id', noteId);
        if (error) throw error;
      } else {
        const { data, error } = await supabase.from('pattern_note').insert(row).select('pattern_note_id').single();
        if (error) throw error;
        noteId = data.pattern_note_id as number;
      }

      // 2. Photos removed or re-captioned
      for (const p of oldPhotos) {
        if (p.remove) {
          const { error } = await supabase.from('note_image').delete().eq('note_image_id', p.note_image_id);
          if (error) throw error;
          if (p.storage_path.startsWith('note-images/')) {
            await supabase.storage.from('note-images').remove([p.storage_path.slice('note-images/'.length)]);
          }
        } else {
          const original = note?.note_image.find((i) => i.note_image_id === p.note_image_id);
          if ((original?.caption ?? '') !== p.caption) {
            const { error } = await supabase.from('note_image').update({ caption: p.caption.trim() || null }).eq('note_image_id', p.note_image_id);
            if (error) throw error;
          }
        }
      }

      // 3. New photos: upload to the private bucket, then record them
      let order = Math.max(0, ...(note?.note_image ?? []).map((i) => i.sort_order));
      for (const p of newPhotos) {
        const ext = (p.file.name.split('.').pop() ?? 'jpg').toLowerCase().replace(/[^a-z0-9]/g, '');
        const name = `${noteId}/${Date.now()}-${Math.random().toString(36).slice(2, 8)}.${ext}`;
        const up = await supabase.storage.from('note-images').upload(name, p.file, { contentType: p.file.type });
        if (up.error) throw up.error;
        const { error } = await supabase.from('note_image').insert({
          pattern_note_id: noteId,
          storage_path: `note-images/${name}`,
          caption: p.caption.trim() || null,
          sort_order: ++order,
        });
        if (error) throw error;
      }

      onSaved(note ? 'Note updated' : 'Note added');
    } catch (err) {
      setSaveError((err as Error).message);
      setSaving(false);
    }
  }

  const show = (k: 'title' | 'body') => touched[k] && errors[k];

  return (
    <Modal title={note ? 'Edit note' : `Add a note to ${pattern.name}`} onClose={() => !saving && onClose()} wide>
      <form className="note-form" onSubmit={submit} noValidate>
        <label className="field">
          <span>Title <span className="req" aria-hidden="true">*</span></span>
          <input value={title} maxLength={MAX_TITLE + 20} onChange={(e) => setTitle(e.target.value)}
                 onBlur={() => setTouched((t) => ({ ...t, title: true }))} aria-invalid={!!show('title')}
                 aria-describedby="title-help" required />
          <span id="title-help" className={`help ${show('title') ? 'error' : ''}`}>
            {show('title') || `${title.length}/${MAX_TITLE}`}
          </span>
        </label>

        <label className="field">
          <span>Note <span className="req" aria-hidden="true">*</span></span>
          <textarea rows={6} value={body} onChange={(e) => setBody(e.target.value)}
                    onBlur={() => setTouched((t) => ({ ...t, body: true }))} aria-invalid={!!show('body')}
                    aria-describedby="body-help" required />
          <span id="body-help" className={`help ${show('body') ? 'error' : ''}`}>
            {show('body') || 'Fabric plans, fit changes, tips for next time.'}
          </span>
        </label>

        <div className="form-row">
          <label className="field">
            <span>About</span>
            <select value={viewId} onChange={(e) => setViewId(e.target.value)}>
              <option value="">Whole pattern</option>
              {views.map((v) => <option key={v.view_id} value={v.view_id}>{v.label}</option>)}
            </select>
          </label>
          <label className="check private-check">
            <input type="checkbox" checked={isPrivate} onChange={(e) => setIsPrivate(e.target.checked)} />
            <span>
              <strong>Private</strong>
              <span className="help">Only you can see private notes. Viewers can’t.</span>
            </span>
          </label>
        </div>

        <fieldset className="photos">
          <legend>Photos</legend>
          {(oldPhotos.length > 0 || newPhotos.length > 0) && (
            <ul className="photo-edit-list">
              {oldPhotos.map((p, i) => (
                <li key={p.note_image_id} className={p.remove ? 'removed' : ''}>
                  <PhotoImg src={urls[p.storage_path]} alt="" />
                  <label className="field compact">
                    <span className="sr-only">Caption for photo {i + 1}</span>
                    <input placeholder="Caption" maxLength={MAX_CAPTION} value={p.caption} disabled={p.remove}
                           onChange={(e) => setOldPhotos((list) => list.map((x, j) => (j === i ? { ...x, caption: e.target.value } : x)))} />
                  </label>
                  <button type="button" className="btn-link" onClick={() => setOldPhotos((list) => list.map((x, j) => (j === i ? { ...x, remove: !x.remove } : x)))}>
                    {p.remove ? 'Undo' : 'Remove'}
                  </button>
                </li>
              ))}
              {newPhotos.map((p, i) => (
                <li key={p.preview}>
                  <img src={p.preview} alt="" />
                  <label className="field compact">
                    <span className="sr-only">Caption for {p.file.name}</span>
                    <input placeholder="Caption" maxLength={MAX_CAPTION} value={p.caption}
                           onChange={(e) => setNewPhotos((list) => list.map((x, j) => (j === i ? { ...x, caption: e.target.value } : x)))} />
                  </label>
                  <button type="button" className="btn-link" onClick={() => {
                    URL.revokeObjectURL(p.preview);
                    setNewPhotos((list) => list.filter((_, j) => j !== i));
                  }}>Remove</button>
                </li>
              ))}
            </ul>
          )}
          <label className="file-drop">
            <input type="file" accept={ACCEPT} multiple onChange={(e) => { addFiles(e.target.files); e.target.value = ''; }} />
            <span><strong>Add photos</strong> · PNG, JPEG, WebP or iPhone HEIC. Large photos are resized.</span>
          </label>
          {converting > 0 && <p className="help" role="status">Preparing {converting} photo{converting === 1 ? '' : 's'}…</p>}
          {fileError && <p className="form-error" role="alert">{fileError}</p>}
        </fieldset>

        {saveError && <p className="form-error" role="alert">Couldn’t save: {saveError}</p>}

        <div className="modal-actions">
          <button type="button" className="btn btn-outline" onClick={onClose} disabled={saving}>Cancel</button>
          <button type="submit" className="btn btn-primary" disabled={saving || converting > 0}>
            {saving ? 'Saving…' : note ? 'Save changes' : 'Add note'}
          </button>
        </div>
      </form>
    </Modal>
  );
}
