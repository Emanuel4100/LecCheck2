#!/usr/bin/env python3
"""The work of scripts/tag_release.sh, which says how to use it: one list of stages with a
bar for the whole release and for every job, and a desktop notification at the end."""

import argparse
import copy
import re
import shutil
import subprocess
import sys
import time
import urllib.request
from pathlib import Path

import watch_run as wr

ROOT = Path(__file__).resolve().parent.parent
REPLAY_SECONDS = 40
CHECK_SECONDS = 5  # what "Check the published files" usually takes


class Stop(Exception):
    """The release can't go on; the message says why."""

    def __init__(self, message, log=()):
        super().__init__(message)
        self.log = log


def git(*args, check=True):
    done = subprocess.run(["git", *args], cwd=ROOT, capture_output=True, text=True)
    if check and done.returncode:
        raise Stop(f"git {args[0]}: {done.stderr.strip()}")
    return done.stdout.strip() if check else done.returncode == 0


def notify(title, body, urgent=False):
    if not shutil.which("notify-send"):
        return
    try:
        subprocess.run(["notify-send", "--app-name=LecCheck release",
                        f"--urgency={'critical' if urgent else 'normal'}", title, body],
                       capture_output=True, timeout=5)
    except (OSError, subprocess.TimeoutExpired):
        pass


def local_checks(version, tag):
    """The commit to tag, once everything on this computer is right for it."""
    if git("branch", "--show-current") != "main":
        raise Stop("not on main")
    if not git("diff", "--quiet", "HEAD", "--", check=False):
        raise Stop("uncommitted changes")
    git("fetch", "-q", "origin", "main", "--tags")
    head = git("rev-parse", "HEAD")
    if head != git("rev-parse", "origin/main"):
        raise Stop("main isn't the same as GitHub's: push it (or pull) first")
    if git("rev-parse", "-q", "--verify", f"refs/tags/{tag}", check=False):
        raise Stop(f"{tag} exists already (to follow it: --watch)")
    number = version.split("-")[0]
    pubspec = re.search(r"^version: *(.*)$", (ROOT / "app/pubspec.yaml").read_text(), re.M)[1]
    if pubspec.split("+")[0] != number:
        raise Stop(f"app/pubspec.yaml says {pubspec}, not {number}+<build>")
    if f"\n## {version} — 2" not in (ROOT / "CHANGELOG.md").read_text():
        raise Stop(f'CHANGELOG.md has no "## {version} — <date>" heading')
    return head


def push_tag(version, tag, commit):
    git("tag", "-a", tag, "-m", f"LecCheck {version}", commit)
    try:
        git("push", "-q", "origin", f"refs/tags/{tag}")
    except Stop:
        # Not on GitHub, so a second try must not find it here.
        git("tag", "-d", tag)
        raise


def published_problems(version, tag):
    """What is wrong with the published release: its files, and what the apps read."""
    problems = []
    release = wr.gh_json("release", "view", tag, "--json", "assets,isDraft,isPrerelease")
    assets = {a["name"]: a for a in release["assets"]}
    if release["isDraft"]:
        problems.append("the GitHub release is a draft")
    if release["isPrerelease"] != ("-" in version):
        problems.append("the GitHub release's pre-release label is wrong")
    files = {
        "androidArm64": f"LecCheck-{version}-android-arm64.apk",
        "androidUniversal": f"LecCheck-{version}-android.apk",
        "windows": f"LecCheck-{version}-windows-setup.exe",
        "ios": f"LecCheck-{version}-ios.ipa",
    }
    problems += [f"{name} is missing from the release" for name in files.values()
                 if name not in assets]

    def published(path):
        # Not raw.githubusercontent.com, which is up to 5 minutes behind.
        return wr.gh_json("api", "-H", "Accept: application/vnd.github.raw+json",
                          f"repos/{{owner}}/{{repo}}/contents/{path}?ref=altstore")

    pubspec = git("show", f"{tag}:app/pubspec.yaml")
    build = re.search(r"^version: .*\+(\d+)$", pubspec, re.M)[1]
    update = published("update.json")["beta" if "-" in version else "stable"]
    if (update["version"], str(update["build"])) != (version, build):
        problems.append(f"the apps are told about {update['version']} (build "
                        f"{update['build']}), not {version} (build {build})")
    else:
        for key, name in files.items():
            asset = assets.get(name)
            if key == "ios" or not asset:
                continue
            if update["size"].get(key) != asset["size"]:
                problems.append(f"update.json has another size for {name}")
            digest = asset.get("digest")
            if digest and digest != f"sha256:{update['sha256'].get(key)}":
                problems.append(f"update.json has another SHA-256 for {name}")
    newest = published("altstore-source.json")["apps"][0]["versions"][0]
    if str(newest["buildVersion"]) != build:
        problems.append(f"the iPhone source has build {newest['buildVersion']}, not {build}")
    try:
        with urllib.request.urlopen(update["flatpakref"], timeout=15) as answer:
            if b"[Flatpak Ref]" not in answer.read(4096):
                problems.append("the website's leccheck.flatpakref isn't a Flatpak file")
    except (OSError, KeyError) as e:
        problems.append(f"the website's leccheck.flatpakref doesn't open ({e})")
    return problems


