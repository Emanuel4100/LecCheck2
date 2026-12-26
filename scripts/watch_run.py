#!/usr/bin/env python3
"""Shows a GitHub Actions run with a bar for every job, redrawn until it finishes.

    python3 scripts/watch_run.py                     # the latest Release run
    python3 scripts/watch_run.py 123456789           # a run by id
    python3 scripts/watch_run.py --tag v2.2.1-beta   # the Release run of a tag just pushed
    python3 scripts/watch_run.py --once              # print once and leave

The bars and the time left are estimates: how long each step took in the last successful
runs of the same workflow. Exits 0 only if the run succeeded. scripts/tag_release.py uses
the parts of this file for a whole release.
"""

import argparse
import json
import re
import shutil
import statistics
import subprocess
import sys
import time
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime

POLL_SECONDS = 10
BAR_WIDTH = 20
UNKNOWN_JOB_SECONDS = 60
GOOD = ("success", "skipped", "neutral")

# In the order they are shown. A job that isn't here keeps its own name, at the end.
JOB_NAMES = {
    "android": "Android",
    "linux": "Linux",
    "flatpak": "Linux Flatpak",
    "windows": "Windows",
    "ios": "iPhone",
    "server / verify": "Server tests",
    "server / plan": "Server changes",
    "server / deploy": "Server deploy",
    "publish": "Publish",
    "App (analyze + test)": "App tests",
    "Linux build": "Linux",
    "Windows build (setup + smoke test)": "Windows",
    "Sync server (typecheck + test)": "Server tests",
    "Website (test + build)": "Website",
}
# What waits for what in release.yml ("needs:"), for the time left.
RELEASE_NEEDS = {
    "flatpak": ["linux"],
    "server / plan": ["server / verify"],
    "server / deploy": ["server / plan"],
    "publish": ["android", "linux", "flatpak", "windows", "ios",
                "server / verify", "server / plan", "server / deploy"],
}
# The first match wins.
STEP_NAMES = [
    (r"^Post |^Complete job|^Stop containers", "Cleaning up"),
    (r"--split-per-abi", "Building the Android app"),
    (r"flutter build apk", "Building the Android app for all phones"),
    (r"flutter build ios", "Building the iPhone app"),
    (r"flutter build linux", "Building the Linux app"),
    (r"^Build the setup", "Building the Windows setup"),
    (r"^Smoke test", "Trying the Windows setup"),
    (r"^Build and sign", "Building and signing the Flatpak"),
    (r"flutter analyze", "Checking the code"),
    (r"^Tests |npm test|node --test", "Running the tests"),
    (r"npm run typecheck", "Checking the code"),
    (r"^Compare with the live server", "Comparing with the live server"),
    (r"^Collect|^Package|upload-artifact|^The Flatpak files", "Packing the files"),
    (r"download-artifact", "Fetching the built files"),
    (r"release notes", "Writing the release notes"),
    (r"action-gh-release", "Creating the GitHub release"),
    (r"GitHub Pages", "Publishing the website and the Flatpak"),
    (r"update\.json", "Telling the apps about the update"),
    (r"^Set up job|^Initialize containers|checkout|setup-|flutter-action|apt-get|pub get"
     r"|npm ci|keystore|Signing key|mkdir|metainfo", "Getting ready"),
]


class GhError(Exception):
    pass


def gh(*args):
    try:
        return subprocess.run(["gh", *args], check=True, capture_output=True,
                              text=True, timeout=60).stdout
    except FileNotFoundError:
        sys.exit("!! gh (the GitHub CLI) isn't installed")
    except subprocess.TimeoutExpired as e:
        raise GhError("GitHub didn't answer") from e
    except subprocess.CalledProcessError as e:
        raise GhError(e.stderr.strip() or f"gh {args[0]} failed") from e


def gh_json(*args):
    return json.loads(gh(*args))


