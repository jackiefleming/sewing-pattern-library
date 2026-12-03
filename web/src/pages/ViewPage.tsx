import { useCallback, useEffect, useMemo, useState } from 'react';
import { Link, useParams } from 'react-router-dom';
import { useApp } from '../app-state';
import { DIFFICULTY_ORDER, MAIN_ROLES, fmtYards, hasMeasurements, matchSize, sizeRange, viewCover } from '../logic';
import { imageUrls, publicImageUrl, supabase } from '../supabase';
import { FINISHED_FIELDS, type FabricReq, type Note, type Size } from '../types';
import NoteForm from './NoteForm';
import Modal from '../Modal';
import PhotoImg from '../PhotoImg';

const FIELD_LABEL: Record<string, string> = {
  bust: 'Bust', waist: 'Waist', hip: 'Hip', length: 'Length', inseam: 'Inseam', front_rise: 'Front rise',
  back_rise: 'Back rise', thigh: 'Thigh', leg_opening: 'Leg opening', shoulder: 'Shoulder',
  sleeve_length: 'Sleeve length', bicep: 'Bicep', hem_circumference: 'Hem circumference', high_bust: 'High bust',
};

const num = (n: number | null) => (n == null ? '–' : (Math.round(n * 100) / 100).toString());

export default function ViewPage() {
  const { viewId } = useParams();
  const { catalog: cat, filters, role } = useApp();
  const c = cat!;
  const view = c.viewById.get(Number(viewId));

  const [active, setActive] = useState(0);
  useEffect(() => setActive(0), [viewId]);

  if (!view) {
    return (
      <div className="empty-state">
        <h1>View not found</h1>
        <p><Link to="/">Back to the library</Link></p>
      </div>
    );
  }

  const pattern = c.patterns.get(view.pattern_id)!;
  const images = c.imagesByView.get(view.view_id) ?? [];
  const allSizes = c.sizesByPattern.get(pattern.pattern_id) ?? [];
  const svs = c.svByView.get(view.view_id) ?? [];
  const sizes = allSizes.filter((s) => svs.some((sv) => sv.size_id === s.size_id));
  const mySize = hasMeasurements(filters.measurements) ? matchSize(allSizes, filters.measurements) : null;
  const siblings = c.views.filter((v) => v.pattern_id === pattern.pattern_id && v.view_id !== view.view_id);
  const reqs = [...(c.reqsByPattern.get(pattern.pattern_id) ?? [])].sort(
    (a, b) => Number(MAIN_ROLES.includes(b.role)) - Number(MAIN_ROLES.includes(a.role)),
  );
  const hips = allSizes.map((s) => s.hip).filter((h): h is number => h != null);
  const mainImg = images[active] ?? images[0];

  return (
    <article className="view-page">
      <nav className="breadcrumb" aria-label="Breadcrumb">
        <Link to="/">All patterns</Link> <span aria-hidden="true">/</span> <span>{pattern.category}</span>{' '}
        <span aria-hidden="true">/</span> <span aria-current="page">{pattern.name}</span>
      </nav>

      <div className="product">
        <div className="gallery">
          <div className="gallery-main">
            {mainImg ? (
              <img src={publicImageUrl(mainImg.storage_path) ?? ''} alt={`${view.name}, ${mainImg.image_type}`} />
            ) : (
              <div className="img-missing">No drawing</div>
            )}
          </div>
          {images.length > 1 && (
            <div className="gallery-thumbs" role="group" aria-label="Images">
              {images.map((img, i) => (
                <button key={img.view_image_id} className={i === active ? 'on' : ''} onClick={() => setActive(i)}
                        aria-label={`Show image ${i + 1}: ${img.image_type}`} aria-pressed={i === active}>
                  <img src={publicImageUrl(img.storage_path) ?? ''} alt="" />
                </button>
              ))}
            </div>
          )}
        </div>

        <div className="product-info">
          <p className="eyebrow">{pattern.designer}</p>
          <h1>{pattern.name}</h1>
          <p className="product-view">{view.label}</p>
          <div className="badges">
            {pattern.difficulty_level && (
              <span className={`badge diff-${DIFFICULTY_ORDER.indexOf(pattern.difficulty_level)}`}>{pattern.difficulty_level}</span>
            )}
            {view.sleeve_type && <span className="badge plain">{view.sleeve_type} sleeve</span>}
            {view.pant_cut && <span className="badge plain">{view.pant_cut}</span>}
          </div>
          {view.description && <p className="product-desc">{view.description}</p>}

          {mySize ? (
            <div className="fit-callout">
              <span className="eyebrow">Your size</span>
              <strong>{mySize.label}</strong>
              <span className="muted">from the measurements on the library page</span>
            </div>
          ) : hasMeasurements(filters.measurements) ? (
            <div className="fit-callout warn">No size in this pattern fits all of your measurements.</div>
          ) : null}

          <dl className="specs">
            <dt>Category</dt><dd>{pattern.category}</dd>
            {pattern.garment_type && (<><dt>Garment</dt><dd>{pattern.garment_type}</dd></>)}
            <dt>Difficulty</dt><dd>{pattern.difficulty_level ?? 'Not stated'}</dd>
            <dt>Sizes</dt><dd>{sizeRange(allSizes)} <span className="muted">({allSizes.length} sizes)</span></dd>
            {hips.length > 0 && (<><dt>Body hip</dt><dd>{num(Math.min(...hips))}″ – {num(Math.max(...hips))}″</dd></>)}
            {view.neckline && (<><dt>Neckline</dt><dd>{view.neckline}</dd></>)}
            {view.closure_type && (<><dt>Closure</dt><dd>{view.closure_type}</dd></>)}
            {view.pockets && (<><dt>Pockets</dt><dd>{view.pockets}</dd></>)}
            <dt>Formats</dt><dd>{pattern.formats.length ? pattern.formats.join(' · ') : 'Not stated'}</dd>
          </dl>
        </div>
      </div>

      {siblings.length > 0 && (
        <section className="section">
          <h2 className="section-title">Other views of this pattern</h2>
          <ul className="sibling-strip">
            {siblings.map((s) => {
              const img = viewCover(c, s);
              return (
                <li key={s.view_id}>
                  <Link to={`/view/${s.view_id}`} className="sibling">
                    <div className="sibling-img">{img && <img src={publicImageUrl(img.storage_path) ?? ''} alt={`${s.name}, line drawing`} />}</div>
                    <div>
                      <p className="sibling-name">{s.label}</p>
                      {s.description && <p className="sibling-desc">{s.description}</p>}
                    </div>
                  </Link>
                </li>
              );
            })}
          </ul>
        </section>
      )}

      <section className="section">
        <h2 className="section-title">Fabric</h2>
        <div className="fabric-grid">
          {reqs.map((r) => <FabricCard key={r.fabric_requirement_id} r={r} />)}
        </div>
        {pattern.raw_fabric_text && (
          <details className="raw-text">
            <summary>The pattern’s own fabric notes</summary>
            <p>{pattern.raw_fabric_text}</p>
          </details>
        )}
      </section>

      <section className="section">
        <h2 className="section-title">Yardage for {view.label}</h2>
        {reqs.map((r) => <YardageTable key={r.fabric_requirement_id} req={r} viewId={view.view_id} sizes={sizes} mySize={mySize} />)}
      </section>

      <section className="section two-col">
        <div>
          <h2 className="section-title">Finished measurements</h2>
          <MeasureTable
            sizes={sizes}
            mySize={mySize}
            fields={FINISHED_FIELDS.filter((k) => svs.some((sv) => sv[k] != null))}
            value={(s, k) => svs.find((sv) => sv.size_id === s.size_id)?.[k as (typeof FINISHED_FIELDS)[number]] ?? null}
          />
        </div>
        <div>
          <h2 className="section-title">Body size chart</h2>
          <MeasureTable
            sizes={allSizes}
            mySize={mySize}
            fields={(['high_bust', 'bust', 'waist', 'hip'] as const).filter((k) => allSizes.some((s) => s[k] != null))}
            value={(s, k) => s[k as 'bust'] ?? null}
          />
        </div>
      </section>

      <Notes patternId={pattern.pattern_id} viewId={view.view_id} isOwner={role === 'owner'} />
    </article>
  );
}

