
export type ChallengeCategory = "Binary Exploitation" | "Reverse Engineering" | "Cryptography" | "Web Exploitation" | "Forensics" | "AI" | "Windows";

export type ChallengeDifficulty = "Easy" | "Medium" | "Hard";

export interface Challenge {
  id: string;
  title: string;
  category: ChallengeCategory;
  description: string;
  difficulty: ChallengeDifficulty;
  points: number;
  solved: boolean;
  connection?: string;
}
