import { ApiError } from "./errors";
import { mockApi } from "./mock";

const BASE = (import.meta.env.VITE_API_URL ?? "").replace(/\/$/, "");
const TOKEN_KEY = "aquawatch_token";
const USER_KEY = "aquawatch_user";

export const session = {
  getToken: () => localStorage.getItem(TOKEN_KEY),
  getUser: () => {
    const u = localStorage.getItem(USER_KEY);
    return u && u !== "undefined" ? u : null;
  },
  save(token: string, username: string) {
    localStorage.setItem(TOKEN_KEY, token);
    localStorage.setItem(USER_KEY, username);
  },
  clear() {
    localStorage.removeItem(TOKEN_KEY);
    localStorage.removeItem(USER_KEY);
  },
};

export { ApiError };

/** Mode démo (données fictives, sans backend). Actif sauf si VITE_USE_MOCK=false. */
export const USE_MOCK = import.meta.env.VITE_USE_MOCK !== "false";

let unauthorizedHandler: (() => void) | null = null;
export function setUnauthorizedHandler(fn: (() => void) | null) {
  unauthorizedHandler = fn;
}

interface RequestOptions {
  method?: "GET" | "POST";
  body?: unknown;
  auth?: boolean;
}

export async function api<T>(path: string, opts: RequestOptions = {}): Promise<T> {
  const { method = "GET", body, auth = true } = opts;
  if (USE_MOCK) return mockApi<T>(path, method, body);
  const headers: Record<string, string> = { Accept: "application/json" };
  if (body !== undefined) headers["Content-Type"] = "application/json";
  const token = session.getToken();
  if (auth && token) headers.Authorization = `Token ${token}`;

  let res: Response;
  try {
    res = await fetch(`${BASE}${path}`, {
      method,
      headers,
      body: body !== undefined ? JSON.stringify(body) : undefined,
    });
  } catch {
    throw new ApiError(0, "Serveur injoignable. Vérifiez que le backend est démarré.");
  }

  if (res.status === 401 && auth) {
    unauthorizedHandler?.();
    throw new ApiError(401, "Session expirée, veuillez vous reconnecter.");
  }

  const text = await res.text();
  const data = text ? safeJson(text) : null;

  if (!res.ok) {
    throw new ApiError(res.status, errorMessage(data, res.status));
  }
  return data as T;
}

function errorMessage(data: unknown, status: number): string {
  if (data && typeof data === "object") {
    const obj = data as Record<string, unknown>;
    const raw = obj.detail ?? obj.non_field_errors;
    if (raw !== undefined && raw !== null) return String(raw);
  }
  return `Erreur ${status}`;
}

function safeJson(text: string): unknown {
  try {
    return JSON.parse(text);
  } catch {
    return null;
  }
}

/** DRF renvoie une liste simple, ou {results: [...]} si la pagination est activée. */
export function unwrap<T>(data: T[] | { results: T[] } | null): T[] {
  if (!data) return [];
  return Array.isArray(data) ? data : data.results;
}
