#!/usr/bin/env python3
"""Tests of tag_release.py and watch_run.py: a throwaway repository, and no GitHub.

    python3 scripts/test_tag_release.py
"""

import contextlib
import io
import subprocess
import tempfile
import unittest
from pathlib import Path
from unittest import mock

import tag_release as tr
import watch_run as wr


def at(seconds):
    return f"2026-01-01T00:{seconds // 60:02d}:{seconds % 60:02d}Z"


def job(name, start, *steps, conclusion="success"):
    """[steps]: (name, seconds)."""
    made, t = [], start
    for title, seconds in steps:
        made.append({"name": title, "status": "completed", "conclusion": "success",
                     "startedAt": at(t), "completedAt": at(t + seconds)})
        t += seconds
    if made and conclusion != "success":
        made[-1]["conclusion"] = conclusion
    return {"name": name, "databaseId": 1, "status": "completed", "conclusion": conclusion,
            "startedAt": at(start), "completedAt": at(t), "steps": made}


def run_of(*jobs, conclusion="success"):
    return {"databaseId": 1, "status": "completed", "conclusion": conclusion, "jobs": list(jobs),
            "displayTitle": "Prepare", "headBranch": "v9.9.9-beta", "workflowName": "Release",
            "url": "https://example.invalid/run", "createdAt": at(0),
            "updatedAt": max(j["completedAt"] for j in jobs)}


RELEASE = run_of(
    job("linux", 0, ("Set up job", 2), ("Run flutter build linux", 98)),
    job("android", 0, ("Set up job", 2), ("Run flutter build apk --split-per-abi", 298)),
    job("flatpak", 100, ("Build and sign", 50)),
    job("server / deploy", 20, conclusion="skipped"),
    job("publish", 300, ("Run softprops/action-gh-release@x", 60)),
)
CI = run_of(job("App (analyze + test)", 0, ("Run flutter analyze", 60)))


class Estimates(unittest.TestCase):
    def view(self, t, run=RELEASE):
        now = wr.parse_time(at(t))
        return wr.RunView(tr.snapshot(run, now), wr.typical_times([RELEASE]),
                          wr.RELEASE_NEEDS), now

    def test_time_left_follows_what_waits_for_what(self):
        for t in (0, 50, 150, 299, 330):
            view, now = self.view(t)
            self.assertAlmostEqual(view.left(now), 360 - t, delta=5, msg=t)

    def test_a_long_step_moves_its_bar(self):
        view, now = self.view(150)
        self.assertAlmostEqual(view.job_share("android", now), 0.5, delta=0.02)
        self.assertIn("Building the Android app", "\n".join(view.lines(now)))

    def test_jobs_github_does_not_list_yet_are_waiting(self):
        view, now = self.view(10)
        self.assertNotIn("publish", view.jobs)
        self.assertIn("· Publish", "\n".join(view.lines(now)))

    def test_slower_than_usual_stays_below_100(self):
        slow = run_of(job("android", 0, ("Set up job", 2),
                          ("Run flutter build apk --split-per-abi", 900)))
        view, now = self.view(800, slow)
        self.assertLess(view.job_share("android", now), 1)
        self.assertGreater(view.left(now), 0)

    def test_unknown_history(self):
        view = wr.RunView(tr.snapshot(RELEASE, wr.parse_time(at(50))), {}, wr.RELEASE_NEEDS)
        self.assertTrue(view.lines(wr.parse_time(at(50))))
        self.assertGreater(view.left(wr.parse_time(at(50))), 0)


