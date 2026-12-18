interface LoaderProps {
  /** Plein écran (démarrage) ou intégré à la page. */
  fullscreen?: boolean;
  label?: string;
}

/** Page de chargement personnalisée : goutte qui se remplit au rythme d'une vague. */
export default function Loader({ fullscreen = false, label = "Analyse du réseau en cours…" }: LoaderProps) {
  return (
    <div className={fullscreen ? "loader loader--full" : "loader"} role="status" aria-live="polite">
      <div className="loader__stage">
        <span className="loader__ring" />
        <span className="loader__ring loader__ring--2" />
        <svg className="loader__drop" viewBox="0 0 100 120" aria-hidden="true">
          <defs>
            <clipPath id="drop-clip">
              <path d="M50 6C36 30 14 52 14 76a36 36 0 0 0 72 0C86 52 64 30 50 6z" />
            </clipPath>
            <linearGradient id="water" x1="0" y1="0" x2="0" y2="1">
              <stop offset="0" stopColor="#67e8f9" />
              <stop offset="1" stopColor="#0284c7" />
            </linearGradient>
          </defs>
          <path
            d="M50 6C36 30 14 52 14 76a36 36 0 0 0 72 0C86 52 64 30 50 6z"
            fill="rgba(56,189,248,0.08)"
            stroke="#38bdf8"
            strokeWidth="2.5"
          />
          <g clipPath="url(#drop-clip)">
            <g className="loader__fill">
              <path
                className="loader__wave loader__wave--back"
                d="M-100 0q25-12 50 0t50 0 50 0 50 0 50 0 50 0v140h-300z"
                fill="#0ea5e9"
                opacity="0.5"
              />
              <path
                className="loader__wave"
                d="M-100 0q25 12 50 0t50 0 50 0 50 0 50 0 50 0v140h-300z"
                fill="url(#water)"
              />
            </g>
          </g>
        </svg>
      </div>
      {fullscreen && <div className="loader__brand">Aqua<span>Watch</span></div>}
      <p className="loader__label">{label}</p>
    </div>
  );
}
