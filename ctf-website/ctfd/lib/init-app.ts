import { initializeMinIO } from "./init-minio";
import { loadChallenges } from "./load-challenge";
import { uploadChallengeAttachments } from "./upload-challenges";
import { seedChallenges } from "./seed-challenges";

const state = globalThis as typeof globalThis & {
  operationMoleInitialization?: Promise<void>;
};

async function initialize(): Promise<void> {
  await initializeMinIO();

  const challenges = await loadChallenges();

  await uploadChallengeAttachments(challenges);

  await seedChallenges(challenges);
}

export function initializeApp(): Promise<void> {
  if (!state.operationMoleInitialization) {
    state.operationMoleInitialization = initialize().catch(
      (error) => {
        state.operationMoleInitialization = undefined;
        throw error;
      }
    );
  }

  return state.operationMoleInitialization;
}