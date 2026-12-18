import { useState } from "react";
import { useAlerts } from "../api/hooks";
import { isActive } from "../api/format";
import Loader from "../components/Loader";
import ErrorState from "../components/ErrorState";
import AlertItem from "../components/AlertItem";

type Filter = "actives" | "toutes" | "resolues";

export default function AlertsPage() {
  const alerts = useAlerts();
  const [filter, setFilter] = useState<Filter>("actives");

  if (alerts.isLoading) return <Loader />;
  if (alerts.isError) return <ErrorState error={alerts.error} onRetry={() => void alerts.refetch()} />;

  const all = alerts.data ?? [];
  const counts = {
    actives: all.filter(isActive).length,
    toutes: all.length,
    resolues: all.filter((a) => !isActive(a)).length,
  };
  const shown = all.filter((a) => (filter === "toutes" ? true : filter === "actives" ? isActive(a) : !isActive(a)));

  const tabs: { id: Filter; label: string }[] = [
    { id: "actives", label: "Actives" },
    { id: "resolues", label: "Résolues" },
    { id: "toutes", label: "Toutes" },
  ];

  return (
    <>
      <div className="page-head">
        <div>
          <h1>Alertes</h1>
          <p className="muted">Acquittez les alertes et consultez l'historique des notifications envoyées.</p>
        </div>
        <div className="tabs" role="tablist">
          {tabs.map((t) => (
            <button
              key={t.id}
              role="tab"
              aria-selected={filter === t.id}
              className={filter === t.id ? "tab is-on" : "tab"}
              onClick={() => setFilter(t.id)}
            >
              {t.label} <span>{counts[t.id]}</span>
            </button>
          ))}
        </div>
      </div>

      {shown.length === 0 ? (
        <div className="state">{filter === "actives" ? "Aucune alerte active. Tout est normal. 💧" : "Aucune alerte."}</div>
      ) : (
        <div className="stack">
          {shown.map((a) => (
            <AlertItem key={a.id} alert={a} />
          ))}
        </div>
      )}
    </>
  );
}
