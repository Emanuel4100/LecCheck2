# Server hardening

**Status:** researched 2026-12-12. **Research:** below, with sources. Ask the owner before
building.

## In simple words

Four things found while fixing `MIN_APP_BUILD` for Android (2026-12-12). Two are follow-ups
on a Cloudflare change, two are on the roadmap already, and one is waiting on Cloudflare's
test tools.

## Done on 2026-12-12 (for the record)

- `MIN_APP_BUILD` counts Android's per-ABI builds as their pubspec build (`appBuild`), and
  checks every `push`, not only `hello`.
- Usage events record refusals (`refused`, with the reason and how many changes were held
  back); `lcmon` shows them and warns when changes wait in an outbox.
- The deep health check says when `REPORTS_GITHUB_TOKEN` expires (GitHub's
  `github-authentication-token-expiration` header); `lcmon` warns 14 days ahead.

## The ideas

1. **Live sync stays connected through deploys** (next, with the owner). Since 2026-10-30
   Durable Objects defer code updates by default: an object keeps its old code for up to
   5 minutes, then hibernates, and "WebSocket connections that use the Hibernation API
   remain connected when an object adopts new code" (Cloudflare's changelog).
   - Check after the next deploy: if a device stays connected, `lcmon`'s "Online now"
     (which ignores connections from before the last deploy) undercounts, and its cutoff
     should go.
   - Rule for future server changes: a socket opened under the old code keeps its
     attachment (`SocketInfo`) and never says `hello` again, so new code must read old
     attachments and old clients' messages.
2. **Check values the apps send** (next, with the owner; the roadmap's "Data safety,
   part 3"). The server checks sizes and field names, never values, so a buggy app could
   send nonsense to every device of the account. First only count bad values per table and
   field in the usage events (`refused`-like, nothing refused), and look at real data for a
   few weeks. Then refuse them with a reason like `bad_value`, kept in the app's outbox
   like every refused change. Needs the owner to decide which fields matter, from
   `app/lib/core/db/tables.dart`.
3. **Rate limiting** (lower priority). The Workers Rate Limiting binding (GA 2025-09-19;
   weighted requests with `delta` since 2026-11-04) runs inside the Worker, so it works on
   workers.dev, with periods of 10 or 60 s, per Cloudflare location, approximate. A
   refused request has already used one of the free plan's 100,000 Worker requests, so it
   doesn't fix the roadmap's "Known limitations" entry (a custom domain with Cloudflare's
   rate limiting rules would). It could slow down using up the 50 bug reports a day, or
   the sign-in routes. Cloudflare's docs don't say whether the free plan has it: try it in
   a test Worker first, since a deploy with a binding the plan lacks would fail.
4. **The compatibility flag `durable_object_io_tasks_prevent_eviction`** (skipped
   2026-12-12, owner's choice). It is on by default from compatibility date 2026-10-01 (we
   are at 2026-08-20): pending `waitUntil()` promises keep the object in memory for up to
   15 minutes. It would protect `noteCaller`'s directory update, which today is only
   retried at the account's next sync. Skipped because `@cloudflare/vitest-pool-workers`
   (0.22.0, and 0.23.0, the newest) runs workerd 2026-08-15, which doesn't know the flag:
   add it once the test pool ships a workerd from 2026-10-01 or later
   (`grep -a -c durable_object_io_tasks_prevent_eviction
   node_modules/@cloudflare/workerd-linux-64/bin/workerd`). Note that wrangler.jsonc's
   date (2026-08-20) is already newer than that test workerd.

## Sources

- Durable Objects defer code updates (2026-10-30):
  https://developers.cloudflare.com/changelog/post/2026-10-30-durable-objects-deferred-code-updates/
- Pending I/O keeps Durable Objects alive (2026-10-01):
  https://developers.cloudflare.com/changelog/post/2026-10-01-pending-io-keep-alive/
- Compatibility flags: https://developers.cloudflare.com/workers/configuration/compatibility-flags/
- Rate Limiting binding: https://developers.cloudflare.com/workers/runtime-apis/bindings/rate-limit/,
  https://developers.cloudflare.com/changelog/post/2025-09-19-ratelimit-workers-ga/,
  https://developers.cloudflare.com/changelog/post/2026-11-04-rate-limit-weighted-requests/
- Durable Objects free plan limits: https://developers.cloudflare.com/durable-objects/platform/pricing/
- GitHub's token expiration header (2021):
  https://github.blog/changelog/2021-07-26-expiration-options-for-personal-access-tokens/