function FabricCard({ r }: { r: FabricReq }) {
  const weight = [
    r.weight_cat_min && (r.weight_cat_max && r.weight_cat_max !== r.weight_cat_min ? `${r.weight_cat_min} to ${r.weight_cat_max}` : r.weight_cat_min),
    r.weight_oz_min != null &&
      `${num(r.weight_oz_min)}${r.weight_oz_max != null && r.weight_oz_max !== r.weight_oz_min ? `–${num(r.weight_oz_max)}` : ''} ${r.weight_unit ?? 'oz/yd²'}`,
  ].filter(Boolean).join(', ');
  const stretch = r.stretch_required
    ? `Stretch needed${r.min_stretch_perc != null ? `: at least ${num(r.min_stretch_perc)}%` : ''}${r.stretch_direction ? `, ${r.stretch_direction}` : ''}`
    : r.non_stretch_required ? 'No stretch' : null;
  return (
    <div className={`fabric-card ${MAIN_ROLES.includes(r.role) ? 'main' : ''}`}>
      <p className="eyebrow">{r.role}</p>
      <p className="fabric-structure">{r.structure}</p>
      <ul className="fabric-facts">
        {weight && <li>Weight: {weight}</li>}
        {stretch && <li>{stretch}</li>}
        {r.extra_for_matching && <li>Buy extra for matching prints</li>}
      </ul>
      {r.recommended.length > 0 && (
        <p className="recs">{r.recommended.map((n) => <span key={n} className="rec">{n}</span>)}</p>
      )}
      {r.notes && <p className="fabric-notes">{r.notes}</p>}
    </div>
  );
}

