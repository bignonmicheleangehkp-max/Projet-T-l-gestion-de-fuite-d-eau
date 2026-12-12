import { NavLink, Outlet } from "react-router-dom";
import { useIsFetching } from "@tanstack/react-query";
import { useAuth } from "../auth/AuthContext";
import { useAlerts } from "../api/hooks";
import { isActive } from "../api/format";
import { USE_MOCK } from "../api/client";

function DropLogo() {
  return (
    <svg viewBox="0 0 64 64" width="28" height="28" aria-hidden="true">
      <defs>
        <linearGradient id="lg" x1="0" y1="0" x2="0" y2="1">
          <stop offset="0" stopColor="#67e8f9" />
          <stop offset="1" stopColor="#0ea5e9" />
        </linearGradient>
      </defs>
      <path d="M32 6C25 18 15 27 15 38a17 17 0 0 0 34 0c0-11-10-20-17-32z" fill="url(#lg)" />
    </svg>
  );
}

export default function Layout() {
  const { username, logout } = useAuth();
  const fetching = useIsFetching() > 0;
  const { data: alerts } = useAlerts();
  const activeCount = (alerts ?? []).filter((a) => isActive(a) && !a.acquittee_le).length;

  return (
    <div className="shell">
      <header className="topbar">
        <div className="topbar__inner">
          <NavLink to="/" className="brand">
            <DropLogo />
            <span>
              Aqua<b>Watch</b>
            </span>
          </NavLink>

          <nav className="nav">
            <NavLink to="/" end className={({ isActive: on }) => (on ? "nav__link is-on" : "nav__link")}>
              Sites
            </NavLink>
            <NavLink to="/alertes" className={({ isActive: on }) => (on ? "nav__link is-on" : "nav__link")}>
              Alertes
              {activeCount > 0 && <span className="nav__count">{activeCount}</span>}
            </NavLink>
          </nav>

          <div className="topbar__right">
            <span className={fetching ? "live live--busy" : "live"} title="Actualisation automatique toutes les 10 secondes">
              <i /> Direct
            </span>
            <span className="user">{username}</span>
            <button className="btn btn--ghost btn--sm" onClick={logout}>
              Déconnexion
            </button>
          </div>
        </div>
      </header>
      {USE_MOCK && (
        <div className="demo">Mode démo : données fictives, aucun backend connecté (VITE_USE_MOCK=false pour le désactiver).</div>
      )}
      <main className="content">
        <Outlet />
      </main>
    </div>
  );
}