def find_run(workflow, *filters, wait_seconds=0):
    """The newest matching run's id, or None. A run shows up a few seconds after its push."""
    deadline = time.monotonic() + wait_seconds
    while True:
        try:
            runs = gh_json("run", "list", "--workflow", workflow, *filters,
                           "--limit", "1", "--json", "databaseId")
        except GhError:
            if time.monotonic() >= deadline:
                raise
            runs = []
        if runs:
            return str(runs[0]["databaseId"])
        if time.monotonic() >= deadline:
            return None
        time.sleep(5)


def fetch(run_id):
    return gh_json("run", "view", run_id, "--json",
                   "databaseId,status,conclusion,displayTitle,headBranch,workflowName,"
                   "createdAt,updatedAt,url,jobs")


def parse_time(text):
    """Seconds since 1970, or None (GitHub writes year 1 for "not yet")."""
    if not text or text.startswith("0001"):
        return None
    return datetime.fromisoformat(text.replace("Z", "+00:00")).timestamp()


def clock(seconds):
    seconds = max(0, int(seconds))
    return f"{seconds // 60}:{seconds % 60:02d}"


def time_left(seconds):
    if seconds < 45:
        return "less than a minute left"
    return f"about {round(seconds / 60) or 1} min left"


def bar(share, width=BAR_WIDTH):
    filled = int(share * width)
    return f"[{'█' * filled}{'░' * (width - filled)}] {int(share * 100):3d}%"


def step_name(name):
    for pattern, label in STEP_NAMES:
        if re.search(pattern, name):
            return label
    return name.removeprefix("Run ").splitlines()[0][:50]


def keyed_steps(job):
    """(key, step) pairs: a step's name isn't unique in its job, so count repeats."""
    seen = {}
    for step in job.get("steps") or []:
        n = seen[step["name"]] = seen.get(step["name"], 0) + 1
        yield (step["name"], n), step


def typical_times(runs):
    """{job: {step key: seconds}}, the median over [runs]; {} for a job usually skipped."""
    found, skipped = {}, {}
    for run in runs:
        for job in run["jobs"]:
            steps = found.setdefault(job["name"], {})
            if job["conclusion"] == "skipped":
                skipped[job["name"]] = skipped.get(job["name"], 0) + 1
                continue
            for key, step in keyed_steps(job):
                start, end = parse_time(step["startedAt"]), parse_time(step["completedAt"])
                if start and end:
                    steps.setdefault(key, []).append(max(0, end - start))
    return {
        name: {} if skipped.get(name, 0) * 2 > len(runs) else
        {key: statistics.median(times) for key, times in steps.items()}
        for name, steps in found.items()
    }


def past_times(workflow, count=3, exclude=None):
    """[typical_times] of the last successful runs; {} when GitHub doesn't answer."""
    try:
        runs = gh_json("run", "list", "--workflow", workflow, "--status", "success",
                       "--event", "push", "--limit", str(count + 1), "--json", "databaseId")
        ids = [str(r["databaseId"]) for r in runs if str(r["databaseId"]) != str(exclude)]
        with ThreadPoolExecutor(count) as pool:
            return typical_times(list(pool.map(fetch, ids[:count])))
    except GhError:
        return {}