function YardageTable({ req, viewId, sizes, mySize }: { req: FabricReq; viewId: number; sizes: Size[]; mySize: Size | null }) {
  const { catalog: c } = useApp();
  const svs = c!.svByView.get(viewId) ?? [];
  const rows = sizes.map((s) => {
    const sv = svs.find((x) => x.size_id === s.size_id);
    const q = (sv ? c!.qtyBySv.get(sv.pattern_size_view_id) ?? [] : []).filter((x) => x.fabric_requirement_id === req.fabric_requirement_id);
    return { s, q };
  });
  const widths = [...new Set(rows.flatMap((r) => r.q.map((x) => x.fabric_width)))].sort((a, b) => (a ?? 0) - (b ?? 0));
  if (!widths.length) return null;
  return (
    <div className="table-block">
      <h3 className="table-title">{req.role} <span className="muted">· {req.structure}</span></h3>
      <div className="table-scroll">
        <table className="data-table">
          <thead>
            <tr>
              <th scope="col">Size</th>
              {widths.map((w) => <th key={String(w)} scope="col">{w == null ? 'Any width' : `${num(w)}″ wide`}</th>)}
            </tr>
          </thead>
          <tbody>
            {rows.filter((r) => r.q.length).map(({ s, q }) => (
              <tr key={s.size_id} className={mySize?.size_id === s.size_id ? 'mine' : ''}>
                <th scope="row">{s.label}{mySize?.size_id === s.size_id && <span className="mine-tag">Your size</span>}</th>
                {widths.map((w) => {
                  const x = q.find((y) => y.fabric_width === w);
                  return (
                    <td key={String(w)}>
                      {x ? (<>{fmtYards(x.yards_needed)} yd{x.meters_needed != null && <span className="muted"> / {fmtYards(x.meters_needed)} m</span>}</>) : '–'}
                    </td>
                  );
                })}
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </div>
  );
}

function MeasureTable({ sizes, mySize, fields, value }: {
  sizes: Size[]; mySize: Size | null; fields: readonly string[]; value: (s: Size, k: string) => number | null;
}) {
  if (!fields.length) return <p className="muted">Not given in the pattern.</p>;
  return (
    <div className="table-scroll">
      <table className="data-table">
        <thead>
          <tr><th scope="col">Size</th>{fields.map((k) => <th key={k} scope="col">{FIELD_LABEL[k]}</th>)}</tr>
        </thead>
        <tbody>
          {sizes.map((s) => (
            <tr key={s.size_id} className={mySize?.size_id === s.size_id ? 'mine' : ''}>
              <th scope="row">{s.label}</th>
              {fields.map((k) => <td key={k}>{num(value(s, k))}</td>)}
            </tr>
          ))}
        </tbody>
      </table>
      <p className="hint">Inches</p>
    </div>
  );
}

function Notes({ patternId, viewId, isOwner }: { patternId: number; viewId: number; isOwner: boolean }) {
  const { catalog: c, toast } = useApp();
  const [notes, setNotes] = useState<Note[] | null>(null);
  const [urls, setUrls] = useState<Record<string, string>>({});
  const [error, setError] = useState<string | null>(null);
  const [showOthers, setShowOthers] = useState(false);
  const [editing, setEditing] = useState<Note | 'new' | null>(null);
  const [deleting, setDeleting] = useState<Note | null>(null);
  const [busy, setBusy] = useState(false);

  const load = useCallback(async () => {
    const { data, error } = await supabase
      .from('pattern_note')
      .select('*, note_image(*)')
      .eq('pattern_id', patternId)
      .order('updated_at', { ascending: false });
    if (error) return setError(error.message);
    const list = (data as Note[]).map((n) => ({ ...n, note_image: [...n.note_image].sort((a, b) => a.sort_order - b.sort_order) }));
    setNotes(list);
    setUrls(await imageUrls(list.flatMap((n) => n.note_image.map((i) => i.storage_path))));
  }, [patternId]);

  useEffect(() => {
    setNotes(null);
    load();
  }, [load]);

  const visible = useMemo(
    () => (notes ?? []).filter((n) => showOthers || n.view_id == null || n.view_id === viewId),
    [notes, showOthers, viewId],
  );
  const otherCount = (notes ?? []).length - (notes ?? []).filter((n) => n.view_id == null || n.view_id === viewId).length;

  async function confirmDelete() {
    if (!deleting) return;
    setBusy(true);
    const own = deleting.note_image.map((i) => i.storage_path).filter((p) => p.startsWith('note-images/'));
    const { error } = await supabase.from('pattern_note').delete().eq('pattern_note_id', deleting.pattern_note_id);
    if (!error && own.length) await supabase.storage.from('note-images').remove(own.map((p) => p.slice('note-images/'.length)));
    setBusy(false);
    if (error) return toast(`Couldn’t delete: ${error.message}`);
    setDeleting(null);
    toast('Note deleted');
    load();
  }

  return (
    <section className="section notes" aria-labelledby="notes-title">
      <div className="notes-head">
        <h2 className="section-title" id="notes-title">Notes</h2>
        <div className="notes-actions">
          {otherCount > 0 && (
            <label className="check inline">
              <input type="checkbox" checked={showOthers} onChange={(e) => setShowOthers(e.target.checked)} />
              <span>Show notes for other views ({otherCount})</span>
            </label>
          )}
          {isOwner && <button className="btn btn-primary" onClick={() => setEditing('new')}>Add note</button>}
        </div>
      </div>

      {error && <p className="form-error">{error}</p>}
      {!notes ? (
        <p className="muted">Loading notes…</p>
      ) : visible.length === 0 ? (
        <p className="muted">No notes yet{isOwner ? '. Add one to record fabric plans, fit changes or tips.' : '.'}</p>
      ) : (
        <ul className="note-list">
          {visible.map((n) => (
            <li key={n.pattern_note_id} className="note">
              <div className="note-meta">
                <span className="note-tag">{n.view_id == null ? 'Whole pattern' : c!.viewById.get(n.view_id)?.label}</span>
                {n.is_private && <span className="badge private">Private</span>}
                <span className="muted">
                  {new Date(n.updated_at).toLocaleDateString(undefined, { year: 'numeric', month: 'short', day: 'numeric' })}
                  {n.updated_at !== n.created_at && ' (edited)'}
                </span>
              </div>
              <h3 className="note-title">{n.title}</h3>
              <p className="note-body">{n.body}</p>
              {n.note_image.length > 0 && (
                <ul className="note-photos">
                  {n.note_image.map((img) => (
                    <li key={img.note_image_id}>
                      <figure>
                        <PhotoImg src={urls[img.storage_path]} alt={img.caption ?? `Photo for ${n.title}`} />
                        {img.caption && <figcaption>{img.caption}</figcaption>}
                      </figure>
                    </li>
                  ))}
                </ul>
              )}
              {isOwner && (
                <div className="note-controls">
                  <button className="btn-link" onClick={() => setEditing(n)}>Edit</button>
                  <button className="btn-link danger" onClick={() => setDeleting(n)}>Delete</button>
                </div>
              )}
            </li>
          ))}
        </ul>
      )}

      {editing && (
        <NoteForm
          patternId={patternId}
          defaultViewId={viewId}
          note={editing === 'new' ? null : editing}
          urls={urls}
          onClose={() => setEditing(null)}
          onSaved={(msg) => {
            setEditing(null);
            toast(msg);
            load();
          }}
        />
      )}

      {deleting && (
        <Modal title="Delete this note?" onClose={() => !busy && setDeleting(null)}>
          <p>“{deleting.title}” and its {deleting.note_image.length} photo{deleting.note_image.length === 1 ? '' : 's'} will be deleted. This can’t be undone.</p>
          <div className="modal-actions">
            <button className="btn btn-outline" onClick={() => setDeleting(null)} disabled={busy}>Cancel</button>
            <button className="btn btn-danger" onClick={confirmDelete} disabled={busy}>{busy ? 'Deleting…' : 'Delete note'}</button>
          </div>
        </Modal>
      )}
    </section>
  );
}
