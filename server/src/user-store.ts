import { DurableObject } from "cloudflare:workers";
import { applyPatch, type RowState } from "./merge";
import {
  DIRECTORY,
  DIRECTORY_SCHEMA,
  directoryOp,
  type DirectoryOp,
  type DirectoryReply,
  type Who,
} from "./directory";
import { panoptoOp, VAULT_SCHEMA, type PanoptoOp, type PanoptoReply } from "./panopto-vault";
import { platformOf, record, refusalsOf, type StatsEvent } from "./stats";
import {
  appBuild,
  appTooOld,
  MAX_ACCOUNT_BYTES,
  MAX_ACCOUNT_ROWS,
  MAX_CHANGES_PER_PUSH,
  MAX_MESSAGE_BYTES,
  MAX_ROW_BYTES,
  PAGE_SIZE,
  unavailable,
  USER_ROWS_WRITTEN_PER_DAY,
  UserQuotaExceeded,
  validateChange,
  type AccountSummary,
  type Change,
  type Rejected,
  type ServerMessage,
  type Unavailable,
  type WireRow,
  unavailableResponse,
  UPGRADE_REQUIRED,
} from "./protocol";

export interface Env {
  USER_STORE: DurableObjectNamespace<UserStore>;
  JWT_SECRET: string;
  GOOGLE_CLIENT_ID?: string;
  GOOGLE_CLIENT_SECRET?: string;
  DEV_AUTH?: string;
  /** The deployed commit (set by the deploy workflow). */
  SERVER_REV?: string;
  /** Lets deploy and uptime checks call `/v1/health/deep`. */
  HEALTH_TOKEN?: string;
  /** Apps older than this build get `upgrade_required` instead of syncing. */
  MIN_APP_BUILD?: string;
  /** Files bug reports as issues (a fine-grained token: Issues, read and
   * write, on the reports repository only). Reports are off without it. */
  REPORTS_GITHUB_TOKEN?: string;
  /** Where reports go (default: Emanuel4100/LecCheck-reports). */
  REPORTS_REPO?: string;
  /** Lets the owner list users and edit the beta whitelist through
   * `/v1/admin`. The admin routes are off without it. */
  ADMIN_TOKEN?: string;
  /** Usage events (see stats.ts). Optional: off in tests. */
  STATS?: AnalyticsEngineDataset;
}

/** Who a sync request is from, and what the app runs (for stats). */
export interface Caller extends Who {
  platform?: string;
  build?: number | null;
}

/** Saved on each live-sync socket, so its events can be counted later. */
interface SocketInfo {
  sub: string;
  platform: string;
  build: number | null;
}

export interface SyncResult {
  rows: WireRow[];
  upto: number;
  more: boolean;
  rejected: Rejected[];
  /** Current state of rows where some pushed field didn't win. */
  corrections: WireRow[];
  clock: string | null;
  dataset: string;
  now: number;
}

const DAY_MS = 24 * 60 * 60 * 1000;
/** Deleted cloud data can be restored for this long. */
export const TRASH_DAYS = 30;

/** A row touched by a pushed batch, merged in memory before it's written. */
interface TouchedRow {
  tbl: string;
  id: string;
  state: RowState | null;
  version: number;
  dataChanged: boolean;
  clockChanged: boolean;
  lost: boolean;
  /** Not stored yet. */
  isNew: boolean;
  /** Size of the stored `data`, before this batch. */
  bytes: number;
  /** Positions of this row's changes in the batch. */
  changes: number[];
}

/** What this account stores, and how many rows it wrote today (UTC day). */
interface Usage {
  day: number;
  written: number;
  rows: number;
  bytes: number;
}

/** [Usage] is kept in memory and saved only every this many written rows (or
 * when the day changes), so tracking it adds almost no writes. A restart can
 * forget up to this many; the counts are recomputed every day anyway. */
const USAGE_SAVE_EVERY = 200;

/** A message from a device (validated field by field where it's used). */
interface Incoming {
  t?: string;
  since?: unknown;
  dataset?: unknown;
  app?: unknown;
  platform?: unknown;
  batchId?: unknown;
  changes?: unknown;
}

/**
 * One instance per user (named by user id). Holds the user's rows in its own
 * SQLite database and fans changes out to the user's connected devices.
 * Uses the WebSocket Hibernation API: idle connections cost nothing, and
 * pings are answered without waking the object.
 */
