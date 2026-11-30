import { NextResponse } from "next/server";

// The deploy that's live right now. Open apps compare it with the one they loaded.
export const dynamic = "force-dynamic";

export function GET() {
  return NextResponse.json({ build: process.env.VERCEL_GIT_COMMIT_SHA ?? "dev" }, { headers: { "Cache-Control": "no-store" } });
}
