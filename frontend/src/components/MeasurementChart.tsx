import { CartesianGrid, Legend, Line, LineChart, ReferenceLine, ResponsiveContainer, Tooltip, XAxis, YAxis } from "recharts";
import { fmtTime } from "../api/format";

export interface ChartSeries {
  key: string;
  label: string;
  color: string;
}

interface Props {
  title: string;
  unit: string;
  data: Record<string, number | string | null>[];
  series: ChartSeries[];
  threshold?: { value: number | null; label: string };
}

export default function MeasurementChart({ title, unit, data, series, threshold }: Props) {
  const hasData = data.some((d) => series.some((s) => typeof d[s.key] === "number"));

  return (
    <div className="card chart">
      <div className="chart__head">
        <h3>{title}</h3>
        <span className="muted">{unit}</span>
      </div>
      {!hasData ? (
        <div className="chart__empty">Aucune mesure pour cette période.</div>
      ) : (
        <ResponsiveContainer width="100%" height={260}>
          <LineChart data={data} margin={{ top: 8, right: 12, bottom: 0, left: -12 }}>
            <CartesianGrid stroke="rgba(148,163,184,0.12)" vertical={false} />
            <XAxis
              dataKey="ts"
              tickFormatter={(v: number) => fmtTime(v).slice(0, 5)}
              stroke="#64748b"
              tick={{ fontSize: 11 }}
              minTickGap={32}
            />
            <YAxis stroke="#64748b" tick={{ fontSize: 11 }} width={44} />
            <Tooltip
              contentStyle={{
                background: "#0b1d30",
                border: "1px solid rgba(148,163,184,0.25)",
                borderRadius: 10,
                fontSize: 12,
              }}
              labelFormatter={(v) => fmtTime(Number(v))}
              formatter={(value, name) => [`${value} ${unit}`, name]}
            />
            <Legend wrapperStyle={{ fontSize: 12 }} />
            {threshold && threshold.value !== null && (
              <ReferenceLine
                ifOverflow="extendDomain"
                y={threshold.value}
                stroke="#f87171"
                strokeDasharray="5 4"
                label={{ value: threshold.label, fill: "#f87171", fontSize: 11, position: "insideTopRight" }}
              />
            )}
            {series.map((s) => (
              <Line
                key={s.key}
                type="monotone"
                dataKey={s.key}
                name={s.label}
                stroke={s.color}
                strokeWidth={2}
                dot={false}
                connectNulls
                isAnimationActive={false}
              />
            ))}
          </LineChart>
        </ResponsiveContainer>
      )}
    </div>
  );
}
