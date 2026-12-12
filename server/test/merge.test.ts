import { describe, expect, it } from "vitest";
import { applyPatch } from "../src/merge";
import { appBuild, appTooOld, unavailable, validateChange } from "../src/protocol";

const clock = (ms: number, counter = 0, node = "node0001") =>
  `${String(ms).padStart(15, "0")}:${counter.toString(16).padStart(4, "0")}:${node}`;

describe("applyPatch (per-field last-writer-wins)", () => {
  const base = applyPatch(null, {
    tbl: "session_overrides",
    id: "m1_20261025",
    patch: { status: "attended", notes: "" },
    hlc: clock(1000),
  }).state;

  it("creates a row from its first patch", () => {
    expect(base.data).toEqual({ id: "m1_20261025", status: "attended", notes: "" });
  });

  it("takes newer fields and ignores older ones", () => {
    const newer = applyPatch(base, { tbl: "t", id: "m1_20261025", patch: { status: "missed" }, hlc: clock(2000) });
    expect(newer.state.data.status).toBe("missed");
    const older = applyPatch(newer.state, { tbl: "t", id: "m1_20261025", patch: { status: "watched" }, hlc: clock(1500) });
    expect(older.state.data.status).toBe("missed");
    expect(older.clockChanged).toBe(false);
  });

  it("merges concurrent edits of different fields", () => {
    const phone = applyPatch(base, { tbl: "t", id: "m1_20261025", patch: { status: "missed" }, hlc: clock(3000, 0, "phone001") });
    const laptop = applyPatch(phone.state, { tbl: "t", id: "m1_20261025", patch: { notes: "Ch. 4" }, hlc: clock(2500, 0, "laptop01") });
    expect(laptop.state.data).toMatchObject({ status: "missed", notes: "Ch. 4" });
  });

  it("a newer clock with the same value doesn't count as a data change", () => {
    const same = applyPatch(base, { tbl: "t", id: "m1_20261025", patch: { status: "attended" }, hlc: clock(4000) });
    expect(same.dataChanged).toBe(false);
    expect(same.clockChanged).toBe(true);
  });

  it("ifAbsent only fills fields the server has never seen", () => {
    const deleted = applyPatch(base, { tbl: "t", id: "m1_20261025", patch: { deleted: true }, hlc: clock(5000) }).state;
    const stale = applyPatch(deleted, {
      tbl: "t",
      id: "m1_20261025",
      patch: { status: "skipped", deleted: false, recordingUrl: "https://rec" },
      hlc: clock(9000),
      ifAbsent: true,
    });
    expect(stale.state.data).toMatchObject({ status: "attended", deleted: true, recordingUrl: "https://rec" });
    expect(stale.lost).toBe(true);
    const fresh = applyPatch(null, { tbl: "t", id: "new", patch: { name: "x" }, hlc: clock(1), ifAbsent: true });
    expect(fresh.state.data).toEqual({ id: "new", name: "x" });
    expect(fresh.lost).toBe(false);
  });

  it("reports when a pushed field loses", () => {
    const older = applyPatch(base, { tbl: "t", id: "m1_20261025", patch: { status: "missed" }, hlc: clock(500) });
    expect(older.lost).toBe(true);
    const same = applyPatch(base, { tbl: "t", id: "m1_20261025", patch: { status: "attended" }, hlc: clock(500) });
    expect(same.lost).toBe(false);
    const newer = applyPatch(base, { tbl: "t", id: "m1_20261025", patch: { status: "missed", notes: "" }, hlc: clock(2000) });
    expect(newer.lost).toBe(false);
  });

  it("tombstones are just a field", () => {
    const deleted = applyPatch(base, { tbl: "t", id: "m1_20261025", patch: { deleted: true }, hlc: clock(5000) });
    expect(deleted.state.data.deleted).toBe(true);
  });
});

