import type { Post } from "@/lib/types";

/** Posts this person should see: everyone's, plus their own group's. No group yet = everything. */
export function forGroup(posts: Post[], group: string | null): Post[] {
  return group ? posts.filter((p) => p.audience === "all" || p.audience === group) : posts;
}

/** "Group A", or null for posts meant for everyone. */
export function audienceLabel(audience: string | undefined): string | null {
  return audience && audience !== "all" ? `Group ${audience}` : null;
}
