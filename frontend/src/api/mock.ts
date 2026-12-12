/**
 * Mode démo : fausses données générées côté navigateur, aucun backend nécessaire.
 * Activé par défaut. Pour brancher le vrai backend : VITE_USE_MOCK=false dans .env
 */
import { ApiError } from "./errors";
import type { Alert, Measurement, Notification, Site } from "./types";

const MIN = 60_000;
const noise = (n: number) => {
  const x = Math.sin(n * 127.1) * 43758.5453;
  return x - Math.floor(x) - 0.5; // [-0.5, 0.5]
};
const iso = (t: number) => new Date(t).toISOString();
const delay = (ms = 250) => new Promise((r) => setTimeout(r, ms));

type SiteBase = Omit<Site, "last_measurement">;
const SITES: SiteBase[] = [
  { id: 1, nom: "Site_1", localisation: "Calavi", seuil_pression_min: 2.0, seuil_debit_max: 4.0 },
  { id: 2, nom: "Site_2", localisation: "Cotonou — Cadjèhoun", seuil_pression_min: 2.5, seuil_debit_max: 6.0 },
  { id: 3, nom: "Site_3", localisation: "Porto-Novo", seuil_pression_min: 1.8, seuil_debit_max: 5.0 },
];
const BASE: Record<number, { flow: number; pressure: number }> = {
  1: { flow: 3.0, pressure: 3.2 },
  2: { flow: 4.5, pressure: 3.6 },
  3: { flow: 3.8, pressure: 2.6 },
};

/** Mesure d'un site à l'instant t (déterministe par minute, avec scénarios de fuite). */
function sample(siteId: number, t: number, nowT: number, id: number): Measurement {
  const k = Math.floor(t / MIN);
  const minsAgo = Math.round((nowT - t) / MIN);
  const b = BASE[siteId];
  let f1 = b.flow + Math.sin(k / 9) * 0.5 + noise(k + siteId * 31) * 0.4;
  let f2 = f1 - 0.1 - Math.abs(noise(k * 3 + siteId)) * 0.15;
  let p1 = b.pressure + Math.sin(k / 14) * 0.25 + noise(k * 5 + siteId) * 0.12;
  let p2 = p1 - 0.15;

  if (siteId === 1 && minsAgo < 25) {
    // fuite : le débit aval chute
    f2 = f1 - 2 - Math.abs(noise(k)) * 0.6;
  }
  if (siteId === 3 && minsAgo < 15) {
    // pression sous le seuil
    p1 = 1.3 + noise(k * 7) * 0.2;
    p2 = p1 - 0.2;
  }
  const r = (v: number) => Math.round(v * 100) / 100;
  return {
    id,
    site: SITES.find((s) => s.id === siteId)!.nom,
    flow_rate_1: r(f1),
    flow_rate_2: r(f2),
    pressure_1: r(p1),
    pressure_2: r(p2),
    timestamp: iso(t),
  };
}

function measurementsFor(siteId: number, limit: number): Measurement[] {
  const nowT = Date.now();
  const out: Measurement[] = [];
  for (let i = 0; i < limit; i++) out.push(sample(siteId, nowT - i * MIN, nowT, 1000 * siteId + i));
  return out; // plus récentes d'abord, comme l'API réelle
}

const t0 = Date.now();
const ALERTS: Alert[] = [
  {
    id: 1, site: 1, site_nom: "Site_1", type: "fuite", gravite: "critique",
    message: "Fuite suspectée sur Site_1 : débit 1 = 3,1 L/min > débit 2 = 1,0 L/min ; pression en baisse.",
    statut: "notifiee", created_at: iso(t0 - 20 * MIN), resolved_at: null,
    acquittee_par: null, acquittee_par_nom: null, acquittee_le: null, niveau_escalade: 1,
  },
  {
    id: 2, site: 3, site_nom: "Site_3", type: "pression_basse", gravite: "alerte",
    message: "Pression basse sur Site_3 : pression 1 = 1,3 bar < seuil minimum 1,8 bar.",
    statut: "ouverte", created_at: iso(t0 - 12 * MIN), resolved_at: null,
    acquittee_par: null, acquittee_par_nom: null, acquittee_le: null, niveau_escalade: 0,
  },
  {
    id: 3, site: 1, site_nom: "Site_1", type: "fuite", gravite: "critique",
    message: "Fuite suspectée sur Site_1 : débit 1 = 8,0 L/min < débit 2 = 10,0 L/min.",
    statut: "resolue", created_at: iso(t0 - 2 * 24 * 60 * MIN), resolved_at: iso(t0 - 2 * 24 * 60 * MIN + 95 * MIN),
    acquittee_par: 1, acquittee_par_nom: "Jean Dupont", acquittee_le: iso(t0 - 2 * 24 * 60 * MIN + 20 * MIN), niveau_escalade: 0,
  },
  {
    id: 4, site: 2, site_nom: "Site_2", type: "pression_basse", gravite: "info",
    message: "Pression légèrement basse sur Site_2 (2,6 bar), retour à la normale.",
    statut: "resolue", created_at: iso(t0 - 5 * 24 * 60 * MIN), resolved_at: iso(t0 - 5 * 24 * 60 * MIN + 30 * MIN),
    acquittee_par: null, acquittee_par_nom: null, acquittee_le: null, niveau_escalade: 0,
  },
];

