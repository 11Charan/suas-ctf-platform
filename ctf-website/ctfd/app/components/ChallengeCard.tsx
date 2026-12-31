
import { CheckCircle2, LockKeyhole, Flag } from "lucide-react";
import { Challenge } from "@/app/types/challenge";

interface ChallengeCardProps {
  challenge: Challenge;
  onClick: (challenge: Challenge) => void;
}

export default function ChallengeCard({
  challenge,
  onClick,
}: ChallengeCardProps) {
  return (
    <button
      className={`challenge-card ${challenge.solved ? "solved" : ""}`}
      onClick={() => onClick(challenge)}
    >
      <div className="challenge-card-top">
        <span className="challenge-category">
          {challenge.category}
        </span>

        {challenge.solved ? (
          <CheckCircle2 size={20} className="solved-icon" />
        ) : (
          <LockKeyhole size={18} className="unsolved-icon" />
        )}
      </div>

      <h3>{challenge.title}</h3>

      <p className="challenge-description">
        {challenge.description}
      </p>

      <div className="challenge-card-footer">
        <div className="challenge-meta">
          <span className={`difficulty ${challenge.difficulty.toLowerCase()}`}>
            {challenge.difficulty}
          </span>

          <span className="points">
            <Flag size={14} />
            {challenge.points} pts
          </span>
        </div>

        <span className={`solve-status ${challenge.solved ? "complete" : ""}`}>
          {challenge.solved ? "SOLVED" : "UNSOLVED"}
        </span>
      </div>
    </button>
  );
}