describe("validateChange", () => {
  const now = 1_759_570_000_000;
  const ok = { tbl: "courses", id: "c1", patch: { name: "Calculus" }, hlc: clock(now) };

  it("accepts a well-formed change", () => {
    expect(validateChange(ok, now).ok).toBe(true);
  });

  it("takes the app's longest note (10,000 characters, even with escapes)", () => {
    const notes = '"\n'.repeat(5_000);
    expect(validateChange({ ...ok, patch: { notes } }, now).ok).toBe(true);
  });

  it.each([
    [{ ...ok, tbl: "users" }, "unknown_table"],
    [{ ...ok, id: "" }, "bad_id"],
    [{ ...ok, patch: [] }, "bad_patch"],
    [{ ...ok, hlc: "yesterday" }, "bad_clock"],
    [{ ...ok, hlc: clock(now + 10 * 60 * 1000) }, "clock_skew"],
    [{ ...ok, patch: { notes: "x".repeat(40_000) } }, "patch_too_large"],
    [{ ...ok, ifAbsent: "yes" }, "malformed"],
    [{ ...ok, patch: JSON.parse('{"__proto__": {"x": 1}}') }, "bad_field"],
    [{ ...ok, patch: { ["n".repeat(65)]: 1 } }, "bad_field"],
    [{ ...ok, patch: { "semester id": 1 } }, "bad_field"],
  ])("rejects %j", (change, reason) => {
    expect(validateChange(change, now)).toEqual({ ok: false, reason });
  });
});

describe("unavailable", () => {
  const now = Date.UTC(2026, 9, 7, 15, 30);

  it("waits for the 00:00 UTC reset when a free-plan limit is used up", () => {
    for (const message of [
      "Exceeded allowed rows written in Durable Objects free tier.",
      "Your account has exceeded its daily limit",
      "database or disk is full: SQLITE_FULL",
    ]) {
      expect(unavailable(new Error(message), now)).toEqual({ code: "quota", retryAt: Date.UTC(2026, 9, 8) });
    }
  });

  it("tries again after a minute for anything else", () => {
    for (const message of ["Network connection lost.", "Durable Object storage operation exceeded timeout"]) {
      expect(unavailable(new Error(message), now)).toEqual({ code: "unavailable", retryAt: now + 60_000 });
    }
  });
});

describe("appTooOld (MIN_APP_BUILD)", () => {
  it("lets every app sync while no minimum is set", () => {
    expect(appTooOld(undefined, undefined)).toBe(false);
    expect(appTooOld("", 1)).toBe(false);
    expect(appTooOld("0", 1)).toBe(false);
    expect(appTooOld("not a number", 1)).toBe(false);
  });

  it("stops older builds, and apps that don't send theirs", () => {
    expect(appTooOld("13", 12)).toBe(true);
    expect(appTooOld("13", undefined)).toBe(true);
    expect(appTooOld("13", "13")).toBe(true);
    expect(appTooOld("13", 13)).toBe(false);
    expect(appTooOld("13", 20)).toBe(false);
  });

  it("counts Android's per-ABI builds as their pubspec build", () => {
    // build 38 on arm64 reports 2038, and an old phone on build 30 2030.
    expect(appTooOld("39", 2038)).toBe(true);
    expect(appTooOld("38", 2038)).toBe(false);
    expect(appTooOld("35", 2030)).toBe(true);
    expect(appTooOld("35", 1036)).toBe(false);
  });
});

describe("appBuild", () => {
  it("removes Android's per-ABI offset", () => {
    expect(appBuild(2038)).toBe(38);
    expect(appBuild(1038)).toBe(38);
    expect(appBuild(4038)).toBe(38);
    expect(appBuild(38)).toBe(38);
    expect(appBuild(901)).toBe(901);
    expect(appBuild(0)).toBe(0);
  });

  it("is null for anything that isn't a build", () => {
    for (const value of [-1, 1.5, "38", undefined, null, Number.NaN]) expect(appBuild(value)).toBeNull();
  });
});
