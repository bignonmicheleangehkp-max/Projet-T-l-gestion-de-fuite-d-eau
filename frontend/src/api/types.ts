export type Gravite = "info" | "alerte" | "critique";
export type AlertStatut = "ouverte" | "notifiee" | "resolue";
export type Canal = "whatsapp" | "sms" | "email" | "appel";
export type NotifStatut = "en_attente" | "envoye" | "echec";

export interface Measurement {
  id: number;
  /** Nom du site (SlugRelatedField sur `nom`). */
  site: string;
  flow_rate_1: number | null;
  flow_rate_2: number | null;
  pressure_1: number | null;
  pressure_2: number | null;
  timestamp: string;
}

export interface Site {
  id: number;
  nom: string;
  localisation: string;
  seuil_pression_min: number | null;
  seuil_debit_max: number | null;
  last_measurement: Measurement | null;
}

export interface Alert {
  id: number;
  site: number;
  site_nom: string;
  type: string;
  gravite: Gravite;
  message: string;
  statut: AlertStatut;
  created_at: string;
  resolved_at: string | null;
  acquittee_par: number | null;
  acquittee_par_nom: string | null;
  acquittee_le: string | null;
  niveau_escalade: number;
}

export interface Notification {
  id: number;
  alert: number;
  contact_nom: string;
  canal: Canal;
  statut: NotifStatut;
  destinataire: string;
  sujet: string;
  message: string;
  created_at: string;
  sent_at: string | null;
  erreur: string;
}

export interface LoginResponse {
  token: string;
  /** Selon le backend : `username` ou `user.username` (parfois absent). */
  username?: string;
  user?: { username?: string };
}
