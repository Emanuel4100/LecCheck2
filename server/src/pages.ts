import { Hono } from "hono";

// Public pages Google's OAuth consent screen links to (homepage + privacy policy).
// They live on the Worker so they share its domain with the OAuth redirect URI.

const REPO = "https://github.com/Emanuel4100/LecCheck2";
const CONTACT = "https://github.com/Emanuel4100/LecCheck2/issues";

function page(title: string, body: string): string {
  return `<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>${title}</title>
<style>
  :root { color-scheme: light dark; --accent: #4f62d9; }
  body { font: 16px/1.6 system-ui, sans-serif; max-width: 42rem; margin: 0 auto;
         padding: 2rem 1rem; background: Canvas; color: CanvasText; }
  h1 { font-size: 1.8rem; margin-bottom: .25rem; }
  h2 { font-size: 1.15rem; margin-top: 2rem; }
  a { color: var(--accent); }
  .muted { opacity: .7; }
  nav { margin-top: 2.5rem; display: flex; gap: 1rem; }
</style>
</head>
<body>
${body}
<nav><a href="/">Home</a><a href="/privacy">Privacy policy</a><a href="${REPO}">Source code</a></nav>
</body>
</html>`;
}

const home = page(
  "LecCheck",
  `<h1>LecCheck</h1>
<p class="muted">Lecture and class attendance tracker for students</p>
<p>LecCheck shows your weekly class schedule, lets you mark each lecture, practice or lab as
attended, missed, watched as a recording or caught up on by reading the summary, and
tracks attendance requirements per course.
It works fully offline; signing in with Google is optional and only used to sync your
schedule between your own devices.</p>
<p>This address hosts the LecCheck sync server. The apps for Android, iPhone and Linux are
available from the <a href="${REPO}/releases">releases page</a>.</p>`,
);

const privacy = page(
  "LecCheck privacy policy",
  `<h1>Privacy policy</h1>
<p class="muted">Last updated: December 23, 2026</p>

<h2>Summary</h2>
<p>LecCheck works without an account, and then everything stays on your device. If you sign
in with Google, your schedule is stored on our sync server so your devices can share it.
We don't sell your data, and there are no ads. During the closed beta of cloud sync we also
keep a list of accounts and basic usage counts; both end when the closed beta does.</p>

<h2>Data on your device</h2>
<p>Your semesters, courses, meeting times, attendance marks, notes and settings are stored in
a database on your device. Backups you export are files you control.</p>

<h2>Google sign-in</h2>
<p>When you sign in, Google tells us your Google account ID, name, email address and profile
picture (scopes <code>openid</code>, <code>email</code>, <code>profile</code>). We use the
account ID to keep your data separate from everyone else's. Your name, email and picture are
shown in the app's account settings. During the closed beta the server also stores your
account ID, name and email (see below); it never stores your picture.
We don't receive your Google password or access to any other Google data.</p>

<h2>Synced data</h2>
<p>While signed in, the same schedule and attendance data that is on your device is stored on
our server (Cloudflare Workers and Durable Objects), in storage reserved for your account.
It is used only to sync your devices. It is sent over encrypted connections (HTTPS).
To protect against mistakes, Cloudflare keeps point-in-time copies of your storage for
30 days.</p>

<h2>During the closed beta</h2>
<p>Cloud sync is in a closed beta. Until it ends, the developer also keeps:</p>
<ul>
<li><b>A list of accounts</b>: Google account ID, name, email, and when you first and last
signed in, to know who is in the beta. If you sign in without an invitation, your name,
email and the times you tried are kept so you can be invited.</li>
<li><b>Invitations</b>: the email addresses allowed to sign in.</li>
<li><b>Usage counts</b>: when a device connects or syncs, your account ID, the app version
and platform, how many devices are connected, how much data the account holds, and why a
sync was refused. Never what you wrote. Cloudflare deletes them after 3 months.</li>
<li><b>Server logs</b>: Cloudflare's technical logs of requests and errors, kept for a few
days, to find faults.</li>
</ul>
<p>Only the developer can see these. Before cloud sync opens to everyone or the first stable
version is released, whichever comes first, we will stop collecting them and delete the
lists.</p>

<h2>Deleting your data</h2>
<p>In the app, <b>Settings → Account → Delete cloud data</b> removes your data from sync
immediately and signs out your devices. In case it was a mistake, the deleted data can be
restored for 30 days; after that it is erased permanently. It doesn't take you off the closed
beta's lists above: ask us to. Signing out lets you also remove
the copy on the device.
Uninstalling the app removes local data.</p>

<h2>Panopto recordings (experimental)</h2>
<p>If you connect Panopto in <b>Settings → Panopto recordings</b>, the app signs in to your
university's Panopto with an API client you created there, and reads your courses' folders
and recordings to fill in recording links. It only reads; it never changes anything in
Panopto. When you're signed in to LecCheck, your Panopto Client ID, secret and sign-in
are encrypted on your device with a key that only your devices hold, and our server keeps
the encrypted copy so your other devices can use it. Our server can't read it. Another
device gets the key only when you allow it on a device that has it, after comparing a
6-digit code; the server only passes on public keys and encrypted data. Without a LecCheck
sign-in, they stay on the device, in its secure storage, and are never sent to our server.
The links it finds are saved like links you paste, and sync like the rest of your
schedule. Signing in passes your browser through a page on our server
(<code>/v1/panopto/done</code>) that only sends it back to the app: it sees a one-time code
that is useless without your secret, and stores nothing. <b>Disconnect</b> on all your
devices asks Panopto to revoke the sign-in and deletes the encrypted copy; "Delete cloud
data" deletes it too.</p>

<h2>Update checks</h2>
<p>On Android and Linux, the app checks for a new version at most once a day by downloading
a small file from GitHub (raw.githubusercontent.com). GitHub sees your IP address, as with
any download; nothing about you or your schedule is sent. Turn it off in
<b>Settings → About → Check for updates</b>.</p>

<h2>Bug reports</h2>
<p><b>Settings → About → Report a problem</b> sends what you write, and, if you leave it on,
diagnostics: app version, device model and system version, language, time zone, reminder
and sync state, and the app's recent log, which can include course names. You see all of
it before sending. Reports become issues in a private GitHub repository that only the
developer can read. Your email is sent only if you type it in. To limit abuse, the server
counts reports per sender using a one-way hash of the IP address, kept for a day.</p>

<h2>Third parties</h2>
<p>Google (sign-in), Cloudflare (hosting), GitHub (update checks and bug reports) and, if
you connect it, your university's Panopto process data as needed to provide those services,
under their own privacy policies. No other parties receive your data.</p>

<h2>Children</h2>
<p>LecCheck is meant for students and isn't directed at children under 13.</p>

<h2>Changes and contact</h2>
<p>Changes to this policy are published on this page. Questions or requests:
<a href="${CONTACT}">open an issue on GitHub</a>.</p>`,
);

export const pages = new Hono();

pages.get("/", (c) => c.html(home));
pages.get("/privacy", (c) => c.html(privacy));