export class UserStore extends DurableObject<Env> {
  private readonly sql: SqlStorage;
  private usage: Usage | null = null;
  /** `usage.written` when it was last saved. */
  private savedWritten = 0;

  constructor(ctx: DurableObjectState, env: Env) {
    super(ctx, env);
    this.sql = ctx.storage.sql;
    this.sql.exec(`
      CREATE TABLE IF NOT EXISTS rows (
        tbl TEXT NOT NULL,
        id TEXT NOT NULL,
        data TEXT NOT NULL,
        clocks TEXT NOT NULL,
        version INTEGER NOT NULL,
        PRIMARY KEY (tbl, id)
      );
      CREATE INDEX IF NOT EXISTS rows_version ON rows(version);
      CREATE TABLE IF NOT EXISTS meta (k TEXT PRIMARY KEY, v TEXT NOT NULL);
      CREATE TABLE IF NOT EXISTS used_codes (jti TEXT PRIMARY KEY, exp INTEGER NOT NULL);
      CREATE TABLE IF NOT EXISTS trash (
        tbl TEXT NOT NULL,
        id TEXT NOT NULL,
        data TEXT NOT NULL,
        clocks TEXT NOT NULL,
        deleted_at INTEGER NOT NULL,
        PRIMARY KEY (tbl, id)
      );
    `);
    this.sql.exec(VAULT_SCHEMA);
    ctx.setWebSocketAutoResponse(
      new WebSocketRequestResponsePair('{"t":"ping"}', '{"t":"pong"}'),
    );
  }

  // ------------------------------------------------------------- meta --

  private meta(key: string): string | null {
    const row = this.sql
      .exec<{ v: string }>("SELECT v FROM meta WHERE k = ?", key)
      .toArray()[0];
    return row?.v ?? null;
  }

  /** Deep health check (only the reserved `__health__` instance): one write
   * and one read of this object's storage. Returns the time it wrote. */
  async probe(): Promise<number> {
    this.setMeta("probe", String(Date.now()));
    return Number(this.meta("probe"));
  }

  /** Bug reports (only the reserved `__reports__` instance): whether one
   * more is allowed today, from this [sender] and in all. Counts it if so. */
  async takeReportQuota(sender: string, perSender: number, perDay: number): Promise<boolean> {
    const day = Math.floor(Date.now() / DAY_MS);
    const total = Number(this.meta(`reports:${day}`) ?? 0);
    const mine = Number(this.meta(`reports:${day}:${sender}`) ?? 0);
    if (total >= perDay || mine >= perSender) return false;
    // Earlier days' counts aren't needed any more.
    this.sql.exec(
      "DELETE FROM meta WHERE k LIKE 'reports:%' AND k NOT LIKE ?",
      `reports:${day}%`,
    );
    this.setMeta(`reports:${day}`, String(total + 1));
    this.setMeta(`reports:${day}:${sender}`, String(mine + 1));
    return true;
  }

  /** Gives back what [takeReportQuota] counted today for a report that
   * didn't become an issue (GitHub failed), so it doesn't use up the
   * sender's limit when the app sends it again. */
  async refundReportQuota(sender: string): Promise<void> {
    const day = Math.floor(Date.now() / DAY_MS);
    for (const key of [`reports:${day}`, `reports:${day}:${sender}`]) {
      const count = Number(this.meta(key) ?? 0);
      if (count > 0) this.setMeta(key, String(count - 1));
    }
  }

  // -------------------------------------------------------- directory --

  /** The user directory and beta whitelist (only the reserved
   * `__directory__` instance; see directory.ts). */
  async directory(op: DirectoryOp): Promise<DirectoryReply> {
    this.sql.exec(DIRECTORY_SCHEMA);
    return this.ctx.storage.transactionSync(() => directoryOp(this.sql, op, Date.now()));
  }

  /** Once per account: makes sure the directory lists it, for accounts that
   * signed in before it existed. Call only for a valid, unrevoked session. */
  private noteCaller(who: Who): void {
    if (!who.sub || this.meta("dir_seen") !== null) return;
    const directory = this.env.USER_STORE.get(this.env.USER_STORE.idFromName(DIRECTORY));
    this.ctx.waitUntil(
      directory
        .directory({ op: "seen", who: { sub: who.sub, email: who.email, name: who.name } })
        .then(() => this.setMeta("dir_seen", "1"))
        .catch((error) => console.error("directory update failed", error)),
    );
  }

