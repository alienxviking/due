/** True if an error means this tab is running code from an older deploy. */
export function isStale(e: unknown): boolean {
  const msg = String((e as Error)?.message ?? e);
  return /Failed to find Server Action|ChunkLoadError|Loading chunk [\w-]+ failed|Failed to fetch dynamically imported module/i.test(msg);
}

/** Reloads onto the new version if `e` is a stale-deploy error. Returns true if it did. */
export function reloadIfStale(e: unknown): boolean {
  if (!isStale(e)) return false;
  window.location.reload();
  return true;
}
