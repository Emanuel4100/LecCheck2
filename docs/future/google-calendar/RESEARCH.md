# Google Calendar: research

Researched on 2026-12-11. The question was whether LecCheck can work with Google Calendar
without breaking the free Cloudflare plan, and what it would take. The options and what
each needs are in [PLAN.md](PLAN.md). Nothing is chosen yet.

## In simple words

- **Yes, and the free Cloudflare plan isn't the problem.** None of the good ways makes
  the server do real work. One costs it nothing, the others a few small requests per user
  per day.
- **Google's Calendar service is free too.**
- **The hard part is Google's review.** An app that writes to people's calendars has to
  be verified by Google. Until it is, people see a "Google hasn't verified this app"
  warning, and only 100 people can ever connect. The review is free, but it needs a
  website on a domain you own (about $10 a year).
- **Two ways skip the review:** a calendar link that Google Calendar subscribes to (it
  updates only a few times a day), or writing into the phone's own calendar (Android
  and iPhone only).

## The free limits that matter (checked 2026-12-11)

**Cloudflare Workers Free:**
- 100,000 requests a day; over that, Cloudflare answers with error 1027.
- 10 ms of CPU per request; time spent waiting on a fetch or storage doesn't count.
- 50 outgoing fetches per request.
- 5 cron triggers per account.

**Durable Objects Free:**
- 100,000 requests a day.
- 100,000 rows written a day, for the whole account. The server already caps each user at
  10,000 (`server/src/protocol.ts`).
- 5 million rows read a day.
- 5 GB stored.
- An alarm counts as a request, and each `setAlarm()` as a row written.

Over any free limit, calls of that kind fail until 00:00 UTC. The free plan never bills.

**Google Calendar API:**
- The Standard tier is on by default and "never produces charges on a Google Cloud bill".
- Limits: 10,000 requests a minute per project and 600 a minute per user, counted over a
  sliding minute. Over them, Google answers 403 or 429 (`usageLimits`).
- A paid Scaled tier (charges from 2027-04-01) is only for projects that enroll for
  higher limits. LecCheck wouldn't need it.

## Google's scopes and review

- **Scopes.** A scope is the permission the app asks for. The narrow ones that fit
  LecCheck:
  - `calendar.app.created`: "Make secondary Google calendars, and see, create, change,
    and delete events on them". LecCheck would see only the calendar it made itself,
    never the user's other events.
  - `calendar.events.owned`: events on every calendar the user owns. Wider than needed.
  - Reading the user's events (`calendar.events.readonly`, `calendar.readonly`) sees
    everything, and is only needed to bring events *from* Google into LecCheck.
- **Sensitive, not restricted.** Google calls reading calendar events an example of a
  sensitive scope. Restricted scopes (Gmail, all of Drive) need a yearly security
  assessment by a Google-approved assessor; Calendar ones don't.
- **No published tier for each scope.** Google's scope table has no "sensitive" column;
  the console's Data Access page marks each scope. One developer reports that switching
  from `calendar.events` to `calendar.app.created` made Google's "This app is blocked"
  screen go away. Look at Data Access before deciding.
- **Without the review:**
  - People who connect see "Google hasn't verified this app".
  - At most 100 users can ever grant the scope. The cap counts over the project's whole
    life and can't be reset.
  - In testing mode, the grant also expires after 7 days.
- **With the review:**
  1. **Brand check:** a home page and a privacy policy on a domain you own, verified in
     Google Search Console.
     - `leccheck.workers.dev` doesn't qualify. That's why the brand check was skipped at
       setup, and why the sign-in page shows "leccheck.workers.dev".
     - A `github.io` address most likely doesn't either, because Google checks the
       domain above it (`github.io` itself).
  2. **Scope check:** a written reason for the scope and a demo video on YouTube showing
     it in use. It takes about 3–5 working days and is repeated if the scopes change.
  - It costs nothing except the domain (about $10 a year).
