import { createContext, useCallback, useContext, useEffect, useState, type ReactNode } from 'react';
import type { Session } from '@supabase/supabase-js';
import { supabase } from './supabase';
import { loadCatalog } from './catalog';
import type { Catalog, Role } from './types';
import type { Measurements, WidthGroup } from './logic';

export interface Filters {
  measurements: Measurements;
  yardsOn: boolean;
  yards: number;
  width: WidthGroup;
  structures: string[];
  sleeves: string[];
  inseamOn: boolean;
  inseam: [number, number];
  categories: string[];
  difficulties: string[];
  designers: string[];
  sort: 'az' | 'fabric' | 'difficulty' | 'recent';
}

export const EMPTY_FILTERS: Filters = {
  measurements: { bust: null, waist: null, hip: null },
  yardsOn: false,
  yards: 3,
  width: 'wide',
  structures: [],
  sleeves: [],
  inseamOn: false,
  inseam: [0, 40],
  categories: [],
  difficulties: [],
  designers: [],
  sort: 'az',
};

interface AppState {
  session: Session | null;
  role: Role | null;
  authReady: boolean;
  catalog: Catalog | null;
  catalogError: string | null;
  filters: Filters;
  setFilters: (f: Filters | ((f: Filters) => Filters)) => void;
  toast: (msg: string) => void;
  signOut: () => Promise<void>;
}

const Ctx = createContext<AppState | null>(null);
export const useApp = () => useContext(Ctx)!;

const STORAGE_KEY = 'sewing.filters.v1';

function loadFilters(): Filters {
  try {
    const raw = localStorage.getItem(STORAGE_KEY);
    return raw ? { ...EMPTY_FILTERS, ...JSON.parse(raw) } : EMPTY_FILTERS;
  } catch {
    return EMPTY_FILTERS;
  }
}

export function AppProvider({ children }: { children: ReactNode }) {
  const [session, setSession] = useState<Session | null>(null);
  const [role, setRole] = useState<Role | null>(null);
  const [authReady, setAuthReady] = useState(false);
  const [catalog, setCatalog] = useState<Catalog | null>(null);
  const [catalogError, setCatalogError] = useState<string | null>(null);
  const [filters, setFilters] = useState<Filters>(loadFilters);
  const [toastMsg, setToastMsg] = useState<string | null>(null);

  useEffect(() => {
    supabase.auth.getSession().then(({ data }) => {
      setSession(data.session);
      if (!data.session) setAuthReady(true);
    });
    const { data } = supabase.auth.onAuthStateChange((_e, s) => setSession(s));
    return () => data.subscription.unsubscribe();
  }, []);

  const userId = session?.user.id;
  useEffect(() => {
    if (!userId) {
      setRole(null);
      setCatalog(null);
      return;
    }
    setAuthReady(false); // hold the loading screen until the role is known
    let live = true;
    (async () => {
      const { data } = await supabase.schema('app').from('user_role').select('role').eq('user_id', userId).maybeSingle();
      if (!live) return;
      setRole((data?.role as Role) ?? null);
      setAuthReady(true);
      try {
        const c = await loadCatalog();
        if (live) setCatalog(c);
      } catch (e) {
        if (live) setCatalogError((e as Error).message);
      }
    })();
    return () => {
      live = false;
    };
  }, [userId]);

  useEffect(() => {
    localStorage.setItem(STORAGE_KEY, JSON.stringify(filters));
  }, [filters]);

  const toast = useCallback((msg: string) => {
    setToastMsg(msg);
    window.setTimeout(() => setToastMsg((m) => (m === msg ? null : m)), 3200);
  }, []);

  const signOut = useCallback(async () => {
    await supabase.auth.signOut();
    setSession(null);
  }, []);

  return (
    <Ctx.Provider value={{ session, role, authReady, catalog, catalogError, filters, setFilters, toast, signOut }}>
      {children}
      <div className="toast-region" role="status" aria-live="polite">
        {toastMsg && <div className="toast">{toastMsg}</div>}
      </div>
    </Ctx.Provider>
  );
}