  // ------------------------------------------------------------ stats --

  /** Devices connected live, except [leaving]. */
  private openSockets(leaving?: WebSocket): number {
    return this.ctx
      .getWebSockets()
      .filter((ws) => ws !== leaving && ws.readyState === WebSocket.OPEN).length;
  }

  /** A usage event (see stats.ts). [withSize] adds the account's
   * size from what's already in memory or saved (never counts rows). */
  private stat(event: StatsEvent, info: SocketInfo, sockets: number, withSize = false): void {
    let size: { rows: number; bytes: number; written: number } | undefined;
    if (withSize) {
      let usage = this.usage;
      if (!usage) {
        try {
          usage = JSON.parse(this.meta("usage") ?? "null") as Usage | null;
        } catch {
          usage = null;
        }
      }
      const today = Math.floor(Date.now() / DAY_MS);
      if (usage) {
        size = { rows: usage.rows, bytes: usage.bytes, written: usage.day === today ? usage.written : 0 };
      }
    }
    record(this.env.STATS, { ...info, event, sockets, ...size });
  }

  /** `refused` points (see stats.ts), one per reason. */
  private refusedStat(info: SocketInfo, refusals: { reason: string; refused: number }[]): void {
    if (!refusals.length) return;
    const sockets = this.openSockets();
    for (const r of refusals) record(this.env.STATS, { ...info, event: "refused", sockets, ...r });
  }

  private setMeta(key: string, value: string): void {
    this.sql.exec(
      "INSERT INTO meta (k, v) VALUES (?, ?) ON CONFLICT(k) DO UPDATE SET v = excluded.v",
      key,
      value,
    );
  }

  private version(): number {
    return Number(this.meta("version") ?? 0);
  }

  private clock(): string | null {
    return this.meta("clock");
  }

  /** Id of this copy of the data; changes when it's reset or restored. */
  private dataset(): string {
    let id = this.meta("dataset");
    if (id === null) {
      id = crypto.randomUUID();
      this.setMeta("dataset", id);
    }
    return id;
  }

  // ------------------------------------------------------- auth (RPC) --

  async epoch(): Promise<number> {
    return Number(this.meta("epoch") ?? 0);
  }

  /** "Sign out everywhere": invalidates every session token issued so far. */
  async bumpEpoch(): Promise<number> {
    const next = (await this.epoch()) + 1;
    this.setMeta("epoch", String(next));
    for (const ws of this.ctx.getWebSockets()) ws.close(4001, "revoked");
    return next;
  }

  /** One-time sign-in codes can be exchanged only once. */
  async consumeCode(jti: string, exp: number): Promise<boolean> {
    const now = Math.floor(Date.now() / 1000);
    this.sql.exec("DELETE FROM used_codes WHERE exp < ?", now);
    const seen = this.sql
      .exec("SELECT 1 FROM used_codes WHERE jti = ?", jti)
      .toArray().length;
    if (seen) return false;
    this.sql.exec("INSERT INTO used_codes (jti, exp) VALUES (?, ?)", jti, exp);
    return true;
  }

  /**
   * "Delete cloud data": signs out every device and moves the rows to a trash
   * that's purged after [TRASH_DAYS] days, so a mistake can still be undone.
   */
  async deleteAccount(): Promise<void> {
    const now = Date.now();
    this.ctx.storage.transactionSync(() => {
      this.sql.exec(
        `INSERT INTO trash (tbl, id, data, clocks, deleted_at)
         SELECT tbl, id, data, clocks, ? FROM rows WHERE true
         ON CONFLICT(tbl, id) DO UPDATE SET data = excluded.data,
           clocks = excluded.clocks, deleted_at = excluded.deleted_at`,
        now,
      );
      this.sql.exec("DELETE FROM rows");
      // The Panopto vault isn't restorable: set it up again.
      this.sql.exec("DELETE FROM panopto_vault");
      this.sql.exec("DELETE FROM panopto_pairs");
      this.setMeta("dataset", crypto.randomUUID());
      // Today's writes still count, so delete and push again can't skip the limit.
      this.saveUsage({ ...this.currentUsage(now), rows: 0, bytes: 0 });
    });
    await this.bumpEpoch();
    // An earlier delete's alarm comes first; [alarm] re-arms for the rest.
    if ((await this.ctx.storage.getAlarm()) === null) {
      await this.ctx.storage.setAlarm(now + TRASH_DAYS * DAY_MS);
    }
  }

