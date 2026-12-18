"""Exercise the release gate against local Git fixtures; never contact the stores."""

import json
import os
import subprocess
import tempfile
import unittest
from pathlib import Path


ROOT = Path(__file__).resolve().parents[2]
GATE = ROOT / ".github/scripts/check_internal_release.sh"
ATTEMPT_REF = "refs/tags/internal-release-attempt"

# Stands in for `gh api`: logs each call and answers from JSON files the test wrote.
FAKE_GH = """#!/usr/bin/env python3
import os, re, sys
api = os.environ["FAKE_GH_DIR"]
endpoint = sys.argv[-1]
with open(os.path.join(api, "calls"), "a") as log:
    log.write(endpoint + "\\n")
jobs = re.search(r"/actions/runs/(\\d+)/jobs", endpoint)
name = f"jobs-{jobs.group(1)}.json" if jobs else "runs.json"
with open(os.path.join(api, name)) as file:
    sys.stdout.write(file.read())
"""

LOST_RUNNER = {"conclusion": "cancelled", "runner_name": None, "steps": []}
FAILED_STEP = {
    "conclusion": "failure",
    "runner_name": "GitHub Actions 1",
    "steps": [{"name": "Build", "conclusion": "failure", "started_at": "2026-12-18T15:46:00Z"}],
}
STARTED_THEN_CANCELLED = {
    "conclusion": "cancelled",
    "runner_name": "GitHub Actions 2",
    "steps": [
        {"name": "Checkout", "conclusion": "success", "started_at": "2026-12-18T15:46:00Z"},
        {"name": "Upload", "conclusion": "cancelled", "started_at": "2026-12-18T15:50:00Z"},
    ],
}
QUEUED_STEPS = {
    "conclusion": "cancelled",
    "runner_name": None,
    "steps": [{"name": "Set up job", "conclusion": None, "started_at": None}],
}