function notificationsFor(alertId: number): Notification[] {
  const a = ALERTS.find((x) => x.id === alertId);
  if (!a) return [];
  const base = new Date(a.created_at).getTime();
  const mk = (i: number, canal: Notification["canal"], statut: Notification["statut"], dt: number, erreur = ""): Notification => ({
    id: alertId * 10 + i, alert: alertId, contact_nom: "Jean Dupont", canal, statut,
    destinataire: "***", sujet: `[${a.gravite.toUpperCase()}] ${a.site_nom} - ${a.type}`, message: a.message,
    created_at: iso(base + dt), sent_at: statut === "envoye" ? iso(base + dt + 900) : null, erreur,
  });
  switch (alertId) {
    case 1: return [
      mk(1, "whatsapp", "envoye", 2_000), mk(2, "sms", "envoye", 4_000), mk(3, "email", "envoye", 6_000),
      mk(4, "appel", "echec", 8 * MIN, "Numéro injoignable (timeout après 30 s)"),
    ];
    case 2: return [mk(1, "sms", "envoye", 3_000), mk(2, "whatsapp", "en_attente", 5_000)];
    case 3: return [mk(1, "sms", "envoye", 2_000), mk(2, "email", "envoye", 4_000)];
    default: return [mk(1, "email", "envoye", 2_000)];
  }
}

function withLast(s: SiteBase): Site {
  return { ...s, last_measurement: measurementsFor(s.id, 1)[0] };
}

export async function mockApi<T>(path: string, method: "GET" | "POST", body?: unknown): Promise<T> {
  await delay();
  const [pathname, query = ""] = path.split("?");
  const q = new URLSearchParams(query);
  let m: RegExpMatchArray | null;

  if (method === "POST" && pathname === "/api/auth/login/") {
    const b = (body ?? {}) as { username?: string; password?: string };
    if (!b.username || !b.password) throw new ApiError(400, "Identifiant ou mot de passe incorrect.");
    return { token: "demo-token", username: b.username } as T;
  }
  if (pathname === "/api/sites/") return SITES.map(withLast) as T;
  if ((m = pathname.match(/^\/api\/sites\/(\d+)\/$/))) {
    const s = SITES.find((x) => x.id === Number(m![1]));
    if (!s) throw new ApiError(404, "Site introuvable");
    return withLast(s) as T;
  }
  if (pathname === "/api/measurements/") {
    const site = Number(q.get("site") ?? 1);
    const limit = Math.min(Number(q.get("limit") ?? 120), 1000);
    return measurementsFor(site, limit) as T;
  }
  if (pathname === "/api/alerts/") {
    const site = q.get("site");
    const list = ALERTS.filter((a) => !site || a.site === Number(site));
    return [...list].sort((a, b) => b.created_at.localeCompare(a.created_at)) as T;
  }
  if (method === "POST" && (m = pathname.match(/^\/api\/alerts\/(\d+)\/acquitter\/$/))) {
    const a = ALERTS.find((x) => x.id === Number(m![1]));
    if (!a) throw new ApiError(404, "Alerte introuvable");
    if (!a.acquittee_le) {
      a.acquittee_le = new Date().toISOString();
      a.acquittee_par_nom = "Vous (démo)";
    }
    return { id: a.id, acquittee_le: a.acquittee_le } as T;
  }
  if (pathname === "/api/notifications/") return notificationsFor(Number(q.get("alert"))) as T;

  throw new ApiError(404, `Route inconnue (démo) : ${pathname}`);
}
