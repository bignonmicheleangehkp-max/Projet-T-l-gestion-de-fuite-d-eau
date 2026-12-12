import { useState } from "react";
import { Link } from "react-router-dom";
import { useAcquitter, useNotifications } from "../api/hooks";
import { fmtDateTime, isActive, typeLabel } from "../api/format";
import type { Alert } from "../api/types";
import { CanalTag, GraviteBadge, NotifBadge } from "./Badges";

interface Props {
  alert: Alert;
  /** Masque le lien vers le site (page détail du site). */
  hideSite?: boolean;
}

export default function AlertItem({ alert, hideSite = false }: Props) {
  const [open, setOpen] = useState(false);
  const acquitter = useAcquitter();
  const notifs = useNotifications(alert.id, open);
  const active = isActive(alert);

  return (
    <article className={`alert alert--${alert.gravite} ${active ? "" : "alert--done"}`}>
      <div className="alert__main">
        <div className="alert__top">
          <GraviteBadge gravite={alert.gravite} />
          <strong>{typeLabel(alert.type)}</strong>
          {!hideSite && (
            <Link to={`/sites/${alert.site}`} className="alert__site">
              {alert.site_nom}
            </Link>
          )}
          <span className="muted alert__date">{fmtDateTime(alert.created_at)}</span>
        </div>
        <p className="alert__msg">{alert.message}</p>
        <div className="alert__meta">
          {!active && <span className="tag tag--ok">Résolue {fmtDateTime(alert.resolved_at)}</span>}
          {alert.acquittee_le ? (
            <span className="tag tag--ack">
              Acquittée {fmtDateTime(alert.acquittee_le)}
              {alert.acquittee_par_nom ? ` par ${alert.acquittee_par_nom}` : ""}
            </span>
          ) : (
            active && <span className="tag tag--pending">Non acquittée</span>
          )}
          {alert.niveau_escalade > 0 && <span className="tag tag--esc">Escalade niveau {alert.niveau_escalade}</span>}
        </div>
      </div>

      <div className="alert__actions">
        {active && !alert.acquittee_le && (
          <button
            className="btn btn--primary btn--sm"
            disabled={acquitter.isPending}
            onClick={() => acquitter.mutate(alert.id)}
          >
            {acquitter.isPending ? "…" : "Acquitter"}
          </button>
        )}
        <button className="btn btn--ghost btn--sm" onClick={() => setOpen((o) => !o)} aria-expanded={open}>
          {open ? "Masquer" : "Notifications"}
        </button>
      </div>

      {acquitter.isError && <p className="form-error alert__full">{(acquitter.error as Error).message}</p>}

      {open && (
        <div className="alert__notifs alert__full">
          {notifs.isLoading && <p className="muted">Chargement…</p>}
          {notifs.isError && <p className="form-error">{(notifs.error as Error).message}</p>}
          {notifs.data && notifs.data.length === 0 && <p className="muted">Aucune notification envoyée pour cette alerte.</p>}
          {notifs.data && notifs.data.length > 0 && (
            <ul>
              {notifs.data.map((n) => (
                <li key={n.id}>
                  <CanalTag canal={n.canal} />
                  <span className="notifs__who">{n.contact_nom}</span>
                  <NotifBadge statut={n.statut} />
                  <span className="muted notifs__date">{fmtDateTime(n.sent_at ?? n.created_at)}</span>
                  {n.erreur && <span className="notifs__err">{n.erreur}</span>}
                </li>
              ))}
            </ul>
          )}
        </div>
      )}
    </article>
  );
}
