import { useState, type FormEvent } from "react";
import { Navigate, useLocation, useNavigate } from "react-router-dom";
import { useAuth } from "../auth/AuthContext";

export default function LoginPage() {
  const { login, isAuthenticated } = useAuth();
  const navigate = useNavigate();
  const location = useLocation();
  const from = (location.state as { from?: string } | null)?.from ?? "/";

  const [username, setUsername] = useState("");
  const [password, setPassword] = useState("");
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);

  if (isAuthenticated) return <Navigate to={from} replace />;

  async function onSubmit(e: FormEvent) {
    e.preventDefault();
    setError(null);
    setBusy(true);
    try {
      await login(username.trim(), password);
      navigate(from, { replace: true });
    } catch (err) {
      setError(
        err instanceof Error && err.message.startsWith("Erreur 400")
          ? "Identifiant ou mot de passe incorrect."
          : err instanceof Error
            ? err.message
            : "Connexion impossible.",
      );
    } finally {
      setBusy(false);
    }
  }

  return (
    <div className="login">
      <div className="login__bg" aria-hidden="true" />
      <form className="login__card" onSubmit={onSubmit}>
        <div className="login__logo">
          <svg viewBox="0 0 64 64" width="44" height="44" aria-hidden="true">
            <defs>
              <linearGradient id="ll" x1="0" y1="0" x2="0" y2="1">
                <stop offset="0" stopColor="#67e8f9" />
                <stop offset="1" stopColor="#0ea5e9" />
              </linearGradient>
            </defs>
            <path d="M32 6C25 18 15 27 15 38a17 17 0 0 0 34 0c0-11-10-20-17-32z" fill="url(#ll)" />
          </svg>
        </div>
        <h1>
          Aqua<span>Watch</span>
        </h1>
        <p className="login__sub">Surveillance des fuites d'eau en temps réel</p>

        <label className="field">
          <span>Identifiant</span>
          <input
            autoFocus
            autoComplete="username"
            value={username}
            onChange={(e) => setUsername(e.target.value)}
            required
          />
        </label>
        <label className="field">
          <span>Mot de passe</span>
          <input
            type="password"
            autoComplete="current-password"
            value={password}
            onChange={(e) => setPassword(e.target.value)}
            required
          />
        </label>

        {error && <div className="form-error" role="alert">{error}</div>}

        <button className="btn btn--primary btn--block" disabled={busy || !username || !password}>
          {busy ? "Connexion…" : "Se connecter"}
        </button>
      </form>
    </div>
  );
}
