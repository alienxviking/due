import type { NextConfig } from "next";

const nextConfig: NextConfig = {
  // Lets an open app notice a newer deploy and reload itself (see components/register-sw.tsx).
  env: { NEXT_PUBLIC_BUILD: process.env.VERCEL_GIT_COMMIT_SHA ?? "dev" },
  experimental: {
    // Keep visited tabs in the client cache for 30s so switching back is instant.
    // Any post action revalidates, so this never shows stale data after your own changes.
    staleTimes: { dynamic: 30, static: 300 },
  },
};

export default nextConfig;
