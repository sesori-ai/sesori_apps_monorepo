#!/usr/bin/env bash
# Run after a full checkout (including tags), inside release-all's concurrency
# group. Only this workflow's main runs own the rolling attempt marker.
# RELEASE_AUTOMATIC=true applies duplicate, released, and batch-path guards;
# false preserves the explicit manual retry path.
set -euo pipefail

ATTEMPT_TAG="internal-release-attempt"

skip_release() {
  echo "should_release=false" >> "$GITHUB_OUTPUT"
  echo "Skipping internal release: $1"
  echo "## Internal release skipped" >> "$GITHUB_STEP_SUMMARY"
  echo "$1" >> "$GITHUB_STEP_SUMMARY"
  exit 0
}

case "${RELEASE_AUTOMATIC:-}" in
  true) AUTOMATIC=true ;;
  false) AUTOMATIC=false ;;
  *)
    echo "::error::RELEASE_AUTOMATIC must be 'true' or 'false'." >&2
    exit 2
    ;;
esac

if [[ "$AUTOMATIC" == true ]]; then
  RELEASE_TAGS=$(git tag --points-at "$GITHUB_SHA" --list 'v[0-9]*')
  if [[ -n "$RELEASE_TAGS" ]]; then
    skip_release "Commit ${GITHUB_SHA} already has a release tag: ${RELEASE_TAGS//$'\n'/, }."
  fi

  BASELINE=$(git for-each-ref --format='%(objectname)' "refs/tags/${ATTEMPT_TAG}")
  if [[ "$BASELINE" == "$GITHUB_SHA" ]]; then
    # A failed attempt is retried only when every unsuccessful job, in every
    # re-run attempt (filter=all), never started a step: it lost its runner.
    # A started step may have begun a deployment, so any started step is final.
    # ponytail: at most 3 automatic attempts per commit, so a commit stuck on
    # runners stops retrying; Run workflow still retries by hand.
    MAX_ATTEMPTS=3
    FAILED_RUNS=$(gh api --paginate \
      "repos/${GITHUB_REPOSITORY}/actions/workflows/release-all-platforms.yml/runs?head_sha=${GITHUB_SHA}&status=completed&per_page=100" \
      | jq -r '.workflow_runs[] | select(.conclusion != "success" and .conclusion != "skipped") | .id')
    ATTEMPTS=$(grep -c . <<< "$FAILED_RUNS" || true)
    if [[ "$ATTEMPTS" -eq 0 || "$ATTEMPTS" -ge "$MAX_ATTEMPTS" ]]; then
      skip_release "Commit ${GITHUB_SHA} was already attempted (${ATTEMPTS} failed runs). Use Run workflow to retry manually."
    fi
    for RUN_ID in $FAILED_RUNS; do
      STARTED_JOBS=$(gh api --paginate "repos/${GITHUB_REPOSITORY}/actions/runs/${RUN_ID}/jobs?filter=all&per_page=100" \
        | jq -r '.jobs[] | select(.conclusion != "success" and .conclusion != "skipped")
          | select(any(.steps[]?; .started_at != null and .conclusion != null)) | .name')
      if [[ -n "$STARTED_JOBS" ]]; then
        skip_release "Commit ${GITHUB_SHA} was already attempted and run ${RUN_ID} had an unsuccessful job that started steps. Use Run workflow to retry manually."
      fi
    done
    echo "Retrying commit ${GITHUB_SHA}: ${ATTEMPTS} earlier attempt(s) only lost their runners." >> "$GITHUB_STEP_SUMMARY"
    # The batch was already judged release-relevant when it was first attempted.
    BASELINE=""
    SKIP_BATCH_CHECK=true
  fi

  if [[ -z "$BASELINE" && "${SKIP_BATCH_CHECK:-}" != true ]]; then
    # Bootstrap from the nearest release on this history. --always returns an
    # abbreviated SHA (not v*) when no release exists yet; that first run builds.
    BASELINE=$(git describe --tags --match 'v[0-9]*' --abbrev=0 --always "$GITHUB_SHA")
    if [[ "$BASELINE" != v* ]]; then
      BASELINE=""
    fi
  fi

  if [[ -n "$BASELINE" ]]; then
    # Desktop now shares the product cycle. Compare the whole batch, not only the tip.
    # Documentation still skips; release automation fixes can trigger a fresh attempt.
    if git diff --quiet "$BASELINE" "$GITHUB_SHA" -- \
      client/app/ client/desktop/ client/module_desktop_core/ \
      client/module_core/ client/module_auth/ client/module_prego/ client/module_app_ui/ \
      client/pubspec.yaml client/pubspec.lock client/analysis_options.yaml client/Makefile \
      shared/ bridge/ .tool-versions tool/generate_release_notes.dart \
      .github/actions/ .github/scripts/check_internal_release.sh .github/workflows/release-all-platforms.yml \
      .github/workflows/desktop-qualification.yml .github/scripts/qualify_desktop.py \
      .github/scripts/package_desktop_macos.py .github/scripts/macos_signing_ci.sh \
      .github/scripts/prepare_desktop_release.py .github/scripts/publish_desktop_release.py \
      .github/workflows/desktop-linux-release.yml .github/scripts/publish_desktop_linux.py \
      .github/scripts/package_desktop_linux.py .github/scripts/qualify_desktop_linux_package.sh \
      .github/scripts/sign_desktop_linux.py .github/scripts/linux_signing.py .github/scripts/Dockerfile.linux-signing \
      .github/scripts/github_release_assets.py .github/scripts/sign_bridge_linux.py \
      .github/scripts/publish_bridge_linux_signatures.py '.github/workflows/_reusable-*.yml'; then
      skip_release "No release-relevant changes since ${BASELINE}."
    else
      STATUS=$?
      if [[ "$STATUS" -ne 1 ]]; then
        echo "::error::Could not compare release changes (git diff exited ${STATUS})." >&2
        exit "$STATUS"
      fi
    fi
  fi
fi

# Write BEFORE version checks, store queries or builds: failure/cancellation
# needs no cleanup job, and inability to persist the marker prevents uploads.
# Defense in depth: the owning workflow rejects non-main dispatches before this
# script. Only main may own the rolling checkpoint.
if [[ "$GITHUB_REF" == "refs/heads/main" ]]; then
  git push --force origin "${GITHUB_SHA}:refs/tags/${ATTEMPT_TAG}"
fi

echo "should_release=true" >> "$GITHUB_OUTPUT"
{
  echo "## Internal release attempt"
  echo "Building commit ${GITHUB_SHA}. Manual runs bypass the automatic skip checks."
} >> "$GITHUB_STEP_SUMMARY"
