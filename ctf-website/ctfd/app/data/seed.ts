
import type { Challenge } from "@/app/types/challenge";

export const challenges: Challenge[] = [
  {
    id: "challenge_01",
    title: "Legacy Maintenance",
    category: "Reverse Engineering",
    description:
      "test",
    difficulty: "Medium",
    points: 100,
    solved: false,
  },
  {
    id: "challenge_01",
    title: "Legacy Maintenance",
    category: "Cryptography",
    description:
      "test",
    difficulty: "Medium",
    points: 100,
    solved: false,
  },
  {
    id: "challenge_01",
    title: "Legacy Maintenance",
    category: "Forensics",
    description:
      "test",
    difficulty: "Medium",
    points: 100,
    solved: false,
  },
  {
    id: "challenge_01",
    title: "Legacy Maintenance",
    category: "Web Exploitation",
    description:
      "test",
    difficulty: "Medium",
    points: 100,
    solved: false,
  },
  {
    id: "chall02",
    title: "Leaked Memo",
    category: "Binary Exploitation",
    description:
      "test",
    difficulty: "Medium",
    points: 100,
    solved: false,
    connection: "nc <IP> 1338",
  },
];