  /** Brings back data removed by [deleteAccount] (rows not re-created since).
   * Returns how many rows came back. */
  async restoreDeleted(): Promise<number> {
    let restored: WireRow[] = [];
    this.ctx.storage.transactionSync(() => {
      let version = this.version();
      const rows = this.sql
        .exec<{ tbl: string; id: string; data: string; clocks: string }>(
          `SELECT tbl, id, data, clocks FROM trash t WHERE NOT EXISTS
             (SELECT 1 FROM rows r WHERE r.tbl = t.tbl AND r.id = t.id)`,
        )
        .toArray();
      for (const r of rows) {
        version += 1;
        this.sql.exec(
          "INSERT INTO rows (tbl, id, data, clocks, version) VALUES (?, ?, ?, ?, ?)",
          r.tbl,
          r.id,
          r.data,
          r.clocks,
          version,
        );
        restored.push({ tbl: r.tbl, id: r.id, data: JSON.parse(r.data), v: version });
      }
      this.sql.exec("DELETE FROM trash");
      this.setMeta("version", String(version));
      this.saveUsage(this.countUsage(Date.now(), this.currentUsage(Date.now()).written));
    });
    if (restored.length) this.broadcast(restored);
    return restored.length;
  }

  /** What the account holds, and what's in the trash: a device signing in
   * asks before mixing its own data in, and can offer to bring deleted data
   * back. Reads every row once, so the app asks only at sign-in and in
   * Settings → Account. */
  async summary(): Promise<AccountSummary> {
    const counts = new Map<string, number>();
    const live = this.sql.exec<{ tbl: string; n: number }>(
      `SELECT tbl, COUNT(*) AS n FROM rows
       WHERE COALESCE(json_extract(data, '$.deleted'), 0) = 0 GROUP BY tbl`,
    );
    for (const r of live) counts.set(r.tbl, r.n);
    const trash = this.sql
      .exec<{ n: number; at: number | null }>("SELECT COUNT(*) AS n, MIN(deleted_at) AS at FROM trash")
      .one();
    return {
      semesters: counts.get("semesters") ?? 0,
      courses: counts.get("courses") ?? 0,
      rows: [...counts.values()].reduce((a, b) => a + b, 0),
      trash: trash.n > 0 ? { rows: trash.n, deletedAt: trash.at ?? 0 } : null,
    };
  }

  async alarm(): Promise<void> {
    const now = Date.now();
    this.sql.exec("DELETE FROM trash WHERE deleted_at < ?", now - TRASH_DAYS * DAY_MS + 60_000);
    const next = this.sql
      .exec<{ at: number | null }>("SELECT MIN(deleted_at) AS at FROM trash")
      .toArray()[0]?.at;
    if (next != null) await this.ctx.storage.setAlarm(next + TRASH_DAYS * DAY_MS);
  }

  // ---------------------------------------------------------- panopto --

  /** One vault or pairing operation (see panopto-vault.ts), for a session
   * of [epoch]. Null when the session was revoked. Tells connected devices
   * to read again when something changed. */
  async panopto(epoch: number, op: PanoptoOp): Promise<PanoptoReply | null> {
    if (epoch !== (await this.epoch())) return null;
    const reply = this.ctx.storage.transactionSync(() => panoptoOp(this.sql, op, Date.now()));
    if (reply.changed) {
      const json = JSON.stringify({ t: "panopto" } satisfies ServerMessage);
      for (const ws of this.ctx.getWebSockets()) {
        try {
          ws.send(json);
        } catch {
          // Closed sockets are cleaned up by the runtime.
        }
      }
    }
    return reply;
  }

  // --------------------------------------------------------- recovery --

  /** Point-in-time recovery bookmark for [at] (up to 30 days back). */
  async bookmarkFor(at: number): Promise<string> {
    return this.ctx.storage.getBookmarkForTime(at);
  }

  /** Rolls the whole store back to [bookmark] at the next restart, which
   * [abortForRestore] causes. Fails if the bookmark can't be used. */
  async setRestoreBookmark(bookmark: string): Promise<void> {
    await this.ctx.storage.onNextSessionRestoreBookmark(bookmark);
  }

  /** Restarts the object to load the restored state (so this call fails by
   * design); the caller must then call [afterRestore]. */
  async abortForRestore(): Promise<void> {
    this.ctx.abort("restoring");
  }

