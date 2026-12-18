import { createContext, useCallback, useContext, useEffect, useMemo, useState, type ReactNode } from "react";
import { useQueryClient } from "@tanstack/react-query";
import { login as apiLogin } from "../api/hooks";
import { session, setUnauthorizedHandler } from "../api/client";

interface AuthValue {
  username: string | null;
  isAuthenticated: boolean;
  login: (username: string, password: string) => Promise<void>;
  logout: () => void;
}

const AuthContext = createContext<AuthValue | null>(null);

export function AuthProvider({ children }: { children: ReactNode }) {
  const qc = useQueryClient();
  const [username, setUsername] = useState<string | null>(() =>
    session.getToken() ? session.getUser() ?? "Utilisateur" : null,
  );

  const logout = useCallback(() => {
    session.clear();
    setUsername(null);
    qc.clear();
  }, [qc]);

  const login = useCallback(async (user: string, password: string) => {
    const res = await apiLogin(user, password);
    const name = res.username ?? res.user?.username ?? user;
    session.save(res.token, name);
    setUsername(name);
  }, []);

  useEffect(() => {
    setUnauthorizedHandler(logout);
    return () => setUnauthorizedHandler(null);
  }, [logout]);

  const value = useMemo(
    () => ({ username, isAuthenticated: username !== null, login, logout }),
    [username, login, logout],
  );
  return <AuthContext.Provider value={value}>{children}</AuthContext.Provider>;
}

export function useAuth(): AuthValue {
  const ctx = useContext(AuthContext);
  if (!ctx) throw new Error("useAuth doit être utilisé dans <AuthProvider>");
  return ctx;
}
