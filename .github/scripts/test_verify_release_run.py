import subprocess
import unittest
from copy import deepcopy
from datetime import datetime, timedelta, timezone
from unittest import mock

import verify_release_run
from verify_release_run import NotProven, verify

REPO = "sesori-ai/sesori_apps_monorepo"
COMMIT = "a" * 40
HEAD = "b" * 40
DIGEST = "c" * 64
NOW = datetime(2027, 1, 2, 12, 0, tzinfo=timezone.utc)
RUN = f"repos/{REPO}/actions/runs/77"
JOBS = f"{RUN}/jobs?filter=latest&per_page=100"
MAIN = f"repos/{REPO}/git/ref/heads/main"
COMPARE = f"repos/{REPO}/compare/{HEAD}...{'e' * 40}"
TAG = f"repos/{REPO}/commits/v2.0.1"
LATEST = f"repos/{REPO}/releases/latest"


def job(name, **changes):
    return {"name": name, "status": "completed", "conclusion": "success", "started_at": "2027-01-02T11:59:00Z",
            **changes}


START = f"Start npm publish · v2.0.1 · {COMMIT} · {DIGEST}"
APPROVE = f"Approve release · v2.0.1 · {COMMIT}"
GOOD = {
    RUN: {
        "path": ".github/workflows/submit-release.yml",
        "event": "workflow_dispatch",
        "head_branch": "main",
        "head_sha": HEAD,
        "repository": {"full_name": REPO},
        "head_repository": {"full_name": REPO},
        "display_title": "submit · production · both · build 1522",
    },
    MAIN: {"object": {"sha": "e" * 40}},
    COMPARE: {"status": "ahead"},
    JOBS: {"total_count": 3, "jobs": [job(APPROVE), job("Tag"),
                                      job(START, status="in_progress", conclusion=None)]},
    TAG: {"sha": COMMIT},
    LATEST: {"tag_name": "v2.0.1"},
}


class VerifyReleaseRunTest(unittest.TestCase):
    def check(self, answers, run_id="77", tag="v2.0.1"):
        return verify(api=answers.__getitem__, repo=REPO, run_id=run_id, tag=tag, now=NOW)

    def test_accepts_the_approved_run_that_is_publishing_this_release(self):
        self.assertEqual(self.check(GOOD), (COMMIT, DIGEST))
        finished = deepcopy(GOOD)
        finished[JOBS]["jobs"][2] = job(START)
        self.assertEqual(self.check(finished), (COMMIT, DIGEST))

    def test_refuses_every_other_run(self):
        def in_run(**changes):
            return lambda answers: answers[RUN].update(changes)

        def with_jobs(*jobs):
            return lambda answers: answers.update({JOBS: {"total_count": len(jobs), "jobs": list(jobs)}})

        approved = job(APPROVE)
        cases = {
            "another workflow": in_run(path=".github/workflows/bridge-npm-publish.yml"),
            "a look-alike workflow": in_run(path=".github/workflows/submit-release.yml.yml"),
            "a pushed run": in_run(event="push"),
            "another branch": in_run(head_branch="feature"),
            "a fork": in_run(head_repository={"full_name": "someone/sesori_apps_monorepo"}),
            "a beta run": in_run(display_title="submit · beta · both · build 1522"),
            "a commit that is not on main": lambda answers: answers[COMPARE].update(status="diverged"),
            "a commit newer than main": lambda answers: answers[COMPARE].update(status="behind"),
            "no approval job": with_jobs(job(START)),
            "approval still open": with_jobs(job(APPROVE, status="waiting", conclusion=None), job(START)),
            "approval refused": with_jobs(job(APPROVE, conclusion="failure"), job(START)),
            "approval skipped": with_jobs(job(APPROVE, conclusion="skipped"), job(START)),
            "another commit approved": with_jobs(job(APPROVE.replace(COMMIT, "d" * 40)), job(START)),
            "another version approved": with_jobs(job(APPROVE.replace("2.0.1", "2.0.0")), job(START)),
            "two approval jobs": with_jobs(approved, approved, job(START)),
            "no npm start yet": with_jobs(approved),
            "npm start skipped": with_jobs(approved, job(START, conclusion="skipped")),
            "npm start queued": with_jobs(approved, job(START, status="queued", conclusion=None)),
            "npm start failed": with_jobs(approved, job(START, conclusion="failure")),
            "unfilled job name": with_jobs(approved, job("Start npm publish · v2.0.1 ·  · ")),
            "text around the job name": with_jobs(approved, job(f"x {START}")),
            "an old run": with_jobs(approved, job(START, started_at="2027-01-02T10:59:00Z")),
            "a run from the future": with_jobs(approved, job(START, started_at="2027-01-02T12:30:00Z")),
            "another version": with_jobs(approved, job(START.replace("2.0.1", "2.0.0"))),
            "hidden jobs": lambda answers: answers[JOBS].update(total_count=101),
            "a moved tag": lambda answers: answers[TAG].update(sha="d" * 40),
            "a newer release": lambda answers: answers[LATEST].update(tag_name="v2.0.2"),
        }
        for name, change in cases.items():
            with self.subTest(name):
                answers = deepcopy(GOOD)
                change(answers)
                with self.assertRaises(NotProven):
                    self.check(answers)

    def test_refuses_a_run_id_that_is_not_a_number(self):
        for run_id in ("", "0", "77/attempts/1", "77?x=", "../77", "77\n", "٧٧"):
            with self.subTest(run_id), self.assertRaises(NotProven):
                self.check(GOOD, run_id=run_id)

    def test_a_failed_lookup_asks_for_an_approval(self):
        arguments = ["x", "--repository", REPO, "--run-id", "77", "--tag", "v2.0.1"]
        failures = (subprocess.CalledProcessError(1, "gh"), None)
        for failure in failures:
            answer = mock.Mock(side_effect=failure, return_value={})
            with mock.patch.object(verify_release_run, "github", answer), mock.patch("sys.argv", arguments), \
                    mock.patch("sys.stderr"), mock.patch("builtins.print") as printed:
                verify_release_run.main()
            self.assertEqual([call.args for call in printed.call_args_list if not call.kwargs], [("approved=false",)])


if __name__ == "__main__":
    unittest.main()