- **Plain sign-in stays as it is.** The calendar scope would be asked for separately, only
  when someone connects their calendar, so sign-in keeps its basic scopes (`openid email
  profile`), which need no review.

## What LecCheck already has

- **Dated classes:** `OccurrenceEngine.expand` (`app/lib/domain/occurrence_engine.dart`)
  and `ScheduleRepository.loadWindow` (`app/lib/core/db/schedule_repository.dart`).
  Reminders and the Android widget already use them, and they handle every N weeks,
  no-class days and holidays, cancellations, and moved times and rooms.
- **A stable id for each class:** `sessionId(meetingId, originalDate)`
  (`app/lib/domain/schedule_types.dart`). It stays the same when a class moves, so it
  can name the matching calendar event: an ICS `UID`, or a Google event id.
  - Google lets an app choose event ids, using the letters `a`–`v` and digits (base32hex),
    5–1024 characters, unique per calendar.
  - With an id made from `sessionId`, two devices writing the same class update one
    event instead of making two.
- **The sign-in broker** (`server/src/auth.ts`):
  - The Worker holds Google's client secret and does the code exchange with PKCE.
  - The app opens it with `flutter_web_auth_2`, coming back through `leccheck://auth` on
    phones or `localhost:43823` on Linux and Windows.
  - Today it asks only for `openid email profile` and keeps no Google refresh token.
- **The Panopto vault rule** (`server/src/panopto-vault.ts`): the server never holds a
  usable third-party token; the devices keep them. A calendar connection should follow
  it.
- **Server limits** (`server/src/protocol.ts`): 10,000 rows written a day per user, 64 KB
  per row, 25 MB per account. There are no cron triggers; the only alarm purges deleted
  cloud data after 30 days.
- **Not there yet:** no ICS code, no share sheet, no Google client ids in the app.

## The three ways in detail

### 1. The app writes into Google Calendar through Google's API

- **How it works:**
  - **Connect Google Calendar** asks for `calendar.app.created`, then creates a
    "LecCheck" calendar in the user's Google account.
  - The device keeps that calendar up to date: new classes are added, moved ones moved,
    and canceled classes and holidays taken off.
- **Who talks to Google:** the device, directly.
  - The Worker only swaps the sign-in code for tokens and refreshes them (it holds the
    client secret). These are the same broker routes as `auth.ts`, with
    `access_type=offline`.
  - The refresh token goes back to the device and is kept in `flutter_secure_storage`.
- **Why not from the server:**
  - A Worker pushing to Google would run into 10 ms of CPU and 50 fetches per request.
    Google's batch request takes up to 50 calls in one fetch, but a whole semester still
    takes several rounds.
  - It would make many more Durable Object requests.
  - It would hold every user's Google token, against the Panopto vault rule.
- **Cost:**
  - Cloudflare: a few token refreshes per user per day (an access token lasts an hour).
  - Google: free, far below 600 requests a minute per user.
- **Result:** changes show in Google within seconds, on Android, iPhone, Linux and
  Windows.
- **Catch:** Google's review (above).

### 2. A calendar link (ICS subscription)

- **How it works:**
  - The app builds an `.ics` file of the classes and uploads it after changes (debounced,
    one stored row each time).
  - The Worker serves it at a secret link.
  - In Google Calendar: Other calendars → From URL. A one-tap link can open
    `https://calendar.google.com/calendar/render?cid=webcal://…`.
  - Apple Calendar, Outlook and Thunderbird can subscribe the same way.
- **Cost:**
  - Each time Google reads the link: 1 Worker request, 1 Durable Object request and 1
    row read, and almost no CPU (the server sends back stored text).
  - Google reads a subscribed calendar a few times a day, so 1,000 subscribers make a
    few thousand requests a day, a few percent of the free 100,000.
  - The uploads count against each user's own daily limit.
- **How often Google refreshes:** Google publishes no number. Reports range from about
  every 12 hours to "less than once a day", and it can't be forced. Google is said to
  ignore the feed's own `REFRESH-INTERVAL` hint.
