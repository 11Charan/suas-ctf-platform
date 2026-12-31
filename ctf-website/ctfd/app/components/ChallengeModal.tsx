
"use client";
import { useState } from "react";
import {
  X,
  Flag,
  Download,
  Terminal,
  CheckCircle2,
  Copy,
} from "lucide-react";
import { Challenge } from "@/app/types/challenge";

interface ChallengeModalProps {
  challenge: Challenge;
  onClose: () => void;
}

export default function ChallengeModal({
  challenge,
  onClose,
}: ChallengeModalProps) {
  const [flag, setFlag] = useState("");
  const [message, setMessage] = useState("");

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();

    if (!flag.trim()) {
      setMessage("Please enter a flag.");
      return;
    }
    //Need to connect it to the backend, Maria will do it
    
  };

  const copyConnection = async () => {
    if (challenge.connection) {
      await navigator.clipboard.writeText(challenge.connection);
    }
  };

  return (
    <div className="modal-overlay" onClick={onClose}>
      <div
        className="challenge-modal"
        onClick={(e) => e.stopPropagation()}
      >
        <div className="modal-header">
          <div>
            <span className="challenge-category">
              {challenge.category}
            </span>
            <h2>{challenge.title}</h2>
          </div>

          <button className="icon-button" onClick={onClose}>
            <X size={21} />
          </button>
        </div>

        <div className="modal-body">
          <div className="modal-meta">
            <span className={`difficulty ${challenge.difficulty.toLowerCase()}`}>
              {challenge.difficulty}
            </span>
            <span className="points">
              <Flag size={14} />
              {challenge.points} points
            </span>
            {challenge.solved && (
              <span className="solved-label">
                <CheckCircle2 size={15} /> Solved
              </span>
            )}
          </div>

          <section className="modal-section">
            <h3>Description</h3>
            <p>{challenge.description}</p>
          </section>

          {challenge.connection && (
            <section className="modal-section">
              <h3>
                <Terminal size={16} />
                Connection Information
              </h3>

              <div className="connection-box">
                <code>{challenge.connection}</code>
                <button
                  className="icon-button"
                  onClick={copyConnection}
                  title="Copy connection command"
                >
                  <Copy size={16} />
                </button>
              </div>
            </section>
          )}

          <section className="modal-section">
            <h3>
              <Download size={16} />
              Challenge Files
            </h3>

            <div className="attachment-placeholder">
              Challenge attachments will be available here.
            </div>
          </section>

          <section className="modal-section">
            <h3>
              <Flag size={16} />
              Submit Flag
            </h3>

            <form onSubmit={handleSubmit}>
              <input
                type="text"
                value={flag}
                onChange={(e) => {
                  setFlag(e.target.value);
                  setMessage("");
                }}
                placeholder="SMP{your_flag_here}"
                className="flag-input"
                disabled={challenge.solved}
              />

              <button
                type="submit"
                className="submit-button"
                disabled={challenge.solved}
              >
                Submit Flag
              </button>
            </form>

            {message && (
              <p className="form-message">{message}</p>
            )}
          </section>
        </div>
      </div>
    </div>
  );
}