  /** After a point-in-time restore: keeps sessions revoked since then
   * revoked, and gives the data a new dataset id so devices re-offer edits
   * made after [at] instead of trusting cursors from the future. */
  async afterRestore(minEpoch: number): Promise<void> {
    if ((await this.epoch()) < minEpoch) this.setMeta("epoch", String(minEpoch));
    this.setMeta("dataset", crypto.randomUUID());
    for (const ws of this.ctx.getWebSockets()) ws.close(1012, "restored");
  }

  // ------------------------------------------------------------ usage --

  /** Counts what's stored now (one read per row: done once a day at most). */
  private countUsage(now: number, written: number): Usage {
    const r = this.sql
      .exec<{ n: number; b: number | null }>("SELECT COUNT(*) AS n, SUM(length(data)) AS b FROM rows")
      .one();
    return { day: Math.floor(now / DAY_MS), written, rows: r.n, bytes: r.b ?? 0 };
  }

  /** This account's usage for today: from memory, else the saved copy, else
   * counted. A new day starts the write count over and recounts storage. */
  private currentUsage(now: number): Usage {
    const day = Math.floor(now / DAY_MS);
    if (!this.usage) {
      try {
        const saved = JSON.parse(this.meta("usage") ?? "null") as Usage | null;
        if (saved && typeof saved.day === "number") {
          this.usage = saved;
          this.savedWritten = saved.written;
        }
      } catch {
        // Counted below.
      }
    }
    if (this.usage?.day === day) return this.usage;
    this.savedWritten = -USAGE_SAVE_EVERY; // Not saved for today yet.
    return (this.usage = this.countUsage(now, 0));
  }

  /** Keeps [usage] in memory, and saves it if it moved enough (one write).
   * Returns how many rows that wrote. Call last inside the transaction. */
  private saveUsage(usage: Usage, force = true): number {
    const save = force || usage.written - this.savedWritten >= USAGE_SAVE_EVERY;
    if (save) this.setMeta("usage", JSON.stringify(usage));
    this.usage = usage;
    if (save) this.savedWritten = usage.written;
    return save ? 1 : 0;
  }

  /** For monitoring and tests. */
  async usageNow(): Promise<Usage> {
    return { ...this.currentUsage(Date.now()) };
  }

  // ------------------------------------------------------------- sync --

  /** HTTP fallback: push changes and pull everything after [since]. */
  async sync(
    epoch: number,
    since: number,
    changes: unknown[],
    knownDataset: string | null = null,
    caller?: Caller,
  ): Promise<SyncResult | Unavailable | null> {
    const info: SocketInfo | null = caller
      ? { sub: caller.sub, platform: platformOf(caller.platform), build: appBuild(caller.build) }
      : null;
    try {
      if (epoch !== (await this.epoch())) return null;
      if (caller) this.noteCaller(caller);
      if (knownDataset !== null && knownDataset !== this.dataset()) since = 0;
      const { changedRows, rejected, corrections } = this.applyChanges(changes);
      if (changedRows.length) this.broadcast(changedRows);
      const page = this.changesSince(since);
      if (info) {
        this.stat("sync", info, this.openSockets(), true);
        this.refusedStat(info, refusalsOf(rejected));
      }
      return {
        ...page,
        rejected,
        corrections,
        clock: this.clock(),
        dataset: this.dataset(),
        now: Date.now(),
      };
    } catch (error) {
      console.error("sync failed", error);
      const failure = unavailable(error, Date.now());
      if (info) this.refusedStat(info, [{ reason: failure.code, refused: changes.length }]);
      return failure;
    }
  }