class Flow(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.origin, self.repo = Path(folder.name, "origin.git"), Path(folder.name, "repo")
        subprocess.run(["git", "init", "-q", "--bare", "-b", "main", self.origin], check=True)
        subprocess.run(["git", "init", "-q", "-b", "main", self.repo], check=True)
        for key, value in (("user.name", "Test"), ("user.email", "test@example.invalid"),
                           ("commit.gpgsign", "false"), ("tag.gpgsign", "false"),
                           ("core.hooksPath", "/dev/null")):
            self.git("config", key, value)
        self.git("remote", "add", "origin", str(self.origin))
        (self.repo / "app").mkdir()
        (self.repo / "app/pubspec.yaml").write_text("name: x\nversion: 9.9.9+99\n")
        (self.repo / "CHANGELOG.md").write_text("# Changelog\n\n## 9.9.9-beta — 2026-01-01\n")
        self.git("add", ".")
        self.git("commit", "-qm", "Prepare")
        self.git("push", "-q", "origin", "main")

        self.ci, self.release, self.problems = CI, RELEASE, []
        self.notes = []
        for target, name, value in (
            (tr, "ROOT", self.repo),
            (tr, "notify", lambda title, body, urgent=False: self.notes.append((title, urgent))),
            (tr, "published_problems", lambda *_: self.problems),
            (tr.time, "sleep", lambda _: None),
            (wr, "find_run", lambda workflow, *_, **__: workflow if self.ci else None),
            (wr, "fetch", lambda run: self.ci if run == "ci.yml" else self.release),
            (wr, "past_times", lambda *_, **__: wr.typical_times([RELEASE])),
            (wr, "failure_log", lambda view: ["the log"] if view.failed_jobs() else []),
        ):
            patch = mock.patch.object(target, name, value)
            patch.start()
            self.addCleanup(patch.stop)

    def git(self, *args):
        return subprocess.run(["git", *args], cwd=self.repo, check=True,
                              capture_output=True, text=True).stdout.strip()

    def go(self, mode="tag"):
        out = io.StringIO()
        with contextlib.redirect_stdout(out), contextlib.redirect_stderr(out):
            code = tr.Release("9.9.9-beta", mode).run()
        return code, out.getvalue()

    def pushed_tags(self):
        return self.git("ls-remote", "--tags", "origin")

    def refused(self, why, mode="tag"):
        code, out = self.go(mode)
        self.assertEqual(code, 1, out)
        self.assertIn(why, out)
        self.assertEqual(self.pushed_tags(), "")
        self.assertEqual(self.git("tag"), "")
        self.assertTrue(self.notes[-1][1])
        return out

    def test_a_release(self):
        code, out = self.go()
        self.assertEqual(code, 0, out)
        self.assertIn("refs/tags/v9.9.9-beta", self.pushed_tags())
        self.assertEqual(self.git("rev-parse", "v9.9.9-beta^{commit}"),
                         self.git("rev-parse", "HEAD"))
        self.assertEqual(self.git("for-each-ref", "--format=%(objecttype) %(contents:subject)",
                                  "refs/tags"), "tag LecCheck 9.9.9-beta")
        self.assertIn("100%", out)
        self.assertEqual(self.notes, [("LecCheck 9.9.9-beta: published", False)])

    def test_a_dry_run_tags_nothing(self):
        code, out = self.go("dry")
        self.assertEqual(code, 0, out)
        self.assertEqual((self.pushed_tags(), self.git("tag")), ("", ""))

    def test_no_tag_when_ci_failed(self):
        self.ci = run_of(job("App (analyze + test)", 0, ("Run flutter analyze", 60),
                             conclusion="failure"), conclusion="failure")
        self.assertIn("the log", self.refused("didn't pass"))

    def test_no_tag_when_ci_was_canceled_or_never_ran(self):
        self.ci = run_of(job("App (analyze + test)", 0, ("Run flutter analyze", 60),
                             conclusion="cancelled"), conclusion="cancelled")
        self.refused("didn't pass")
        self.ci = None
        self.refused("didn't run")

    def test_no_tag_when_this_computer_is_not_ready(self):
        (self.repo / "CHANGELOG.md").write_text("changed")
        self.refused("uncommitted changes")
        self.git("commit", "-qam", "Without a heading")
        self.refused("isn't the same as GitHub's")
        self.git("push", "-q", "origin", "main")
        self.refused("CHANGELOG.md has no")
        self.git("switch", "-qc", "other")
        self.refused("not on main")

    def test_no_tag_when_main_moved_during_ci(self):
        def moved(run):
            if run == "ci.yml":
                self.git("commit", "-q", "--allow-empty", "-m", "Another")
                self.git("push", "-q", "origin", "main")
            return self.ci
        with mock.patch.object(wr, "fetch", moved):
            self.refused("main changed")

    def test_a_refused_push_leaves_no_tag_here(self):
        hook = self.origin / "hooks/pre-receive"
        hook.parent.mkdir(exist_ok=True)
        hook.write_text("#!/bin/sh\nexit 1\n")
        hook.chmod(0o755)
        self.refused("git push")

    def test_an_existing_tag(self):
        self.go()
        code, out = self.go()
        self.assertEqual(code, 1)
        self.assertIn("exists already", out)

    def test_a_failed_build(self):
        self.release = run_of(
            job("linux", 0, ("Run flutter build linux", 100)),
            job("android", 0, ("Run flutter build apk --split-per-abi", 200),
                conclusion="failure"), conclusion="failure")
        code, out = self.go("watch")
        self.assertEqual(code, 1)
        self.assertIn("✗ Android", out)
        self.assertIn("the log", out)
        self.assertNotIn("100%  done", out)

    def test_an_old_release_shows_how_long_it_took(self):
        code, out = self.go("watch")
        self.assertEqual(code, 0, out)
        self.assertIn("100%  6:00  done", out)

    def test_wrong_published_files(self):
        self.problems = ["update.json has another size"]
        code, out = self.go()
        self.assertEqual(code, 1)
        self.assertIn("published, but: update.json has another size", out)


if __name__ == "__main__":
    unittest.main()