class RunView:
    """One look at a run: how far each job is, and the time left."""

    def __init__(self, run, typical, needs=None):
        self.run = run or {"status": "queued", "conclusion": "", "jobs": []}
        self.typical = typical
        self.needs = needs or {}
        self.jobs = {j["name"]: j for j in self.run["jobs"]}
        names = list(JOB_NAMES)
        # GitHub lists a job only once what it needs is done: show it before that.
        known = set(self.jobs) | (set() if self.finished else set(typical))
        self.names = sorted(known, key=lambda n: (
            names.index(n) if n in names else len(names), n))

    @property
    def finished(self):
        return self.run["status"] == "completed"

    @property
    def succeeded(self):
        return self.finished and self.run["conclusion"] == "success"

    def failed_jobs(self):
        return [n for n in self.names
                if n in self.jobs and self.jobs[n]["status"] == "completed"
                and self.jobs[n]["conclusion"] not in GOOD]

    def _expected(self, name):
        if name not in self.typical:
            return UNKNOWN_JOB_SECONDS
        return sum(self.typical[name].values())

    def job_left(self, name, now):
        job = self.jobs.get(name)
        if self.finished or (job and job["status"] == "completed"):
            return 0
        if not job or job["status"] != "in_progress":
            return self._expected(name)
        left = dict(self.typical.get(name) or {})
        if not left:
            ran = now - (parse_time(job["startedAt"]) or now)
            return max(UNKNOWN_JOB_SECONDS - ran, 5)
        for key, step in keyed_steps(job):
            if step["status"] == "completed":
                left.pop(key, None)
            elif step["status"] == "in_progress" and key in left:
                ran = now - (parse_time(step["startedAt"]) or now)
                # Slower than usual: nearly done, but not done.
                left[key] = max(left[key] - ran, min(5, left[key]))
        return max(sum(left.values()), 1)

    def left(self, now, only=None):
        """Seconds until the last job ends, with jobs waiting for those they need."""
        ends = {}

        def end(name):
            if name not in ends:
                before = [end(n) for n in self.needs.get(name, []) if n in self.names]
                ends[name] = self.job_left(name, now) + max(before, default=0)
            return ends[name]

        return max((end(n) for n in (only or self.names)), default=0)

    def job_share(self, name, now):
        job = self.jobs.get(name)
        if job and job["status"] == "completed":
            return 1.0
        if not job or job["status"] != "in_progress":
            return 0.0
        ran = max(0, now - (parse_time(job["startedAt"]) or now))
        left = self.job_left(name, now)
        return min(ran / (ran + left), 0.99) if ran else 0.0

    def current_step(self, name):
        for step in self.jobs.get(name, {}).get("steps") or []:
            if step["status"] == "in_progress":
                return step_name(step["name"])
        return ""

    def job_line(self, name, now, width):
        label = JOB_NAMES.get(name, name).ljust(width)
        job = self.jobs.get(name)
        if not job or job["status"] not in ("completed", "in_progress"):
            return f"· {label}  waiting"
        start = parse_time(job["startedAt"]) or now
        if job["status"] == "in_progress":
            return (f"▶ {label}  {bar(self.job_share(name, now))}  "
                    f"{clock(now - start):>5}  {self.current_step(name)}").rstrip()
        if job["conclusion"] == "skipped":
            return f"- {label}  not needed"
        took = clock((parse_time(job["completedAt"]) or start) - start)
        if job["conclusion"] in GOOD:
            return f"✓ {label}  {bar(1)}  {took:>5}"
        failed = next((step_name(s["name"]) for s in job.get("steps") or []
                       if s["conclusion"] not in (*GOOD, "", None)), "")
        what = "canceled" if job["conclusion"] == "cancelled" else "FAILED"
        return f"✗ {label}  {what}  {took}  {failed}".rstrip()

    def lines(self, now, only=None):
        names = self.names if only is None else [n for n in self.names if n in only]
        width = max((len(JOB_NAMES.get(n, n)) for n in names), default=0)
        return [self.job_line(n, now, width) for n in names]


def failure_log(view, count=15):
    """The end of the first failed job's log, up to its last error."""
    failed = view.failed_jobs()
    if not failed:
        return []
    job = view.jobs[failed[0]]
    try:
        text = gh("run", "view", "--job", str(job["databaseId"]), "--log-failed")
    except GhError:
        return []
    # "job<TAB>step<TAB>2026-12-22T22:54:34.1Z text", with colors.
    lines = [re.sub(r"^\S+Z ?", "", line.split("\t")[-1]) for line in text.splitlines()]
    lines = [re.sub(r"\x1b\[[0-9;]*[A-Za-z]", "", line).rstrip() for line in lines]
    errors = [i for i, line in enumerate(lines) if line.startswith("##[error]")]
    end = errors[-1] + 1 if errors else len(lines)
    return [line for line in lines[:end] if line][-count:]