- **Size:** a row is capped at 64 KB. One event per class for a semester (about 20
  meetings × 13 weeks × ~350 bytes) is near that cap. Recurring events (`RRULE` with
  `EXDATE`, and `RECURRENCE-ID` for moved classes) are far smaller; the file could also be
  stored gzipped.
- **Privacy:** anyone who has the link can see the schedule. The link needs a long
  random part, a **Reset link** button, and nothing in it that reveals the Google id.
- **Limits:**
  - Read-only in Google.
  - Only for signed-in users: a guest has no server account. A guest could get a one-time
    **Save .ics file** instead, which never updates.
- **Review:** none.

### 3. The phone's own calendar

- **How it works:** `device_calendar_plus` (the maintained successor of `device_calendar`)
  reads and writes the phone's calendars through the Android Calendar Provider and iOS
  EventKit.
  - On Android, events written to a calendar of the user's Google account reach Google
    Calendar through the phone's own sync, usually within minutes.
  - On iPhone, that works only if the Google account is added in Settings → Calendar.
- **Limits:**
  - Android and iPhone only, not Linux or Windows.
  - As far as the docs show, an app can make its own calendar only as a phone-only one
    (`ACCOUNT_TYPE_LOCAL`), which never reaches Google. So classes would go into a calendar
    the user picks, best one they made in Google Calendar first ("Lectures"). To confirm
    in a prototype.
  - It needs calendar permission. Android needs `WRITE_CALENDAR`; iOS 17 has a write-only
    level, but older iOS asks for full access.
  - Only one device should write, or two phones double every event. It needs a per-device
    switch and a local table linking each phone event to its class.
- **Cost:** no server and no review.

## Other directions

- **Bringing events from Google into LecCheck**, such as a timetable the university put
  in Google Calendar:
  - It needs a read scope that sees all of the user's events, so the review matters more.
  - Cheaper: import an `.ics` file the university gives, on the device, next to the
    timetable import (`app/lib/features/settings/timetable_import_page.dart`).
- **A panel inside Google Calendar** (a Workspace add-on, built on Apps Script) to mark
  attendance from an event:
  - It's free to run on Google's servers.
  - It needs a Marketplace listing, Google's review, and its own way to sign in to
    LecCheck's server.
  - It's the most work for the least reuse.

## Sources

- **Cloudflare:**
  - [Workers limits](https://developers.cloudflare.com/workers/platform/limits/)
  - [Durable Objects pricing](https://developers.cloudflare.com/durable-objects/platform/pricing/)
  - [Durable Objects limits](https://developers.cloudflare.com/durable-objects/platform/limits/)
- **Google:**
  - [Calendar API scopes](https://developers.google.com/workspace/calendar/api/auth)
  - [Calendar API quotas](https://developers.google.com/workspace/calendar/api/guides/quota)
  - [Events: insert](https://developers.google.com/workspace/calendar/api/v3/reference/events/insert)
    (choosing event ids)
  - [Sensitive scope verification](https://developers.google.com/identity/protocols/oauth2/production-readiness/sensitive-scope-verification)
  - [Manage app audience](https://support.google.com/cloud/answer/15549945?hl=en)
    (the 100-user cap and the 7-day expiry)
  - [Requesting minimum scopes](https://support.google.com/cloud/answer/13807380)
- **Reports from developers:**
  - [Switching to `calendar.app.created` ended the block](https://github.com/Ritesh381/Scaler-extension/pull/45)
  - [A github.io domain failing Google's check](https://discuss.google.dev/t/google-oauth-domain-not-found-for-verified-github-pages-domain/404025)
- **Calendar links:**
  - [How often Google refreshes subscribed calendars](https://usecarly.com/blog/google-calendar-ics-refresh-rate/)
  - [A "subscribe in Google Calendar" link](https://til.simonwillison.net/ics/google-calendar-ics-subscribe-link)
- **Phone calendar:**
  - [device_calendar_plus](https://pub.dev/packages/device_calendar_plus)
  - [Android Calendar Provider](https://developer.android.com/identity/providers/calendar-provider)
