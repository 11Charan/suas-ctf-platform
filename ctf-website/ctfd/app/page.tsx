"use client";

import { useState } from "react";
import { X } from "lucide-react";
import type { FormEvent } from "react";
import {Challenge}  from "@/app/types/challenge";
import { challenges } from "@/app/data/seed";


export default function ChallengesPage() {
  const [selected, setSelected] = useState<Challenge | null>(null);
  const [flag, setFlag] = useState("");
  const [message, setMessage] = useState("");

  const categories = Array.from(
    new Set(challenges.map((challenge) => challenge.category))
  );

  function closeModal() {
    setSelected(null);
    setFlag("");
    setMessage("");
  }

  function submitFlag(e: FormEvent) {
    e.preventDefault();
    setMessage("Flag verification will be connected to the backend soon.");
  }

  return (
    <main>
      {/* Navigation */}
      <nav className="ctfd-navbar">
        <div className="navbar-inner">
          <a className="ctfd-logo" href="/">Operation Mole</a>

          <div className="navbar-links">
            <a href="/" className="active">Challenges</a>
          </div>
        </div>
      </nav>

      <header className="page-banner">
        <h1>Challenges</h1>
      </header>

      <section className="challenges-container">
        {categories.map((category) => {
          const categoryChallenges = challenges.filter(
            (challenge) => challenge.category === category
          );

          return (
            <section className="challenge-category" key={category}>
              <h2>{category}</h2>

              <div className="challenge-grid">
                {categoryChallenges.map((challenge) => (
                  <button
                    key={challenge.id}
                    className="ctfd-challenge-card"
                    onClick={() => setSelected(challenge)}
                  >
                    <span className="challenge-title">
                      {challenge.title}
                    </span>

                    <span className="challenge-points">
                      {challenge.points}
                    </span>
                  </button>
                ))}
              </div>
            </section>
          );
        })}
      </section>

      {selected && (
        <div className="modal-backdrop" onClick={closeModal}>
          <div
            className="ctfd-modal"
            onClick={(e) => e.stopPropagation()}
          >
            <div className="modal-header">
              <h2>{selected.title}</h2>
              <button onClick={closeModal} aria-label="Close">
                <X size={21} />
              </button>
            </div>

            <div className="modal-content">
              <div className="modal-challenge-info">
                <span>{selected.category}</span>
                <span>{selected.difficulty}</span>
                <span>{selected.points} points</span>
              </div>

              <h3>Description</h3>
              <p>{selected.description}</p>

              {selected.connection && (
                <>
                  <h3>Connection Information</h3>
                  <code className="connection-command">
                    {selected.connection}
                  </code>
                </>
              )}

              <h3>Submit Flag</h3>

              <form onSubmit={submitFlag}>
                <input
                  value={flag}
                  onChange={(e) => {
                    setFlag(e.target.value);
                    setMessage("");
                  }}
                  placeholder="SMP{...}"
                  required
                />

                <button type="submit">Submit</button>
              </form>

              {message && <p className="submit-message">{message}</p>}
            </div>
          </div>
        </div>
      )}
    </main>
  );
}
