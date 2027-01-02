import minioClient, { BUCKET_NAME } from "./minio";

export async function initializeMinIO() {
  try {
    const exists = await minioClient.bucketExists(BUCKET_NAME);

    if (!exists) {
      await minioClient.makeBucket(BUCKET_NAME, "us-east-1");
      
    } else {
      console.log(`Bucket '${BUCKET_NAME}' already exists.`);
    }
  } catch (error) {
    console.error("Initialization failed:", error);
    throw error;
  }
}