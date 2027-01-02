# Releasing Sesori Bridge

## Current distribution

- **Enabled by default:** GitHub Releases
- **Enabled by default:** npm publish via npm trusted publishing
- **Release selector:** installers always use the newest stable GitHub release tagged `v*`. The runtime auto-updater follows the configured update track — `stable` (default) uses stable `v*` releases, while `internal` also picks up `v*-internal.*` pre-releases (see `config track` in [INSTALL.md](INSTALL.md)).

## Release tag

Use shared `vX.Y.Z` tags:

```bash
vX.Y.Z
```

Example:

```bash
v0.3.1
```

## Before release

From repo root:

```bash
cd bridge
dart pub get
make test
make analyze

cd ../
shellcheck --severity=error install.sh
bash -n install.sh
```

## Linux CLI signing

Both native Linux archives receive detached OpenPGP signatures before shared internal
or production publication. The existing `linux-signing` environment supplies the same
protected signing subkey used by desktop packages; no new key or approval gate is needed.
The signer's container has no network access and never unpacks or executes an archive.
Published signature/key bytes and their unchanged archives are verified anonymously.

See [Linux signing](../docs/desktop/linux-signing.md) for the public fingerprint,
manual verification, and the main-only `sign-linux-release.yml` bootstrap action for
existing public archives. That action adds signatures without rebuilding, replacing
archive/checksum bytes or changing release metadata. The CLI installer/updater still
checks SHA-256; it does not yet enforce OpenPGP signatures automatically.

## macOS code signing setup

macOS binaries are signed in CI with a Developer ID Application certificate. The following secrets must be configured in the GitHub repository:

| Secret | Description |
|--------|-------------|
| `MACOS_CERT_P12_BASE64` | Base64-encoded `.p12` containing the Developer ID Application certificate and private key |
| `MACOS_CERT_PASSWORD` | Password for the `.p12` file |
| `MACOS_KEYCHAIN_PASSWORD` | Password for the temporary keychain created during CI |

And the following repository variable:

| Variable | Description |
|----------|-------------|
| `APPLE_TEAM_ID` | 10-character Apple Team ID |

### Creating the certificate

1. Generate a Certificate Signing Request (CSR) on a Mac:
   - Open Keychain Access → Certificate Assistant → Request a Certificate From a Certificate Authority
   - Email: your Apple ID email
   - Name: must match the CI signing identity (e.g., `DigitalBlock Labs LTD`)
   - Request is: Saved to disk
   - Key pair: RSA, 2048 bits