class Screen:
    """Redraws a block of lines in a terminal. Elsewhere, prints it when [key] changes."""

    def __init__(self, out=None):
        self.out = out or sys.stdout
        self.live = self.out.isatty()
        self.drawn = 0
        self.last = None

    def draw(self, lines, key):
        if not self.live:
            if key != self.last:
                self.last = key
                print("\n".join(lines), end="\n\n", file=self.out, flush=True)
            return
        size = shutil.get_terminal_size()
        # A wrapped line, or one above the window, can't be gone back over.
        lines = [line[:size.columns - 1] for line in lines]
        if len(lines) >= size.lines:
            lines = lines[:max(1, size.lines - 1)]
        text = f"\x1b[{self.drawn}A" if self.drawn else ""
        text += "".join(f"{line}\x1b[K\n" for line in lines) + "\x1b[J"
        print(text, end="", file=self.out, flush=True)
        self.drawn = len(lines)


class Poller:
    """The newest known state of a run. GitHub is asked every [POLL_SECONDS]; a dropped
    connection keeps the old state, as the run goes on without us."""

    def __init__(self, run_id):
        self.run_id = run_id
        self.run = None
        self.asked = None

    def get(self):
        if self.asked is None or time.monotonic() - self.asked >= POLL_SECONDS:
            try:
                self.run = fetch(self.run_id)
            except GhError:
                pass
            self.asked = time.monotonic()
        return self.run


def state_key(view):
    """Changes when something worth a new printout happened."""
    return tuple((n, view.jobs.get(n, {}).get("status"), view.jobs.get(n, {}).get("conclusion"),
                  view.current_step(n)) for n in view.names)


def main():
    parser = argparse.ArgumentParser(description="Progress bars for a GitHub Actions run")
    parser.add_argument("run_id", nargs="?", help="run id (default: the latest Release run)")
    parser.add_argument("--tag", help="the Release run of this tag, waiting for it to start")
    parser.add_argument("--once", action="store_true", help="print once and leave")
    args = parser.parse_args()

    if args.run_id and args.tag:
        parser.error("give a run id or --tag, not both")
    try:
        if args.tag:
            run_id = find_run("release.yml", "--branch", args.tag, wait_seconds=120)
        else:
            run_id = args.run_id or find_run("release.yml")
        if not run_id:
            sys.exit("No such Release run: is the tag pushed?")
        first = fetch(run_id)
    except GhError as e:
        sys.exit(f"!! {e}")
    workflow = first["workflowName"]
    typical = {} if first["status"] == "completed" else past_times(workflow, exclude=run_id)
    needs = RELEASE_NEEDS if workflow == "Release" else None
    screen, poller = Screen(), Poller(run_id)
    created = parse_time(first["createdAt"])
    while True:
        run = poller.get() or first
        view = RunView(run, typical, needs)
        now = parse_time(run["updatedAt"]) if view.finished else time.time()
        left = view.left(now)
        share = 1.0 if view.finished else min((now - created) / (now - created + left + 1), 0.99)
        state = run["conclusion"] if view.finished else time_left(left)
        screen.draw([f"{run['displayTitle']} on {run['headBranch']}",
                     f"{bar(share, 32)}  {clock(now - created)}  {state}",
                     *("  " + line for line in view.lines(now))], state_key(view))
        if args.once or view.finished:
            break
        time.sleep(1 if screen.live else POLL_SECONDS)
    for line in failure_log(view) if view.finished else []:
        print(f"  | {line}")
    print(run["url"])
    return 0 if args.once or view.succeeded else 1


if __name__ == "__main__":
    try:
        sys.exit(main())
    except KeyboardInterrupt:
        sys.exit("\nStopped watching; the run goes on on GitHub.")