def snapshot(run, now):
    """A finished run as GitHub showed it at [now]."""
    run = copy.deepcopy(run)
    if now >= wr.parse_time(run["updatedAt"]):
        return run
    run["status"], run["conclusion"] = "in_progress", ""
    run["jobs"] = [j for j in run["jobs"] if (wr.parse_time(j["startedAt"]) or 0) <= now]
    for item in (x for j in run["jobs"] for x in (j, *(j.get("steps") or []))):
        start, end = wr.parse_time(item["startedAt"]), wr.parse_time(item["completedAt"])
        if end is None or end > now:
            started = start is not None and start <= now
            item["status"] = "in_progress" if started else "queued"
            item["conclusion"], item["completedAt"] = "", None
    return run


class Stage:
    def __init__(self, title, expected=0):
        self.title, self.expected = title, expected
        self.state, self.note = "waiting", ""
        self.started = self.ended = None


class Release:
    def __init__(self, version, mode, screen=None):
        self.version, self.tag, self.mode = version, f"v{version}", mode
        self.screen = screen or wr.Screen()
        self.local = Stage("Checks before tagging", 3)
        self.ci = Stage("GitHub's checks on main")
        self.push = Stage("Tag pushed" if mode != "dry" else "Tag", 3)
        self.builds = Stage("Builds")
        self.publish = Stage("Publish to GitHub and the website")
        self.verify = Stage("Check the published files", CHECK_SECONDS)
        before = [self.local, self.ci]
        after = [self.builds, self.publish, self.verify]
        self.stages = {"tag": [*before, self.push, *after], "dry": before}.get(mode, after)
        self.ci_view = wr.RunView(None, {})
        self.run_view = wr.RunView(None, {}, wr.RELEASE_NEEDS)
        self.start = time.time()
        self.speed, self.offset = 1, 0
        self.share = 0.0
        self.warned = False

    def now(self):
        return self.start + self.offset + (time.time() - self.start) * self.speed

    # Drawing.

    def left(self, now):
        total = sum(s.expected for s in (self.local, self.push, self.verify)
                    if s in self.stages and s.state == "waiting")
        if self.ci in self.stages and self.ci.state in ("waiting", "running"):
            total += self.ci_view.left(now)
        if self.publish in self.stages and self.publish.state in ("waiting", "running"):
            total += self.run_view.left(now)
        return total

    def known(self):
        """Whether the running stage's jobs are known yet, for the time left."""
        view = self.ci_view if self.ci.state == "running" else self.run_view
        return bool(view.names) or not any(
            s.state == "running" for s in (self.ci, self.builds))

    def job_lines(self, stage, now):
        if stage is self.ci and stage.state in ("running", "failed"):
            return self.ci_view.lines(now)
        if stage is self.builds and stage.state != "waiting":
            return self.run_view.lines(now, [n for n in self.run_view.names if n != "publish"])
        return []

    def stage_line(self, stage, now):
        title = stage.title.ljust(max(len(s.title) for s in self.stages))
        if stage.state == "waiting":
            return f"· {title}  waiting"
        took = wr.clock((stage.ended or now) - (stage.started or now))
        if stage.state == "running":
            extra = took
            if stage is self.publish:
                extra = (f"{wr.bar(self.run_view.job_share('publish', now))}  {took:>5}  "
                         f"{self.run_view.current_step('publish')}").rstrip()
            return f"▶ {title}  {extra}"
        icon = {"done": "✓", "failed": "✗"}[stage.state]
        return f"{icon} {title}  {stage.note or took}"

    def draw(self):
        now = self.now()
        begun = now - self.start - (self.offset if self.speed != 1 else 0)
        if self.stages[0] is self.builds and self.builds.started:
            begun = now - self.builds.started
            if self.publish.ended:  # Perhaps days ago, with --watch.
                begun = self.publish.ended - self.builds.started
        left = self.left(now)
        ended = all(s.state == "done" for s in self.stages)
        failed = any(s.state == "failed" for s in self.stages)
        # The estimate can grow; a bar that goes back looks broken.
        self.share = 1.0 if ended else max(self.share, min(begun / (begun + left + 1), 0.99))
        state = ("done" if ended else "failed" if failed else
                 "a build failed; the others go on" if self.warned else
                 "starting" if not self.known() else wr.time_left(left))
        name = {"replay": " (replay)", "dry": " (dry run)"}.get(self.mode, "")
        lines = [f"LecCheck {self.version}{name}",
                 f"{wr.bar(self.share, 32)}  {wr.clock(begun)}  {state}", ""]
        for stage in self.stages:
            lines.append(self.stage_line(stage, now))
            lines += ["    " + line for line in self.job_lines(stage, now)]
        key = ([(s.state, s.note) for s in self.stages],
               wr.state_key(self.ci_view), wr.state_key(self.run_view))
        self.screen.draw(lines, key)

    def begin(self, stage, at=None):
        stage.state, stage.started = "running", at or self.now()
        self.draw()

    def end(self, stage, note="", at=None):
        stage.state, stage.note, stage.ended = "done", note, at or self.now()
        self.draw()

    # The stages.

    def go(self):
        if self.ci in self.stages:
            self.begin(self.local)
            commit = local_checks(self.version, self.tag)
            self.end(self.local)
            self.wait_for_ci(commit)
        if self.push in self.stages:
            # The wait can be long: still the same commit, and still no such tag?
            if local_checks(self.version, self.tag) != commit:
                raise Stop("main changed during the checks: start again")
            self.begin(self.push)
            push_tag(self.version, self.tag, commit)
            self.end(self.push)
        if self.mode != "dry":
            self.follow_release()
            self.check_published()

    def wait_for_ci(self, commit):
        self.begin(self.ci)
        run_id = wr.find_run("ci.yml", "--branch", "main", "--commit", commit, wait_seconds=60)
        if not run_id:
            raise Stop("GitHub's checks (CI) didn't run on this commit, so it isn't tagged")
        poller, typical = wr.Poller(run_id), None
        while True:
            run = poller.get()
            if run and typical is None:
                done = run["status"] == "completed"
                typical = {} if done else wr.past_times("ci.yml", exclude=run_id)
            self.ci_view = wr.RunView(run, typical or {})
            if self.ci_view.finished:
                break
            self.draw()
            time.sleep(1)
        if not self.ci_view.succeeded:
            raise Stop(f"GitHub's checks didn't pass, so nothing is tagged: {run['url']}",
                       wr.failure_log(self.ci_view))
        self.end(self.ci, "passed")

    def follow_release(self):
        self.begin(self.builds)
        wait = 0 if self.mode in ("watch", "replay") else 120
        run_id = wr.find_run("release.yml", "--branch", self.tag, wait_seconds=wait)
        if not run_id:
            raise Stop(f"no Release run for {self.tag} on GitHub")
        typical = wr.past_times("release.yml", exclude=run_id)
        poller = wr.Poller(run_id)
        if self.mode == "replay":
            whole = wr.fetch(run_id)
            if whole["status"] != "completed":
                raise Stop(f"{self.tag} is still running: use --watch")
            first, last = (wr.parse_time(whole[k]) for k in ("createdAt", "updatedAt"))
            self.start = time.time()
            self.offset = first - self.start
            self.speed = (last - first) / REPLAY_SECONDS
            self.builds.started = first
        while True:
            run = snapshot(whole, self.now()) if self.mode == "replay" else poller.get()
            view = self.run_view = wr.RunView(run, typical, wr.RELEASE_NEEDS)
            if run:
                self.update_stages(view, wr.parse_time(run["createdAt"]))
            if view.finished:
                break
            if view.failed_jobs() and not self.warned:
                self.warned = True
                self.notify("failed", f"{self.job_name(view.failed_jobs()[0])} failed; "
                            "the other builds go on.", urgent=True)
            self.draw()
            time.sleep(0.25 if self.mode == "replay" else 1)
        if not view.succeeded:
            raise Stop(f"the Release run ended as {run['conclusion']}: {run['url']}",
                       wr.failure_log(view))
        self.draw()

    def update_stages(self, view, created):
        if self.mode != "tag":
            self.builds.started = created
        ends = [wr.parse_time(j["completedAt"]) for n, j in view.jobs.items() if n != "publish"]
        publish = view.jobs.get("publish")
        if publish and publish["status"] in ("in_progress", "completed") \
                and publish["conclusion"] != "skipped":
            self.builds.state, self.builds.ended = "done", max((e for e in ends if e), default=None)
            self.publish.state = "running"
            self.publish.started = wr.parse_time(publish["startedAt"])
            if publish["conclusion"] == "success":
                self.publish.state = "done"
                self.publish.ended = wr.parse_time(publish["completedAt"])

    def check_published(self):
        if self.mode == "replay":  # Back to real time, going on from the replay's end.
            self.offset, self.speed, self.start = self.now() - time.time(), 1, time.time()
        self.begin(self.verify)
        for attempt in range(4):
            if attempt:
                time.sleep(10)  # Something just published can take a moment to show.
            try:
                problems = published_problems(self.version, self.tag)
            except (wr.GhError, KeyError, IndexError, TypeError) as e:
                problems = [f"couldn't read what was published ({e!r})"]
            if not problems:
                self.end(self.verify)
                return
        raise Stop("published, but: " + "; ".join(problems))

    # The end.

    @staticmethod
    def job_name(name):
        return wr.JOB_NAMES.get(name, name)

    def notify(self, what, body, urgent=False):
        name = " (replay)" if self.mode == "replay" else ""
        notify(f"LecCheck {self.version}{name}: {what}", body, urgent)

    def run(self):
        try:
            self.go()
        except (Stop, wr.GhError) as e:
            for stage in self.stages:
                if stage.state == "running":
                    stage.state, stage.note, stage.ended = "failed", "FAILED", self.now()
            self.draw()
            for line in getattr(e, "log", ()):
                print(f"  | {line}")
            print(f"!! {e}", file=sys.stderr)
            self.notify("stopped", str(e), urgent=True)
            return 1
        except KeyboardInterrupt:
            pushed = self.push not in self.stages or self.push.state == "done"
            if self.mode in ("tag", "watch") and pushed:
                print(f"\nStopped watching. The release goes on on GitHub; to follow it again:"
                      f"\n  scripts/tag_release.sh {self.version} --watch")
            elif self.mode == "tag":
                print("\nStopped. Check with \"git ls-remote --tags origin\" if the tag was "
                      "being pushed." if self.push.state == "running"
                      else "\nStopped; nothing was tagged.")
            return 130
        if self.mode == "dry":
            print(f"{self.tag} can be tagged; nothing was tagged (dry run).")
            self.notify("ready to tag", "All the checks passed.")
        else:
            print(f"LecCheck {self.version} is published, and its files are right.")
            self.notify("published", "The builds, the website and the update files are up.")
        return 0


def main():
    parser = argparse.ArgumentParser(prog="scripts/tag_release.sh")
    parser.add_argument("version", help="X.Y.Z-beta")
    modes = parser.add_mutually_exclusive_group()
    modes.add_argument("--dry-run", dest="mode", action="store_const", const="dry",
                       help="everything up to the tag, without it")
    modes.add_argument("--watch", dest="mode", action="store_const", const="watch",
                       help="follow a tag that is already pushed")
    modes.add_argument("--replay", dest="mode", action="store_const", const="replay",
                       help="play a past release again, quickly")
    args = parser.parse_args()
    version = args.version.removeprefix("v")
    if not re.fullmatch(r"\d+\.\d+\.\d+(-[0-9A-Za-z.]+)?", version):
        parser.error(f"{args.version} isn't a version like 2.5.0-beta")
    return Release(version, args.mode or "tag").run()


if __name__ == "__main__":
    sys.exit(main())
