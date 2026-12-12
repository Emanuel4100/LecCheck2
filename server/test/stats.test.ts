import { describe, expect, it } from "vitest";
import { record, refusalsOf } from "../src/stats";

/** A dataset that keeps what was written. */
function dataset() {
  const points: AnalyticsEngineDataPoint[] = [];
  return { points, binding: { writeDataPoint: (p?: AnalyticsEngineDataPoint) => points.push(p!) } };
}

describe("usage events", () => {
  it("keeps the columns queries read, with zeros for what an event doesn't have", () => {
    const d = dataset();
    record(d.binding, { sub: "g:1", event: "hello", platform: "android", build: 38, sockets: 2, rows: 10, bytes: 900, written: 3 });
    expect(d.points[0]).toEqual({
      indexes: ["g:1"],
      blobs: ["hello", "android", "38", ""],
      doubles: [2, 10, 900, 3, 0],
    });
  });

  it("says why something was refused and how many changes it held back", () => {
    const d = dataset();
    record(d.binding, { sub: "g:1", event: "refused", platform: "linux", build: 30, sockets: 1, reason: "upgrade_required", refused: 4 });
    expect(d.points[0]).toEqual({
      indexes: ["g:1"],
      blobs: ["refused", "linux", "30", "upgrade_required"],
      doubles: [1, 0, 0, 0, 4],
    });
  });

  it("writes nothing without an account, and never throws", () => {
    const d = dataset();
    record(d.binding, { sub: "", event: "connect", sockets: 1 });
    expect(d.points).toEqual([]);
    const broken = { writeDataPoint: () => { throw new Error("full"); } };
    expect(() => record(broken, { sub: "g:1", event: "connect", sockets: 1 })).not.toThrow();
    expect(() => record(undefined, { sub: "g:1", event: "connect", sockets: 1 })).not.toThrow();
  });

  it("groups refused changes by reason, in the order first seen", () => {
    expect(refusalsOf([])).toEqual([]);
    expect(
      refusalsOf([{ reason: "clock_skew" }, { reason: "account_full" }, { reason: "clock_skew" }]),
    ).toEqual([
      { reason: "clock_skew", refused: 2 },
      { reason: "account_full", refused: 1 },
    ]);
  });
});
