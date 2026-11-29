import type { Post } from "@/lib/types";

/** Audiences everyone in the batch gets: plain posts and BITS assignments. */
export const WHOLE_BATCH = ["all", "bits"];

/** Posts this person should see: the whole batch's, plus their own group's. No group yet = everything. */
export function forGroup(posts: Post[], group: string | null): Post[] {
  return group ? posts.filter((p) => WHOLE_BATCH.includes(p.audience) || p.audience === group) : posts;
}

/** Badge text: "Group A", "BITS", or null for posts meant for everyone. */
export function audienceLabel(audience: string | undefined): string | null {
  if (!audience || audience === "all") return null;
  return audience === "bits" ? "BITS" : `Group ${audience}`;
}
