/**
 * Usage events for the owner, in Workers Analytics Engine:
 * free (100,000 points a day on the Workers Free plan), kept 3 months, and
 * read with the SQL API, so they cost no Durable Object storage or rows.
 *
 * One point when a device connects or disconnects live sync, says hello, or
 * syncs over HTTP, and one when the server refuses something (an app too old
 * for `MIN_APP_BUILD`, a daily limit, refused changes). Nothing a user wrote
 * is in it: only the account id, the app build and platform, how many
 * devices are connected, the account's size (rows, bytes) and rows written
 * today, and why something was refused.
 *
 * The dataset's columns (queries that read it depend on them):
 *   index1   account id (`g:<google id>`)
 *   blob1    event: connect | close | hello | sync | refused
 *   blob2    platform (android, ios, linux, …; "" if the app didn't say)
 *   blob3    app build ("" if unknown; Android's per-ABI offset removed)
 *   blob4    why (refused only): upgrade_required, quota, user_quota,
 *            unavailable, or a refused change's reason (clock_skew,
 *            account_full, …)
 *   double1  devices connected after the event (0 on refusals the Worker
 *            answers itself, which can't count them: read it from the
 *            other events)
 *   double2  rows stored      (hello and sync only, else 0)
 *   double3  bytes stored     (hello and sync only, else 0)
 *   double4  rows written today (UTC, hello and sync only, else 0)
 *   double5  pushed changes held back (refused only; they stay in the app's
 *            outbox)
 */

export type StatsEvent = "connect" | "close" | "hello" | "sync" | "refused";

export interface StatsPoint {
  sub: string;
  event: StatsEvent;
  platform?: string;
  build?: number | null;
  sockets: number;
  rows?: number;
  bytes?: number;
  written?: number;
  /** `refused` only: why. */
  reason?: string;
  /** `refused` only: how many pushed changes it held back. */
  refused?: number;
}

/** What the app says it runs on, if it looks like a platform name. */
export function platformOf(value: unknown): string {
  return typeof value === "string" && /^[a-z]{1,20}$/.test(value) ? value : "";
}

/** Writes [point] if the dataset is bound. Never throws: stats must not
 * break sync. */
export function record(dataset: AnalyticsEngineDataset | undefined, point: StatsPoint): void {
  if (!dataset || !point.sub) return;
  try {
    dataset.writeDataPoint({
      indexes: [point.sub.slice(0, 96)],
      blobs: [
        point.event,
        point.platform ?? "",
        typeof point.build === "number" ? String(point.build) : "",
        (point.reason ?? "").slice(0, 64),
      ],
      doubles: [point.sockets, point.rows ?? 0, point.bytes ?? 0, point.written ?? 0, point.refused ?? 0],
    });
  } catch (error) {
    console.error("stats write failed", error);
  }
}

/** Refused changes grouped by reason, in the order first seen: one
 * `refused` point each. */
export function refusalsOf(rejected: readonly { reason: string }[]): { reason: string; refused: number }[] {
  const counts = new Map<string, number>();
  for (const r of rejected) counts.set(r.reason, (counts.get(r.reason) ?? 0) + 1);
  return [...counts].map(([reason, refused]) => ({ reason, refused }));
}
