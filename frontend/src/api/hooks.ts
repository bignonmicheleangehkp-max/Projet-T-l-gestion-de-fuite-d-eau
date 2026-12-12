import { useMutation, useQuery, useQueryClient } from "@tanstack/react-query";
import { api, unwrap } from "./client";
import type { Alert, LoginResponse, Measurement, Notification, Site } from "./types";

/** Rafraîchissement automatique des données : 10 secondes. */
export const POLL_MS = 10_000;

const poll = { refetchInterval: POLL_MS, refetchIntervalInBackground: false } as const;

export function login(username: string, password: string) {
  return api<LoginResponse>("/api/auth/login/", {
    method: "POST",
    body: { username, password },
    auth: false,
  });
}

/**
 * Le backend peut nommer la dernière mesure `derniere_mesure` (sans id ni site)
 * ou `last_measurement` (mesure complète). On normalise vers `last_measurement`.
 */
type RawSite = Omit<Site, "last_measurement"> & {
  last_measurement?: Measurement | null;
  derniere_mesure?: Partial<Measurement> | null;
};

function normalizeSite(raw: RawSite): Site {
  const dm = raw.derniere_mesure;
  const last: Measurement | null =
    raw.last_measurement ??
    (dm
      ? {
          id: dm.id ?? 0,
          site: dm.site ?? raw.nom,
          flow_rate_1: dm.flow_rate_1 ?? null,
          flow_rate_2: dm.flow_rate_2 ?? null,
          pressure_1: dm.pressure_1 ?? null,
          pressure_2: dm.pressure_2 ?? null,
          timestamp: dm.timestamp ?? new Date().toISOString(),
        }
      : null);
  return { ...raw, last_measurement: last };
}

export function useSites() {
  return useQuery({
    queryKey: ["sites"],
    queryFn: async () =>
      unwrap(await api<RawSite[] | { results: RawSite[] }>("/api/sites/")).map(normalizeSite),
    ...poll,
  });
}

export function useSite(id: number) {
  return useQuery({
    queryKey: ["site", id],
    queryFn: async () => normalizeSite(await api<RawSite>(`/api/sites/${id}/`)),
    ...poll,
  });
}

export function useMeasurements(siteId: number, limit = 120) {
  return useQuery({
    queryKey: ["measurements", siteId, limit],
    queryFn: async () => {
      const list = unwrap(
        await api<Measurement[] | { results: Measurement[] }>(
          `/api/measurements/?site=${siteId}&limit=${limit}`,
        ),
      );
      // L'API renvoie du plus récent au plus ancien ; les graphiques veulent l'inverse.
      return [...list].reverse();
    },
    ...poll,
  });
}

export function useAlerts(siteId?: number) {
  return useQuery({
    queryKey: ["alerts", siteId ?? "all"],
    queryFn: async () =>
      unwrap(
        await api<Alert[] | { results: Alert[] }>(
          siteId ? `/api/alerts/?site=${siteId}` : "/api/alerts/",
        ),
      ),
    ...poll,
  });
}

export function useNotifications(alertId: number, enabled: boolean) {
  return useQuery({
    queryKey: ["notifications", alertId],
    queryFn: async () =>
      unwrap(
        await api<Notification[] | { results: Notification[] }>(
          `/api/notifications/?alert=${alertId}`,
        ),
      ),
    enabled,
    ...poll,
  });
}

export function useAcquitter() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: (alertId: number) =>
      api<{ id: number; acquittee_le: string }>(`/api/alerts/${alertId}/acquitter/`, {
        method: "POST",
        body: {},
      }),
    onSuccess: () => {
      void qc.invalidateQueries({ queryKey: ["alerts"] });
    },
  });
}