  /**
   * Applies a pushed batch in one transaction (all or nothing). Every row the
   * batch touches is read once, merged in memory and written once, so several
   * queued edits to the same item cost one write: the free plan allows
   * 100,000 rows written a day, shared by all users.
   *
   * Throws [UserQuotaExceeded] (nothing saved) when the batch would go over
   * this account's daily write budget. Rows that would go over the account's
   * storage limits, or grow too large, are refused (`account_full`,
   * `row_too_large`); the app keeps those changes.
   */
  private applyChanges(changes: unknown[]): {
    changedRows: WireRow[];
    rejected: Rejected[];
    corrections: WireRow[];
  } {
    if (changes.length > MAX_CHANGES_PER_PUSH) {
      return {
        changedRows: [],
        rejected: changes.map((_, i) => ({ i, tbl: "", id: "", reason: "too_many_changes" })),
        corrections: [],
      };
    }
    const now = Date.now();
    const rejected: Rejected[] = [];
    const changedRows: WireRow[] = [];
    const corrections: WireRow[] = [];
    this.ctx.storage.transactionSync(() => {
      const usage = this.currentUsage(now);
      const touched = new Map<string, TouchedRow>();
      const startVersion = this.version();
      const startClock = this.clock();
      let version = startVersion;
      let clock = startClock;
      for (const [i, raw] of changes.entries()) {
        const result = validateChange(raw, now);
        if (!result.ok) {
          const r = raw as Partial<Change> | null;
          rejected.push({
            i,
            tbl: String(r?.tbl ?? ""),
            id: String(r?.id ?? ""),
            reason: result.reason,
          });
          continue;
        }
        const change = result.change;
        if (clock === null || change.hlc > clock) clock = change.hlc;

        const key = `${change.tbl}/${change.id}`;
        let row = touched.get(key);
        if (!row) {
          const existing = this.sql
            .exec<{ data: string; clocks: string; version: number }>(
              "SELECT data, clocks, version FROM rows WHERE tbl = ? AND id = ?",
              change.tbl,
              change.id,
            )
            .toArray()[0];
          row = {
            tbl: change.tbl,
            id: change.id,
            state: existing
              ? { data: JSON.parse(existing.data), clocks: JSON.parse(existing.clocks) }
              : null,
            version: existing?.version ?? 0,
            dataChanged: false,
            clockChanged: false,
            lost: false,
            isNew: !existing,
            bytes: existing?.data.length ?? 0,
            changes: [],
          };
          touched.set(key, row);
        }
        row.changes.push(i);
        const merged = applyPatch(row.state, change);
        if (merged.lost) row.lost = true;
        if (!merged.clockChanged) continue;
        row.state = merged.state;
        row.clockChanged = true;
        if (merged.dataChanged) row.dataChanged = true;
      }

      // Limits first, so a refused batch writes nothing.
      let rows = usage.rows;
      let bytes = usage.bytes;
      const writes: Array<{ row: TouchedRow; data: string }> = [];
      for (const row of touched.values()) {
        if (row.state === null || !row.clockChanged) {
          if (row.lost && row.state !== null) {
            corrections.push({ tbl: row.tbl, id: row.id, data: row.state.data, v: row.version });
          }
          continue;
        }
        const data = JSON.stringify(row.state.data);
        const grows = data.length - row.bytes;
        const reason =
          data.length > MAX_ROW_BYTES
            ? "row_too_large"
            : (row.isNew && rows + 1 > MAX_ACCOUNT_ROWS) || (grows > 0 && bytes + grows > MAX_ACCOUNT_BYTES)
              ? "account_full"
              : null;
        if (reason) {
          for (const i of row.changes) rejected.push({ i, tbl: row.tbl, id: row.id, reason });
          continue;
        }
        if (row.isNew) rows += 1;
        bytes += grows;
        writes.push({ row, data });
      }
      if (rejected.length) rejected.sort((a, b) => a.i - b.i);
      // Each row write, plus the version and clock it moves.
      const cost = writes.length + (writes.length ? 2 : 0);
      if (usage.written + cost > USER_ROWS_WRITTEN_PER_DAY) throw new UserQuotaExceeded();

      for (const { row, data } of writes) {
        const state = row.state!;
        const clocks = JSON.stringify(state.clocks);
        if (row.dataChanged) {
          version += 1;
          row.version = version;
          this.sql.exec(
            `INSERT INTO rows (tbl, id, data, clocks, version) VALUES (?, ?, ?, ?, ?)
             ON CONFLICT(tbl, id) DO UPDATE SET data = excluded.data,
               clocks = excluded.clocks, version = excluded.version`,
            row.tbl,
            row.id,
            data,
            clocks,
            version,
          );
          changedRows.push({ tbl: row.tbl, id: row.id, data: state.data, v: version });
        } else {
          this.sql.exec(
            "UPDATE rows SET clocks = ? WHERE tbl = ? AND id = ?",
            clocks,
            row.tbl,
            row.id,
          );
        }
        // Some pushed field lost to a newer write: send the sender the row
        // as it is now, so its copy doesn't keep the losing value.
        if (row.lost) {
          corrections.push({ tbl: row.tbl, id: row.id, data: state.data, v: row.version });
        }
      }
      if (version !== startVersion) this.setMeta("version", String(version));
      if (clock !== null && clock !== startClock) this.setMeta("clock", clock);
      if (writes.length) {
        this.saveUsage({ ...usage, written: usage.written + cost, rows, bytes }, false);
      }
    });
    return { changedRows, rejected, corrections };
  }

