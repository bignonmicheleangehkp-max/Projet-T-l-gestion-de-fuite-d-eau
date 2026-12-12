import { useMemo } from "react";
import { Link, useParams } from "react-router-dom";
import { useAlerts, useMeasurements, useSite } from "../api/hooks";
import { fmtNum, isActive, timeAgo, worstGravite } from "../api/format";
import Loader from "../components/Loader";
import ErrorState from "../components/ErrorState";
import { StatusPill } from "../components/Badges";
import MeasurementChart from "../components/MeasurementChart";
import AlertItem from "../components/AlertItem";

export default function SiteDetailPage() {
  const { id } = useParams();
  const siteId = Number(id);
  const site = useSite(siteId);
  const measurements = useMeasurements(siteId);
  const alerts = useAlerts(siteId);

  const chartData = useMemo(
    () =>
      (measurements.data ?? []).map((m) => ({
        ts: new Date(m.timestamp).getTime(),
        flow_rate_1: m.flow_rate_1,
        flow_rate_2: m.flow_rate_2,
        pressure_1: m.pressure_1,
        pressure_2: m.pressure_2,
      })),
    [measurements.data],
  );

  if (Number.isNaN(siteId)) return <ErrorState error={new Error("Identifiant de site invalide.")} />;
  if (site.isLoading || measurements.isLoading) return <Loader />;
  if (site.isError) return <ErrorState error={site.error} onRetry={() => void site.refetch()} />;
  if (measurements.isError) return <ErrorState error={measurements.error} onRetry={() => void measurements.refetch()} />;

  const s = site.data!;
  const m = s.last_measurement;
  const siteAlerts = alerts.data ?? [];
  const gravite = worstGravite(siteAlerts.filter(isActive));
  const delta = m && m.flow_rate_1 !== null && m.flow_rate_2 !== null ? m.flow_rate_1 - m.flow_rate_2 : null;

  return (
    <>
      <Link to="/" className="back">← Tous les sites</Link>
      <div className="page-head">
        <div>
          <h1>{s.nom}</h1>
          <p className="muted">
            {s.localisation || "Localisation non renseignée"} · Dernière mesure {timeAgo(m?.timestamp)}
          </p>
        </div>
        <StatusPill gravite={gravite} />
      </div>

      <section className="stats">
        <div className="card stat">
          <span className="stat__label">Débit amont</span>
          <span className="stat__value">{fmtNum(m?.flow_rate_1)}<small> L/min</small></span>
        </div>
        <div className="card stat">
          <span className="stat__label">Débit aval</span>
          <span className="stat__value">{fmtNum(m?.flow_rate_2)}<small> L/min</small></span>
        </div>
        <div className={delta !== null && Math.abs(delta) > 0.05 ? "card stat stat--alerte" : "card stat"}>
          <span className="stat__label">Écart de débit</span>
          <span className="stat__value">{delta === null ? "—" : `${delta > 0 ? "+" : ""}${fmtNum(delta)}`}<small> L/min</small></span>
        </div>
        <div className="card stat">
          <span className="stat__label">Seuils</span>
          <span className="stat__small">
            Débit max : <b>{fmtNum(s.seuil_debit_max)}</b> L/min<br />
            Pression min : <b>{fmtNum(s.seuil_pression_min)}</b> bar
          </span>
        </div>
      </section>

      <section className="charts">
        <MeasurementChart
          title="Débits"
          unit="L/min"
          data={chartData}
          series={[
            { key: "flow_rate_1", label: "Débit 1 (amont)", color: "#38bdf8" },
            { key: "flow_rate_2", label: "Débit 2 (aval)", color: "#a78bfa" },
          ]}
          threshold={{ value: s.seuil_debit_max, label: "Seuil débit max" }}
        />
        <MeasurementChart
          title="Pressions"
          unit="bar"
          data={chartData}
          series={[
            { key: "pressure_1", label: "Pression 1", color: "#34d399" },
            { key: "pressure_2", label: "Pression 2", color: "#fbbf24" },
          ]}
          threshold={{ value: s.seuil_pression_min, label: "Seuil pression min" }}
        />
      </section>

      <h2 className="section-title">Alertes du site</h2>
      {alerts.isLoading ? (
        <Loader label="Chargement des alertes…" />
      ) : siteAlerts.length === 0 ? (
        <div className="state">Aucune alerte pour ce site.</div>
      ) : (
        <div className="stack">
          {siteAlerts.map((a) => (
            <AlertItem key={a.id} alert={a} hideSite />
          ))}
        </div>
      )}
    </>
  );
}
