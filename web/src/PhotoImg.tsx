import { useState } from 'react';

/** A note photo, with a readable placeholder when the browser can't show the file. */
export default function PhotoImg({ src, alt }: { src?: string; alt: string }) {
  const [failed, setFailed] = useState(false);
  if (!src || failed) {
    return <div className="img-missing photo-fallback">{src ? 'This browser can’t show this photo' : 'Photo'}</div>;
  }
  return <img src={src} alt={alt} onError={() => setFailed(true)} />;
}