  private changesSince(since: number): { rows: WireRow[]; upto: number; more: boolean } {
    const rows = this.sql
      .exec<{ tbl: string; id: string; data: string; version: number }>(
        "SELECT tbl, id, data, version FROM rows WHERE version > ? ORDER BY version LIMIT ?",
        since,
        PAGE_SIZE + 1,
      )
      .toArray();
    const more = rows.length > PAGE_SIZE;
    const page = rows.slice(0, PAGE_SIZE).map((r) => ({
      tbl: r.tbl,
      id: r.id,
      data: JSON.parse(r.data) as Record<string, unknown>,
      v: r.version,
    }));
    const upto = more ? page[page.length - 1].v : Math.max(since, this.version());
    return { rows: page, upto, more };
  }

  /** Sends changed rows to every connected device (the sender included, so
   * every client sees every version in order). */
  private broadcast(rows: WireRow[]): void {
    const message: ServerMessage = {
      t: "changes",
      rows,
      upto: this.version(),
      more: false,
      clock: this.clock(),
    };
    const json = JSON.stringify(message);
    for (const ws of this.ctx.getWebSockets()) {
      try {
        ws.send(json);
      } catch {
        // Closed sockets are cleaned up by the runtime.
      }
    }
  }

  // -------------------------------------------------------- websocket --

  async fetch(request: Request): Promise<Response> {
    if (request.headers.get("Upgrade") !== "websocket") {
      return new Response("Expected a WebSocket", { status: 426 });
    }
    const epoch = Number(request.headers.get("X-Session-Epoch"));
    const who = callerFrom(request.headers);
    const info: SocketInfo = { sub: who?.sub ?? "", platform: "", build: null };
    try {
      if (epoch !== (await this.epoch())) {
        return new Response("Session revoked", { status: 401 });
      }
    } catch (error) {
      console.error("connect failed", error);
      const failure = unavailable(error, Date.now());
      this.refusedStat(info, [{ reason: failure.code, refused: 0 }]);
      return unavailableResponse(failure);
    }
    if (who) this.noteCaller(who);
    const pair = new WebSocketPair();
    this.ctx.acceptWebSocket(pair[1]);
    pair[1].serializeAttachment(info);
    this.stat("connect", info, this.openSockets() + 1);
    return new Response(null, { status: 101, webSocket: pair[0] });
  }

  async webSocketMessage(ws: WebSocket, message: string | ArrayBuffer): Promise<void> {
    if (typeof message !== "string" || message.length > MAX_MESSAGE_BYTES) {
      this.send(ws, { t: "error", code: "bad_message", message: "Expected JSON text" });
      return;
    }
    let msg: Incoming;
    try {
      msg = JSON.parse(message);
    } catch {
      this.send(ws, { t: "error", code: "bad_json", message: "Invalid JSON" });
      return;
    }
    try {
      this.handle(ws, msg);
    } catch (error) {
      // The app went away before hearing back (e.g. after its push was
      // saved): nothing was refused. It reconnects and offers again what it
      // didn't hear back about.
      if (error instanceof SocketClosed) return;
      // Nothing was saved (pushes are one transaction). The client keeps its
      // changes and reconnects at `retryAt`.
      console.error("sync failed", error);
      const failure = unavailable(error, Date.now());
      const info = socketInfo(ws);
      if (info) this.refusedStat(info, [{ reason: failure.code, refused: pushedCount(msg) }]);
      try {
        this.send(ws, { t: "error", message: "Storage unavailable", ...failure });
      } catch {
        // The socket closed; the client reconnects anyway.
      }
    }
  }

