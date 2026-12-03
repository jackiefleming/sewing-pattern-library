import { StrictMode } from 'react';
import { createRoot } from 'react-dom/client';
import { HashRouter, Navigate, NavLink, Route, Routes, Link } from 'react-router-dom';
import { AppProvider, useApp } from './app-state';
import Login from './pages/Login';
import CatalogPage from './pages/CatalogPage';
import ViewPage from './pages/ViewPage';
import Dashboard from './pages/Dashboard';
import './styles.css';

function Shell() {
  const { session, role, authReady, catalog, catalogError, signOut } = useApp();

  if (!authReady) return <div className="page-loading">Loading…</div>;
  if (!session) return <Login />;

  return (
    <>
      <header className="site-header">
        <div className="site-header-inner">
          <Link to="/" className="brand">
            <span className="brand-mark" aria-hidden="true">✂</span>
            <span>
              <span className="brand-name">The Pattern Library</span>
              <span className="brand-sub">Sewing patterns, sized for you</span>
            </span>
          </Link>
          <nav className="site-nav" aria-label="Main">
            <NavLink to="/" end>Shop the library</NavLink>
            {role === 'owner' && <NavLink to="/dashboard">Dashboard</NavLink>}
          </nav>
          <div className="account">
            <span className="account-email">{session.user.email}</span>
            <span className={`role-badge role-${role ?? 'none'}`}>{role ?? 'no role'}</span>
            <button className="btn-link" onClick={signOut}>Sign out</button>
          </div>
        </div>
      </header>
      <main id="main">
        {!role ? (
          <div className="empty-state">
            <h1>No access yet</h1>
            <p>This account has no role in the library. Ask the owner to add you.</p>
          </div>
        ) : catalogError ? (
          <div className="empty-state"><h1>Couldn’t load the library</h1><p>{catalogError}</p></div>
        ) : !catalog ? (
          <div className="page-loading">Loading the library…</div>
        ) : (
          <Routes>
            <Route path="/" element={<CatalogPage />} />
            <Route path="/view/:viewId" element={<ViewPage />} />
            <Route path="/dashboard" element={role === 'owner' ? <Dashboard /> : <Navigate to="/" replace />} />
            <Route path="*" element={<Navigate to="/" replace />} />
          </Routes>
        )}
      </main>
      <footer className="site-footer">BYU MBA · Databases final project · Data from 12 pattern instruction booklets</footer>
    </>
  );
}

createRoot(document.getElementById('root')!).render(
  <StrictMode>
    <HashRouter>
      <AppProvider>
        <Shell />
      </AppProvider>
    </HashRouter>
  </StrictMode>,
);
