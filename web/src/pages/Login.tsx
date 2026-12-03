import { useState, type FormEvent } from 'react';
import { publicImageUrl, supabase } from '../supabase';

export default function Login() {
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);

  async function submit(e: FormEvent) {
    e.preventDefault();
    setBusy(true);
    setError(null);
    const { error } = await supabase.auth.signInWithPassword({ email: email.trim(), password });
    setBusy(false);
    if (error) setError(error.message === 'Invalid login credentials' ? 'That email and password don’t match.' : error.message);
  }

  return (
    <div className="login-page">
      <div className="login-art" aria-hidden="true">
        <img src={publicImageUrl('view-images/mave-maxi-flats.png') ?? ''} alt="" />
      </div>
      <form className="login-card" onSubmit={submit} noValidate>
        <span className="brand-mark big" aria-hidden="true">✂</span>
        <p className="eyebrow">The Pattern Library</p>
        <h1>Sign in</h1>
        <p className="muted">A private library of sewing patterns. Sign in to browse.</p>
        <label className="field">
          <span>Email</span>
          <input type="email" autoComplete="username" value={email} onChange={(e) => setEmail(e.target.value)} required />
        </label>
        <label className="field">
          <span>Password</span>
          <input type="password" autoComplete="current-password" value={password} onChange={(e) => setPassword(e.target.value)} required />
        </label>
        {error && <p className="form-error" role="alert">{error}</p>}
        <button className="btn btn-primary btn-block" disabled={busy || !email || !password}>
          {busy ? 'Signing in…' : 'Sign in'}
        </button>
      </form>
    </div>
  );
}
