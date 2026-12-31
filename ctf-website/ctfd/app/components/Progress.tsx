
import { Target, CheckCircle2, Trophy } from "lucide-react";

interface ProgressStatsProps {
  total: number;
  solved: number;
  points: number;
}

export default function ProgressStats({
  total,
  solved,
  points,
}: ProgressStatsProps) {
  const percentage =
    total === 0 ? 0 : Math.round((solved / total) * 100);

  const stats = [
    {
      label: "Total Challenges",
      value: total,
      icon: Target,
    },
    {
      label: "Challenges Solved",
      value: solved,
      icon: CheckCircle2,
    },
    {
      label: "Points Earned",
      value: points,
      icon: Trophy,
    },
  ];

  return (
    <section className="stats-grid">
      {stats.map((stat) => {
        const Icon = stat.icon;

        return (
          <div className="stat-card" key={stat.label}>
            <div className="stat-top">
              <span>{stat.label}</span>
              <Icon size={19} />
            </div>

            <div className="stat-value">{stat.value}</div>

            {stat.label === "Challenges Solved" && (
              <div className="progress-track">
                <div
                  className="progress-fill"
                  style={{ width: `${percentage}%` }}
                />
              </div>
            )}
          </div>
        );
      })}
    </section>
  );
}
