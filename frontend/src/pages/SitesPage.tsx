import { Link } from "react-router-dom";
import { useAlerts, useSites } from "../api/hooks";
import { fmtNum, isActive, timeAgo, worstGravite } from "../api/format";
import type { Alert, Site } from "../api/types";
import Loader from "../components/Loader";
import ErrorState from "../components/ErrorState";
import { StatusPill } from "../components/Badges";

function SiteCard({ site, alerts }: { site: Site; alerts: Alert[] }) {
  const active = alerts.filter((a) => a.site === site.id && isActive(a));
  const gravite = worstGravite(active);
  const m = site.last_measurement;
  const stale = m ? Date.now() - new Date(m.timestamp).getTime() > 10 * 60 * 1000 : true;

  return (
    <Link to={`/sites/${site.id}`} className={`card site site--${gravite ?? "ok"}`}>
      <div className="site__head">
        <div>
          <h3>{site.nom}</h3>
          <p className="muted">{site.localisation || "Localisation non renseignée"}</p>
        </div>
        <StatusPill gravite={gravite} />
      </div>

      <div className="site__metrics">
        <div>
          <span className="metric__label">Débit amont</span>
          <span className="metric__value">
            {fmtNum(m?.flow_rate_1)} <small>L/min</small>
          </span>
        </div>
        <div>
          <span className="metric__label">Débit aval</span>
          <span className="metric__value">
            {fmtNum(m?.flow_rate_2)} <small>L/min</small>
          </span>
        </div>
        <div>
          <span className="metric__label">Pression 1</span>
          <span className="metric__value">
            {fmtNum(m?.pressure_1)} <small>bar</small>
          </span>
        </div>
        <div>
          <span className="metric__label">Pression 2</span>
          <span className="metric__value">
            {fmtNum(m?.pressure_2)} <small>bar</small>
          </span>
        </div>
      </div>

      <div className="site__foot">
        <span className={stale ? "muted stale" : "muted"}>
          {stale && "⚠ "}Dernière mesure : {timeAgo(m?.timestamp)}
        </span>
        <span className="muted">
          {active.length > 0 ? `${active.length} alerte${active.length > 1 ? "s" : ""} active${active.length > 1 ? "s" : ""}` : "Aucune alerte"}
        </span>
      </div>
    </Link>
  );
}

export default function SitesPage() {
  const sites = useSites();
  const alerts = useAlerts();

  if (sites.isLoading) return <Loader />;
  if (sites.isError) return <ErrorState error={sites.error} onRetry={() => void sites.refetch()} />;

  const list = sites.data ?? [];
  const all = alerts.data ?? [];
  const active = all.filter(isActive);
  const critical = active.filter((a) => a.gravite === "critique").length;
  const unacked = active.filter((a) => !a.acquittee_le).length;

  return (
    <>
      <div className="page-head">
        <div>
          <h1>Vue d'ensemble</h1>
          <p className="muted">État du réseau, actualisé toutes les 10 secondes.</p>
        </div>
      </div>

      <section className="stats">
        <div className="card stat">
          <span className="stat__label">Sites surveillés</span>
          <span className="stat__value">{list.length}</span>
        </div>
        <div className={critical ? "card stat stat--critique" : "card stat"}>
          <span className="stat__label">Alertes critiques</span>
          <span className="stat__value">{critical}</span>
        </div>
        <div className={unacked ? "card stat stat--alerte" : "card stat"}>
          <span className="stat__label">À acquitter</span>
          <span className="stat__value">{unacked}</span>
        </div>
        <div className="card stat">
          <span className="stat__label">Alertes actives</span>
          <span className="stat__value">{active.length}</span>
        </div>
      </section>

      {list.length === 0 ? (
        <div className="state">Aucun site configuré. Ajoutez-en depuis l'administration Django.</div>
      ) : (
        <section className="grid">
          {list.map((s) => (
            <SiteCard key={s.id} site={s} alerts={all} />
          ))}
        </section>
      )}
    </>
  );
}
