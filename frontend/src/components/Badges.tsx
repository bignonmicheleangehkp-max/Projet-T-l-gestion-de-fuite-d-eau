import { canalLabel, graviteLabel } from "../api/format";
import type { Canal, Gravite, NotifStatut } from "../api/types";

export function GraviteBadge({ gravite }: { gravite: Gravite }) {
  return <span className={`badge badge--${gravite}`}>{graviteLabel[gravite]}</span>;
}

export function StatusPill({ gravite }: { gravite: Gravite | null }) {
  if (!gravite) return <span className="pill pill--ok"><i /> Normal</span>;
  return (
    <span className={`pill pill--${gravite}`}>
      <i /> {gravite === "critique" ? "Fuite critique" : gravite === "alerte" ? "Alerte active" : "À surveiller"}
    </span>
  );
}

const notifLabel: Record<NotifStatut, string> = {
  envoye: "Envoyé",
  en_attente: "En attente",
  echec: "Échec",
};

export function NotifBadge({ statut }: { statut: NotifStatut }) {
  return <span className={`notif notif--${statut}`}>{notifLabel[statut]}</span>;
}

export function CanalTag({ canal }: { canal: Canal }) {
  return <span className="canal">{canalLabel[canal]}</span>;
}
