"""Decides whether bridge-npm-publish.yml may skip its own approval.

Anyone with write access can start that workflow and name any run, so nothing the caller sends is believed.
Only GitHub's own record of the named run counts: the approved run of submit-release.yml on main that is
publishing exactly this tag right now. Its publish-npm job's name carries the commit and the checksum digest,
because the tag and the release files can be changed by anyone with write access.

Anything else, also a failed lookup, prints approved=false and the workflow asks for an approval.
"""
import argparse
import json
import re
import subprocess
import sys
from datetime import datetime, timedelta, timezone

SUBMIT = ".github/workflows/submit-release.yml"
APPROVE_JOB = "Approve release · {tag} · {commit}"
START_JOB = re.compile(r"Start npm publish · (v\d+\.\d+\.\d+) · ([0-9a-f]{40}) · ([0-9a-f]{64})")
TITLE = re.compile(r"submit · production · (both|ios|android|bridge-only) · build \d+")
MAX_AGE = timedelta(hours=1)


class NotProven(Exception):
    pass


def require(condition, reason):
    if not condition:
        raise NotProven(reason)


def verify(*, api, repo, run_id, tag, now):
    """Returns (commit, checksums digest) of the approved release, or raises NotProven."""
    require(re.fullmatch(r"[1-9]\d*", run_id), "no release run given")
    run = api(f"repos/{repo}/actions/runs/{run_id}")
    require(run["path"] == SUBMIT, f"not a run of {SUBMIT}")
    require(run["event"] == "workflow_dispatch", "not a dispatched run")
    require(run["head_branch"] == "main", "not a run on main")
    require(run["repository"]["full_name"] == run["head_repository"]["full_name"] == repo, "another repository")
    require(TITLE.fullmatch(run["display_title"]), "not a production run")
    # A tag may also be called "main", so ask for the branch; the workflow file itself must be one that main had.
    main_sha = api(f"repos/{repo}/git/ref/heads/main")["object"]["sha"]
    require(api(f"repos/{repo}/compare/{run['head_sha']}...{main_sha}")["status"] in ("ahead", "identical"),
            "the run's commit is not on main")

    page = api(f"repos/{repo}/actions/runs/{run_id}/jobs?filter=latest&per_page=100")
    require(page["total_count"] <= len(page["jobs"]), "too many jobs to check")
    starts = [(job, match) for job in page["jobs"] if (match := START_JOB.fullmatch(job["name"]))]
    require(len(starts) == 1, "the run did not start an npm publish")
    job, match = starts[0]
    require(job["status"] == "in_progress" or job["conclusion"] == "success", "the npm start did not succeed")
    age = now - datetime.fromisoformat(job["started_at"])
    require(timedelta(minutes=-5) <= age <= MAX_AGE, "the npm start is not recent")

    approved_tag, commit, digest = match.groups()
    require(approved_tag == tag, "the run released another version")
    approvals = [job for job in page["jobs"] if job["name"].startswith("Approve release")]
    require(len(approvals) == 1 and approvals[0]["conclusion"] == "success"
            and approvals[0]["name"] == APPROVE_JOB.format(tag=tag, commit=commit),
            "the run has no approval for this version and commit")
    require(api(f"repos/{repo}/commits/{tag}")["sha"] == commit, "the tag moved to another commit")
    require(api(f"repos/{repo}/releases/latest")["tag_name"] == tag, "not the newest release")
    return commit, digest


def github(path):
    return json.loads(subprocess.run(["gh", "api", path], check=True, capture_output=True, text=True).stdout)


def main():
    parser = argparse.ArgumentParser()
    for name in ("--repository", "--run-id", "--tag"):
        parser.add_argument(name, required=True)
    args = parser.parse_args()
    try:
        commit, digest = verify(api=github, repo=args.repository, run_id=args.run_id, tag=args.tag,
                                now=datetime.now(timezone.utc))
    except (NotProven, KeyError, TypeError, ValueError, subprocess.CalledProcessError) as error:
        print(f"Needs an approval: {type(error).__name__}: {error}", file=sys.stderr)
        print("approved=false")
        return
    print(f"approved=true\ncommit={commit}\nchecksums_sha256={digest}")


if __name__ == "__main__":
    main()