  private handle(ws: WebSocket, msg: Incoming): void {
    switch (msg.t) {
      case "hello": {
        const before = socketInfo(ws);
        const info: SocketInfo | null = before && {
          sub: before.sub,
          platform: platformOf(msg.platform),
          build: appBuild(msg.app),
        };
        // Kept even when refused: a later push on this socket is checked
        // against it, and its events say what the app runs.
        if (info) ws.serializeAttachment(info);
        if (appTooOld(this.env.MIN_APP_BUILD, msg.app)) {
          if (info) this.refusedStat(info, [{ reason: "upgrade_required", refused: 0 }]);
          this.send(ws, UPGRADE_REQUIRED);
          return;
        }
        if (info) this.stat("hello", info, this.openSockets(), true);
        const dataset = this.dataset();
        // A device that synced with another copy of the data (before a reset
        // or restore) starts over, so it can't skip versions.
        const known = typeof msg.dataset === "string" ? msg.dataset : null;
        let cursor = known !== null && known !== dataset ? 0 : Number(msg.since) || 0;
        let more = true;
        while (more) {
          const page = this.changesSince(cursor);
          this.send(ws, {
            t: "changes",
            ...page,
            clock: this.clock(),
            catchUp: true,
            dataset,
            now: Date.now(),
          });
          cursor = page.upto;
          more = page.more;
        }
        break;
      }
      case "push": {
        const changes = Array.isArray(msg.changes) ? msg.changes : [];
        const info = socketInfo(ws);
        // Sockets stay open through deploys, so an app that connected before
        // MIN_APP_BUILD was raised never says hello again: check every push.
        // Nothing is saved; the app keeps the changes in its outbox.
        if (appTooOld(this.env.MIN_APP_BUILD, info?.build)) {
          if (info) this.refusedStat(info, [{ reason: "upgrade_required", refused: changes.length }]);
          this.send(ws, UPGRADE_REQUIRED);
          return;
        }
        const { changedRows, rejected, corrections } = this.applyChanges(changes);
        if (changedRows.length) this.broadcast(changedRows);
        if (info) this.refusedStat(info, refusalsOf(rejected));
        this.send(ws, {
          t: "ack",
          batchId: String(msg.batchId ?? ""),
          rejected,
          rows: corrections,
          clock: this.clock(),
          now: Date.now(),
        });
        break;
      }
      default:
        this.send(ws, { t: "error", code: "unknown_type", message: String(msg.t) });
    }
  }

  async webSocketClose(ws: WebSocket, code: number, reason: string): Promise<void> {
    const info = socketInfo(ws);
    if (info) this.stat("close", info, this.openSockets(ws));
    try {
      ws.close(code, reason);
    } catch {
      // Already closed.
    }
  }

  /** Throws [SocketClosed] if the socket has closed. */
  private send(ws: WebSocket, message: ServerMessage): void {
    const json = JSON.stringify(message);
    try {
      ws.send(json);
    } catch (error) {
      throw new SocketClosed(error instanceof Error ? error.message : String(error));
    }
  }
}

/** [UserStore.send] to a socket that has closed: not a storage failure, so
 * not counted as a refusal. What was saved stays saved. */
class SocketClosed extends Error {}

/** The account behind a live-sync request (set by the Worker, see
 * [identityHeaders]). Null if it isn't there. */
function callerFrom(headers: Headers): Who | null {
  const sub = headers.get("X-Session-Sub");
  if (!sub) return null;
  const decode = (v: string | null) => {
    try {
      return v === null ? undefined : decodeURIComponent(v);
    } catch {
      return undefined;
    }
  };
  return { sub, email: decode(headers.get("X-Session-Email")), name: decode(headers.get("X-Session-Name")) };
}

/** Headers carrying [who] to the user's Durable Object (URI-encoded, since
 * header values can't hold every character a name can). */
export function identityHeaders(headers: Headers, who: Who): void {
  // Never what the client sent.
  for (const h of ["X-Session-Sub", "X-Session-Email", "X-Session-Name"]) headers.delete(h);
  headers.set("X-Session-Sub", who.sub);
  if (who.email) headers.set("X-Session-Email", encodeURIComponent(who.email));
  if (who.name) headers.set("X-Session-Name", encodeURIComponent(who.name));
}

/** How many changes a message pushed (0 if it isn't a push). */
function pushedCount(msg: Incoming): number {
  return msg.t === "push" && Array.isArray(msg.changes) ? msg.changes.length : 0;
}

function socketInfo(ws: WebSocket): SocketInfo | null {
  try {
    const info = ws.deserializeAttachment() as SocketInfo | null;
    return info && info.sub ? info : null;
  } catch {
    return null;
  }
}
