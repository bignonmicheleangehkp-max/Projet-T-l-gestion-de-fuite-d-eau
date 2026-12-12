import type { Alert, Canal, Gravite } from "./types";

const dateTime = new Intl.DateTimeFormat("fr-FR", {
  day: "2-digit",
  month: "short",
  hour: "2-digit",
  minute: "2-digit",
});
const timeOnly = new Intl.DateTimeFormat("fr-FR", {
  hour: "2-digit",
  minute: "2-digit",
  second: "2-digit",
});

export const fmtDateTime = (iso: string | null | undefined) => (iso ? dateTime.format(new Date(iso)) : "—");
export const fmtTime = (iso: string | number | Date) => timeOnly.format(new Date(iso));

export function fmtNum(v: number | null | undefined, digits = 1): string {
  if (v === null || v === undefined) return "—";
  const rounded = Number(v.toFixed(digits));
  // évite « -0,0 » quand une petite valeur négative s'arrondit à zéro
  return (rounded === 0 ? 0 : rounded).toFixed(digits).replace(".", ",");
}

export function timeAgo(iso: string | null | undefined): string {
  if (!iso) return "aucune donnée";
  const s = Math.max(0, Math.round((Date.now() - new Date(iso).getTime()) / 1000));
  if (s < 60) return `il y a ${s} s`;
  const m = Math.round(s / 60);
  if (m < 60) return `il y a ${m} min`;
  const h = Math.round(m / 60);
  if (h < 48) return `il y a ${h} h`;
  return `il y a ${Math.round(h / 24)} j`;
}

export const graviteLabel: Record<Gravite, string> = {
  info: "Info",
  alerte: "Alerte",
  critique: "Critique",
};

export const canalLabel: Record<Canal, string> = {
  whatsapp: "WhatsApp",
  sms: "SMS",
  email: "E-mail",
  appel: "Appel",
};

export const typeLabel = (t: string) => t.replace(/_/g, " ").replace(/^./, (c) => c.toUpperCase());

/** Une alerte est « active » tant qu'elle n'est pas résolue. */
export const isActive = (a: Alert) => a.statut !== "resolue" && !a.resolved_at;

const rank: Record<Gravite, number> = { info: 1, alerte: 2, critique: 3 };
export function worstGravite(alerts: Alert[]): Gravite | null {
  let worst: Gravite | null = null;
  for (const a of alerts) if (!worst || rank[a.gravite] > rank[worst]) worst = a.gravite;
  return worst;
}