2. Download the certificate from [Apple Developer Portal](https://developer.apple.com):
   - Certificates, Identifiers & Profiles → + → Developer ID Application
   - Upload the CSR
   - Download the `.cer` file

3. Export as `.p12`:
   - Double-click the `.cer` to install it into your login keychain
   - In Keychain Access, find it under "My Certificates"
   - Select both the certificate **and** its private key
   - Right-click → Export 2 items → choose `.p12` format
   - Set a strong password

4. Base64-encode for GitHub (use `-b 0` to produce a single-line string):
   ```bash
   base64 -b 0 -i DeveloperIDApplication.p12 | pbcopy
   ```
   Paste the result as the `MACOS_CERT_P12_BASE64` secret.

## Release steps

The bridge releases together with the mobile apps under the shared `vX.Y.Z`
version. There is no manual tagging — tags and GitHub releases are created by
the workflows.

### 1. Bump version

```bash
make bump-version TYPE=patch
```

That bump step is the source of truth for the release version. It must keep `bridge/app/pubspec.yaml`, `bridge/sesori_bridge_foundation/lib/src/bridge_version.dart`, all six npm package manifests in `bridge/app/npm/`, and `client/app/pubspec.yaml` aligned to the same `X.Y.Z` semantic release. For an explicit version, run `make bump-version VERSION=X.Y.Z`. The bump is REQUIRED after every production release: `release-all-platforms.yml` fails its preflight guard for a new build whose version already has a `v<version>` tag on another commit.

### 2. Merge to main and wait for the hourly release

Internal releases are triggered by **Alex's Google Cloud Scheduler** job `sesori-internal-release` in
`sesori-ai/europe-west1` at **45 minutes past the hour** (`45 * * * *`, UTC), not on each merge.
The job calls the private Cloud Run service `sesori-release-scheduler`, which uses the repository-limited GitHub App to
invoke `release-all-platforms.yml` on `main` with `automatic=true`. The workflow has no GitHub cron.
Each run uses its triggering main SHA throughout; later merges wait for the next run. The existing concurrency group
serializes main releases without cancelling an active build.

For missing hourly releases, inspect [Alex's scheduler job](https://console.cloud.google.com/cloudscheduler/jobs/edit/europe-west1/sesori-internal-release?project=sesori-ai)
and the Cloud Run delivery/dispatch logs before checking the GitHub workflow run. Dispatch-failure alerts route to
`alex@vespr.xyz`; GitHub owns build status and failed-action notifications. See the
[dispatcher runbook](../tool/release_scheduler/README.md) for pause/resume, IAM, retry, and key-rotation instructions.

Automatic runs skip commits that already carry a release tag or match the rolling `internal-release-attempt` tag.
Otherwise, they compare the whole batch against that attempt (or the nearest release tag before the first attempt).
Mobile, desktop, shared, bridge and release-automation changes qualify for the shared cycle, including store uploads;
unrelated documentation does not. Exact paths live in `.github/scripts/check_internal_release.sh`.

Before version validation, store queries, or builds, the workflow moves the lightweight `internal-release-attempt` tag to the chosen SHA. A failure or cancellation therefore cannot cause hourly retries of that commit. A later relevant change allows another attempt; the marker is not a release and creates no GitHub release object. If recording the marker fails, no build starts.

An eligible run uploads mobile apps to TestFlight / Play internal and builds all six bridge archives with
`X.Y.Z-internal.<N>` baked in. Only after all core products succeed, it pushes a `v<X.Y.Z>-internal.<N>` tag
and publishes its GitHub prerelease: bridge binaries, Linux signatures/public key,
`checksums.txt` and regenerated notes. Internal tags remain immutable build-number-to-commit mappings.
Cleanup retains the newest completed internal preview independently for macOS and Linux
alongside the current core release. A platform's failure cannot erase its previous public downloads, even when
the other platform advances. Older previews retire after their platform has a newer completion.
The default `stable` bridge updater ignores
prereleases; `sesori-bridge config track internal` selects the newest `-internal.<N>` core release.

Native macOS desktop builds use the same source and aligned build number, with their own signing/qualification.
Desktop attaches its installers and separate `desktop-checksums.txt`/`desktop-release.json`
after both its native jobs and the existing shared finalizer pass. Desktop never changes bridge assets, checksums,
tags, prerelease status or Latest. Desktop failure remains visible without changing core finalization.

Linux internal previews use the same aligned source/build with native x64/arm64 DEB/RPM packaging
and OpenPGP signing. They attach after core finalization, independently of macOS completion. Their last-uploaded
`desktop-linux-release.json` marks completion; per-CPU checksum/signature pairs and `desktop-linux-public.asc`
remain separate from CLI assets. Main-only bootstrap can target an existing shared internal release without
store uploads. Production attaches stable Linux packages the same way (first `v1.10.1`);
see [Linux signing](../docs/desktop/linux-signing.md).

Stable bridge/npm cleanup skips either platform's completed internal previews, including bridge-only production and
pending/failed stable desktop attachment. Internal rollover owns their retirement; stable desktop availability
does not replace the internal channel.

For an immediate build or a retry after fixing credentials/store issues, open **Actions → Release All Platforms → Run workflow**, normally on `main`, leaving **automatic** unchecked (`false`). This explicit manual retry bypasses the automatic tag/path checks but still validates versions and allocates a fresh aligned build number. Manual builds on another branch do not move main's attempt marker. The standalone iOS/Android manual workflows remain available.

Cloud Scheduler provides hourly release opportunities with bounded delivery retries, not a strict store quota:
delayed runs and manual uploads still count against each store's limits. Re-running the Scheduler job is an automatic
dispatch, so it does not retry an already-attempted build; use GitHub's manual path above for that.

### 3. Submit to production

Run the `Submit Release` workflow (`submit-release.yml`) with the build number to promote. It first looks up the version and commit of that build, which changes nothing. The next job, `Approve release`, names both and waits for one approval by a reviewer of the `release-approval` environment. Nothing is sent, tagged or published before it, and nothing asks again after it: stores, bridge, npm and computer updates follow on their own, and **Re-run failed jobs** keeps the approval. Rerunning all jobs, or the lookup alone, asks again. To stop later steps, cancel the run. For production it rebuilds the bridge from the resolved commit with the clean version, tags `v<X.Y.Z>`, and creates the GitHub release with the six archives plus `checksums.txt`. Use `platforms: bridge-only` for a bridge hotfix that skips the app stores.

- `publish_bridge` ticked (default): the release goes live as soon as its files are verified — bridge auto-update reaches all users right away — and npm follows.
- `publish_bridge` unticked: the release is created as a pre-release, invisible to the auto-updater until you promote it in the GitHub UI. Then publish npm by hand (below).

Enter the newest build. Google Play only promotes a build that is still on a track, and each internal build replaces the one before it. After the approval, `Check the stores have the build` stops the run when the build is gone from every track. Nothing has been submitted then; start again with the newest build. While a production run is open, also while it waits for the approval, internal Android uploads wait for it, so the rest of an internal release (tag, pre-release, desktop) finishes later. Approve or cancel a run you started: one that nobody approves holds them back until GitHub ends it after 30 days. The check can't see everything: Google's API doesn't tell when Play Console waits for a form, such as an updated trader status, so open Play Console once before a release.

If one store fails, the tag, the GitHub release, npm and the computer updates wait. Fix the cause and use **Re-run failed jobs** (within 30 days). A rerun doesn't repeat a store check that had passed. If a newer internal build has replaced the build since then, the Android step fails with "version codes could not be found", while iOS may already be sent. Then finish Android by hand, as for 2.0.1: in Play Console, open Production, create a release, add this build from the library, paste the release notes and roll it out. Once Play Console has accepted it, use **Re-run failed jobs**; the remaining jobs follow. A run refuses to send or publish a version older than the newest live release.

macOS desktop packages rebuild that same source with the stable channel and attach after the
shared release job; no second approval is required. Beta and `bridge-only` do not publish desktop.
Private `macos-packaging` qualification can pin `source_sha` and `build_number` without publishing.

### 4. npm publish (automatic)

Once the release is live, `submit-release.yml` starts `bridge-npm-publish.yml` on `main`. The publish skips its own approval only when `.github/scripts/verify_release_run.py` can prove from GitHub's records that this approved run is publishing exactly this version, commit and `checksums.txt` right now.

To publish npm by hand, for example after promoting a pre-release, choose **Actions → Bridge npm publish → Run workflow** on `main` with the tag and leave `release_run` empty. It waits for a `release-approval` reviewer and publishes exactly the commit and `checksums.txt` found before the approval. Promoting a release never publishes npm by itself.

### What protects a release

Keep these settings together; the workflows rely on all of them.

| Setting | Value |
|---|---|
| Environment `release-approval` | Required reviewers, only `main`, no administrator bypass, no secrets. The approve jobs stop when the reviewers are missing. |
| Environment `store-production` | Only `main`, no reviewers. The only place for the App Store and Google Play keys that can release. Also part of npm's trust. |
| Environment `store-beta` | Only `main`, no reviewers. The keys for internal builds, under the same names: an App Store Connect key with the Developer role, and a Google service account that may only release to testing tracks. Apple may refuse that role the TestFlight test notes; the build then succeeds without them. |
| Ruleset `Protect GitHub Actions files` on `main` | Changes under `.github/` need a code owner (`.github/CODEOWNERS`). Repository admins can bypass it. |

`store-production` has no reviewers, so a job that uses it must depend on an approve job. The exception is the APK download, which publishes nothing to users. Internal builds use `store-beta` and need no approval. `.github/scripts/test_release_approval.rb` lists these jobs and fails CI when another job could use the keys without an approval.

### Release tagger App

`submit-release.yml` pushes the `v<X.Y.Z>` tag and creates the release with a token for the `sesori-release-tagger` GitHub App instead of `GITHUB_TOKEN`. The tag points at the build commit. When a workflow file has changed on `main` since that build, GitHub refuses that tag push or release from any token without Workflows write, and `GITHUB_TOKEN` can never have it.

Making the release live uses `GITHUB_TOKEN` on purpose: its events start no workflow, while an App's would run the old `release: released` npm publish that tags up to `v2.0.1` still carry.

The App has Contents and Workflows write on this repository only. Its client ID and private key are the `RELEASE_TAGGER_CLIENT_ID` and `RELEASE_TAGGER_PRIVATE_KEY` secrets of the `release-tagging` environment, which only `main` can deploy to. If the key is lost, generate a new one in the App settings, replace the secret, and delete the old key.

## What the release pipeline does

1. builds binaries for macOS arm64/x64, Linux x64/arm64, Windows x64/arm64 (`_reusable-bridge-build.yml`)
2. renames `bridge` to `sesori-bridge` and signs the macOS binaries
3. creates release archives and signs both Linux archives with OpenPGP
4. generates basename-based `checksums.txt`
5. creates the `v<X.Y.Z>` GitHub Release and uploads all assets (`submit-release.yml`)
6. publishes the six platform npm bootstrap packages from those tagged release assets
7. publishes the `@sesori/bridge` wrapper package through npm trusted publishing

## Manual test release and install

Use this sequence when you want to test the real packaged distribution flow end to end.

### A. Test a GitHub Release for the shell installers

1. Bump the shared App + Bridge version with `make bump-version TYPE=<type>` or `make bump-version VERSION=X.Y.Z`.
2. Merge to main and wait for the next hourly `release-all-platforms.yml` run to roll the internal pre-release, or use **Run workflow** for an immediate build.
3. Run `Submit Release` for production (use `platforms: bridge-only` to skip the app stores).
4. Wait for the `v<X.Y.Z>` GitHub Release to be published with its assets and `checksums.txt`.
5. Verify the release contains all six archives, `checksums.txt`, both Linux `.tar.gz.asc` signatures and public key.
6. Test the shell installer against that release:

```bash
# from a clone of this repo
bash install.sh
sesori-bridge --version
```

Or with the hosted installer from that exact tag:

```bash
curl -fsSL https://raw.githubusercontent.com/sesori-ai/sesori_apps_monorepo/vX.Y.Z/install.sh | bash
sesori-bridge --version
```

Windows:

```powershell
irm https://raw.githubusercontent.com/sesori-ai/sesori_apps_monorepo/vX.Y.Z/install.ps1 | iex
sesori-bridge --version
```

The expected result is that `sesori-bridge --version` prints `X.Y.Z` from the managed install root. If PATH has not refreshed in the current shell yet, open a new terminal or use the managed binary path directly.

### B. Test the npm bootstrap path with `npx`

After the tagged workflow finishes, test the exact npm package version:

```bash
npx @sesori/bridge@X.Y.Z

# If PATH has not refreshed in this shell yet, open a new terminal
# or run ~/.local/share/sesori/bin/sesori-bridge directly on macOS/Linux.
sesori-bridge --version
```

The expected result is that `npx` installs or refreshes the managed runtime, then exits with a clear next-step message. The long-lived command is still `sesori-bridge`, not a binary inside `node_modules`. If npm does not materialize the platform package in the exec tree, the wrapper must fall back to the exact tagged GitHub Release asset for `vX.Y.Z` and still install the same managed runtime.

### C. Manual uninstall verification

After either install path, confirm uninstall behavior matches the contract:

- `npm uninstall @sesori/bridge` removes only the npm package, not the managed install.
- Full uninstall is manual directory deletion:
  - macOS / Linux: `rm -rf ~/.local/share/sesori`
  - Windows: `Remove-Item -Recurse -Force "$env:LOCALAPPDATA\sesori"`

### D. Automatic update verification

Auto-update only applies when the bridge is launched from the managed install path.

- Managed installs check at startup.
- Managed installs poll again every 4 hours while running.
- Auto-update is skipped in CI.
- Auto-update is skipped when `SESORI_NO_UPDATE=1` is set.
- Direct execution from npm-owned `node_modules` payloads is unsupported and not an auto-update path.

## Verify release

Check the GitHub Release contains:

- `sesori-bridge-macos-arm64.tar.gz`
- `sesori-bridge-macos-x64.tar.gz`
- `sesori-bridge-linux-x64.tar.gz`
- `sesori-bridge-linux-arm64.tar.gz`
- `sesori-bridge-windows-x64.zip`
- `sesori-bridge-windows-arm64.zip`
- `checksums.txt`
- `sesori-bridge-linux-x64.tar.gz.asc`
- `sesori-bridge-linux-arm64.tar.gz.asc`
- `sesori-linux-public.asc`

`checksums.txt` must use archive basenames as keys, for example:

```text
<sha256>  sesori-bridge-macos-arm64.tar.gz
```

Then verify install:

```bash
bash install.sh
sesori-bridge --version
```

Managed installs from these installers are the supported long-lived runtime and the only binaries eligible for startup or periodic auto-update. The npm package stays bootstrap-only: users run `npx @sesori/bridge` to install or refresh the managed runtime, then run `sesori-bridge` from the managed launcher path. Direct execution of platform package binaries inside npm-owned locations is unsupported. `npm uninstall` does not remove the managed install, so release docs and support copy must keep pointing users to manual removal of `~/.local/share/sesori/` (and `~/.local/bin/sesori-bridge`) or `%LOCALAPPDATA%\sesori\` when they want a full uninstall.

## npm trusted publishing prerequisites

Configure npm trusted publishing for all seven packages in this repo against the exact workflow file `.github/workflows/bridge-npm-publish.yml`:

- `@sesori/bridge`
- `@sesori/bridge-darwin-arm64`
- `@sesori/bridge-darwin-x64`
- `@sesori/bridge-linux-x64`
- `@sesori/bridge-linux-arm64`
- `@sesori/bridge-win32-x64`
- `@sesori/bridge-win32-arm64`

Those trusted publisher entries must match the GitHub owner, repository, and workflow filename exactly. The workflow verifies the archived GitHub Release assets against `checksums.txt`, derives each platform npm payload from those exact release artifacts, and then publishes through npm trusted publishing on `ubuntu-latest`.
Each of the seven trusted-publisher entries must also set the **Environment** field to `store-production`, because the `publish-platform` and `publish-wrapper` jobs in `bridge-npm-publish.yml` run in that GitHub environment, so the OIDC subject includes it; a mismatch makes publishing fail.

> **First publish of a brand-new package.** A package that has never been published (for example `@sesori/bridge-win32-arm64`) does not exist on the registry yet, and npm trusted publishing can only be attached to a package that already exists. So the package must be published once manually first. That first manual publish MUST use a throwaway placeholder version — never the committed release version: from the package directory run `npm pkg set version=0.0.1`, then `npm publish --access public`, then `git checkout -- package.json` to discard the placeholder bump. Using a placeholder avoids two problems: it does not burn the real release version (the release workflow publishes that exact version later, with `lib/runtime` bundled), and it does not ship a real version with an empty runtime. After the placeholder publish exists, attach the trusted publisher entry and let the release workflow publish the real version.