class InternalReleaseGateTest(unittest.TestCase):
    def setUp(self) -> None:
        # Keep all fixtures inside the caller's checkout, not another worktree.
        fixture = tempfile.TemporaryDirectory(prefix=".release-gate-test-", dir=ROOT)
        self.addCleanup(fixture.cleanup)
        self.fixture = Path(fixture.name)
        self.repo = self.fixture / "repo"
        self.origin = self.fixture / "origin.git"
        self.output = self.fixture / "output"
        self.summary = self.fixture / "summary"
        self.repo.mkdir()
        self.git(args=["init", "--bare", str(self.origin)])
        self.git(args=["init", "--initial-branch=main"])
        self.git(args=["config", "user.name", "Release Gate Test"])
        self.git(args=["config", "user.email", "release-gate@example.invalid"])
        self.git(args=["config", "commit.gpgsign", "false"])
        self.git(args=["config", "tag.gpgsign", "false"])
        self.git(args=["remote", "add", "origin", str(self.origin)])
        self.commit(path="client/app/lib/app.dart")
        self.api = self.fixture / "api"
        self.api.mkdir()
        bin_dir = self.fixture / "bin"
        bin_dir.mkdir()
        (bin_dir / "gh").write_text(FAKE_GH)
        (bin_dir / "gh").chmod(0o755)
        self.path = f"{bin_dir}{os.pathsep}{os.environ['PATH']}"
        self.prior_runs(jobs_per_run=[])

    def prior_runs(self, *, jobs_per_run: list[list[dict]]) -> None:
        """Earlier failed release runs for HEAD, each with its jobs; a skipped hourly run is noise."""
        runs = [{"id": 900, "conclusion": "success"}]
        for index, jobs in enumerate(jobs_per_run):
            run_id = 1000 + index
            runs.append({"id": run_id, "conclusion": "failure"})
            (self.api / f"jobs-{run_id}.json").write_text(json.dumps({"jobs": jobs}))
        (self.api / "runs.json").write_text(json.dumps({"workflow_runs": runs}))

    def gh_calls(self) -> list[str]:
        calls = self.api / "calls"
        return calls.read_text().splitlines() if calls.exists() else []

    def git(self, *, args: list[str]) -> str:
        return subprocess.run(
            ["git", *args], cwd=self.repo, check=True, text=True, capture_output=True
        ).stdout.strip()

    def commit(self, *, path: str) -> str:
        target = self.repo / path
        target.parent.mkdir(parents=True, exist_ok=True)
        with target.open("a") as file:
            file.write("change\n")
        self.git(args=["add", path])
        self.git(args=["commit", "-m", f"Change {path}"])
        return self.git(args=["rev-parse", "HEAD"])

    def tag(self, *, name: str, annotated: bool = False) -> None:
        args = ["tag", "-a", name, "-m", name] if annotated else ["tag", name]
        self.git(args=args)
        self.git(args=["push", "origin", f"refs/tags/{name}"])

    def attempt_sha(self) -> str:
        return self.git(
            args=["--git-dir", str(self.origin), "for-each-ref", "--format=%(objectname)", ATTEMPT_REF]
        )

    def run_gate(
        self, *, automatic: str = "true", ref: str = "refs/heads/main", succeeds: bool = True
    ) -> tuple[str, str]:
        # Model checkout fetch-depth: 0, refreshing the moving remote tag.
        self.git(args=["fetch", "origin", "+refs/tags/*:refs/tags/*"])
        self.output.write_text("")
        self.summary.write_text("")
        result = subprocess.run(
            ["bash", str(GATE)],
            cwd=self.repo,
            env={
                **os.environ,
                "PATH": self.path,
                "FAKE_GH_DIR": str(self.api),
                "GITHUB_REPOSITORY": "sesori-ai/sesori_apps_monorepo",
                "GITHUB_EVENT_NAME": "workflow_dispatch",
                "RELEASE_AUTOMATIC": automatic,
                "GITHUB_REF": ref,
                "GITHUB_SHA": self.git(args=["rev-parse", "HEAD"]),
                "GITHUB_OUTPUT": str(self.output),
                "GITHUB_STEP_SUMMARY": str(self.summary),
            },
            text=True,
            capture_output=True,
        )
        if succeeds:
            self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        else:
            self.assertNotEqual(result.returncode, 0)
        return self.output.read_text(), self.summary.read_text()

    def test_first_run_without_release_history_builds_and_records_attempt(self) -> None:
        output, _ = self.run_gate()
        self.assertEqual(output, "should_release=true\n")
        self.assertEqual(self.attempt_sha(), self.git(args=["rev-parse", "HEAD"]))
        self.assertEqual(self.git(args=["tag", "--list", "v*"]), "")

    def test_attempt_with_failed_step_is_not_retried(self) -> None:
        self.run_gate()
        # No success tag: one job lost its runner, another failed a real step.
        self.prior_runs(jobs_per_run=[[LOST_RUNNER, FAILED_STEP]])
        output, summary = self.run_gate()
        self.assertEqual(output, "should_release=false\n")
        self.assertIn("started steps", summary)
        self.assertIn("Run workflow", summary)

    def test_attempt_without_a_failed_run_is_not_retried(self) -> None:
        self.run_gate()
        output, summary = self.run_gate()
        self.assertEqual(output, "should_release=false\n")
        self.assertIn("already attempted", summary)

    def test_attempt_that_only_lost_runners_is_retried(self) -> None:
        self.run_gate()
        # A job that succeeded (preflight) started steps too; only unsuccessful jobs count.
        succeeded = {"conclusion": "success", "steps": [{"conclusion": "success", "started_at": "2026-12-18T15:45:00Z"}]}
        self.prior_runs(jobs_per_run=[[succeeded, LOST_RUNNER, {**LOST_RUNNER, "conclusion": "failure"}, QUEUED_STEPS]])
        output, summary = self.run_gate()
        self.assertEqual(output, "should_release=true\n")
        self.assertIn("only lost their runners", summary)
        self.assertEqual(self.attempt_sha(), self.git(args=["rev-parse", "HEAD"]))

    def test_runner_retries_stop_at_the_cap(self) -> None:
        self.run_gate()
        self.prior_runs(jobs_per_run=[[LOST_RUNNER]] * 2)
        output, _ = self.run_gate()
        self.assertEqual(output, "should_release=true\n")
        self.prior_runs(jobs_per_run=[[LOST_RUNNER]] * 3)
        output, summary = self.run_gate()
        self.assertEqual(output, "should_release=false\n")
        self.assertIn("3 failed runs", summary)

    def test_cancelled_job_that_started_steps_is_not_retried(self) -> None:
        self.run_gate()
        # Checkout succeeded, then the upload was cancelled: a deployment may have begun.
        self.prior_runs(jobs_per_run=[[LOST_RUNNER, STARTED_THEN_CANCELLED]])
        output, summary = self.run_gate()
        self.assertEqual(output, "should_release=false\n")
        self.assertIn("started steps", summary)

    def test_started_step_without_a_conclusion_is_not_retried(self) -> None:
        self.run_gate()
        started = {**QUEUED_STEPS, "steps": [{"name": "Upload", "conclusion": None, "started_at": "2026-12-18T15:50:00Z"}]}
        self.prior_runs(jobs_per_run=[[started]])
        output, summary = self.run_gate()
        self.assertEqual(output, "should_release=false\n")
        self.assertIn("started steps", summary)

    def test_failed_step_in_an_earlier_rerun_attempt_blocks_a_runner_retry(self) -> None:
        self.run_gate()
        # One run: attempt 1 failed a real step, its re-run (attempt 2) only lost runners.
        self.prior_runs(jobs_per_run=[[{**FAILED_STEP, "run_attempt": 1}, {**LOST_RUNNER, "run_attempt": 2}]])
        output, _ = self.run_gate()
        self.assertEqual(output, "should_release=false\n")
        self.assertIn("filter=all", self.gh_calls()[-1])

    def test_any_earlier_failed_step_blocks_a_runner_retry(self) -> None:
        self.run_gate()
        self.prior_runs(jobs_per_run=[[FAILED_STEP], [LOST_RUNNER]])
        output, _ = self.run_gate()
        self.assertEqual(output, "should_release=false\n")

    def test_annotated_internal_release_on_head_is_skipped(self) -> None:
        self.tag(name="v1.2.3-internal.42", annotated=True)
        output, _ = self.run_gate()
        self.assertEqual(output, "should_release=false\n")
        self.assertEqual(self.attempt_sha(), "")

    def test_stable_release_on_head_is_skipped(self) -> None:
        self.tag(name="v1.2.3")
        output, _ = self.run_gate()
        self.assertEqual(output, "should_release=false\n")

    def test_unrelated_tag_does_not_block_a_build(self) -> None:
        self.tag(name="docs-checkpoint")
        output, _ = self.run_gate()
        self.assertEqual(output, "should_release=true\n")

    def test_new_product_commit_after_failure_builds_and_moves_marker(self) -> None:
        self.run_gate()
        sha = self.commit(path="client/module_core/lib/core.dart")
        output, _ = self.run_gate()
        self.assertEqual(output, "should_release=true\n")
        self.assertEqual(self.attempt_sha(), sha)

    def test_product_change_before_a_docs_only_tip_is_not_lost(self) -> None:
        self.run_gate()
        self.commit(path="shared/sesori_shared/lib/model.dart")
        sha = self.commit(path="docs/notes.md")
        output, _ = self.run_gate()
        self.assertEqual(output, "should_release=true\n")
        self.assertEqual(self.attempt_sha(), sha)

    def test_irrelevant_changes_after_failure_do_not_retry_or_move_marker(self) -> None:
        self.run_gate()
        attempted = self.attempt_sha()
        for path in [
            "docs/notes.md",
            ".github/workflows/desktop-ci.yml",
        ]:
            with self.subTest(path=path):
                self.commit(path=path)
                output, _ = self.run_gate()
                self.assertEqual(output, "should_release=false\n")
                self.assertEqual(self.attempt_sha(), attempted)

    def test_desktop_changes_join_the_shared_release_cycle(self) -> None:
        self.run_gate()
        for path in ("client/desktop/lib/app.dart", "client/module_desktop_core/lib/core.dart"):
            with self.subTest(path=path):
                sha = self.commit(path=path)
                output, _ = self.run_gate()
                self.assertEqual(output, "should_release=true\n")
                self.assertEqual(self.attempt_sha(), sha)

    def test_bootstrap_from_release_skips_unrelated_changes(self) -> None:
        self.tag(name="v1.2.3-internal.42", annotated=True)
        self.commit(path="docs/notes.md")
        output, _ = self.run_gate()
        self.assertEqual(output, "should_release=false\n")
        self.assertEqual(self.attempt_sha(), "")

    def test_bootstrap_from_release_builds_product_changes(self) -> None:
        self.tag(name="v1.2.3")
        self.commit(path="bridge/app/lib/bridge.dart")
        output, _ = self.run_gate()
        self.assertEqual(output, "should_release=true\n")

    def test_release_automation_fixes_allow_another_attempt(self) -> None:
        self.run_gate()
        for path in [
            ".github/workflows/release-all-platforms.yml",
            ".github/workflows/_reusable-ios-testflight.yml",
            ".github/workflows/desktop-qualification.yml",
            ".github/scripts/package_desktop_macos.py",
            ".github/scripts/prepare_desktop_release.py",
            ".github/scripts/publish_desktop_release.py",
            ".github/workflows/desktop-linux-release.yml",
            ".github/scripts/publish_desktop_linux.py",
            ".github/scripts/package_desktop_linux.py",
            ".github/scripts/qualify_desktop_linux_package.sh",
            ".github/scripts/sign_desktop_linux.py",
            ".github/scripts/linux_signing.py",
            ".github/scripts/Dockerfile.linux-signing",
            ".github/scripts/github_release_assets.py",
            ".github/scripts/sign_bridge_linux.py",
            ".github/scripts/publish_bridge_linux_signatures.py",
            ".github/actions/setup-flutter/action.yml",
            ".github/actions/resolve-flutter-dart-version/action.yml",
            ".github/scripts/check_internal_release.sh",
            ".tool-versions",
            "tool/generate_release_notes.dart",
        ]:
            with self.subTest(path=path):
                sha = self.commit(path=path)
                output, _ = self.run_gate()
                self.assertEqual(output, "should_release=true\n")
                self.assertEqual(self.attempt_sha(), sha)

    def test_manual_run_retries_an_attempted_commit(self) -> None:
        self.run_gate()
        self.prior_runs(jobs_per_run=[[FAILED_STEP]] * 3)
        output, _ = self.run_gate(automatic="false")
        self.assertEqual(output, "should_release=true\n")
        self.assertEqual(self.gh_calls(), [])

    def test_manual_run_can_rebuild_a_tagged_commit(self) -> None:
        self.tag(name="v1.2.3-internal.42", annotated=True)
        output, _ = self.run_gate(automatic="false")
        self.assertEqual(output, "should_release=true\n")

    def test_manual_branch_run_does_not_change_main_checkpoint(self) -> None:
        self.run_gate()
        main_attempt = self.attempt_sha()
        self.commit(path="client/app/lib/app.dart")
        output, _ = self.run_gate(automatic="false", ref="refs/heads/feature")
        self.assertEqual(output, "should_release=true\n")
        self.assertEqual(self.attempt_sha(), main_attempt)

    def test_invalid_automatic_value_fails_without_recording_attempt(self) -> None:
        output, _ = self.run_gate(automatic="yes", succeeds=False)
        self.assertNotIn("should_release=true", output)
        self.assertEqual(self.attempt_sha(), "")

    def test_marker_push_failure_prevents_building(self) -> None:
        self.git(args=["remote", "set-url", "--push", "origin", str(self.fixture / "missing.git")])
        output, _ = self.run_gate(succeeds=False)
        self.assertNotIn("should_release=true", output)
        self.assertEqual(self.attempt_sha(), "")


if __name__ == "__main__":
    unittest.main()
