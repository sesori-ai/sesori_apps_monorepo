# Runtime and dependency refresh, 2026-12-15

Status: completed.

The recurring maintenance run: bring every dependency surface of the monorepo up to
date (`.agents/skills/update-dependencies/SKILL.md`) and raise every registered harness
to its current upstream release (`.agents/skills/update-backend-runtimes/SKILL.md`).
Floors (`minPathVersion` / `minVersion`) stay unchanged. This follows the 2026-12-07
runtime refresh and the `maintenance-2026-12-07` dependency run; no other
`runtime-refresh-*` plan is active.

## Harnesses

All 12 `knownPlugins` entries in `bridge/app/lib/src/runtime/plugin_registry.dart` are
covered. Release channels were checked on 2026-12-15.

| Harness | Target before | Candidate | Floor (unchanged) | Update | Verification |
|---|---|---|---|---|---|
| OpenCode | 2.5.1 | 2.5.1 (`@opencode/cli` npm, GitHub `v2.5.1`) | PATH 1.14.0 | None, already newest | — |
| Antigravity | 1.5.2 | 1.5.29 (ACP registry `antigravity-acp`, 2026-12-11) | Exact package/server pair | Held at 1.5.2, see Deferrals | Audit only |
| Codex | 0.177.4 | 0.177.4 (`rust-v0.177.4`, npm) | 0.139.0 | None, already newest | — |
| GitHub Copilot | 1.0.126 | 1.0.126 (`v1.0.126`, npm) | 1.0.78 | None, already newest | — |
| Cursor | 2026.12.10-bbb5732 | — | date 2026.09.23 | Excluded: pinned while the owner decides on workspace trust | — |
| Claude Code | 2.1.347 | 2.1.347 (npm `latest`) | 2.1.221 | Done in #3353 | — |
| Hermes Agent | 1.0.4 | 1.0.4 (`v1.0.4`) | 0.20.0 | None, already newest | — |
| Pi | 1.10.0 | 1.10.0 (`v1.10.0`, npm) | 0.99.0 | None, already newest | — |
| Oh My Pi | 19.6.1 | 19.6.1 (`v19.6.1`) | 17.2.13 | None, already newest | — |
| DeepSeek | adapter 0.3.0 (dsh 0.2.2-rc.5) | adapter 0.3.1 (dsh `next` 0.3.0-rc.2) | 0.1.5 | sesori-deepseek-acp#37 + step 7 (#3360) | Live pass (sandbox, 9router): managed install, initialize, new, prompt, load in a fresh process |
| Grok Build | 1.0.104 | 1.0.112 (`x.ai/cli/stable`) | 1.0.5 | Step 5 (#3356, merged) | Live pass (sandbox, 9router): initialize, new, prompt, list, load in a fresh process, close |
| Muse Code | 1.4.28 | 1.4.28 (ACP registry `muse-code`) | 1.4.28 | None, already newest | — |

Antigravity 1.5.29 replaces the `agy-acp-server-*.zip` server/harness pair on
`dl.google.com` with one `antigravity` CLI on `storage.googleapis.com`: tarballs on
macOS and Linux, raw `cli_windows_{x64,arm64}.exe` files on Windows, launched as
`antigravity acp --process-per-session`. Its ACP `authenticate` (oauth-personal) opens a
browser on the bridge machine and prints no URL; over SSH it refuses and points at
`agy acp --login`, a paste-a-code flow. That breaks Sesori's mobile and remote sign-in,
so step 6 holds at 1.5.2 (whose archives still serve) until the owner decides how
sign-in should work. When it is taken, the step must also cover:

- both install paths: archive extraction on macOS/Linux and direct executable placement
  plus a launch check for both Windows architectures;
- existing 1.5.2 installs: the exact-version check in `AntigravityRuntimeService` and
  disabled managed upgrades under `--antigravity-bin` can strand a user pointing at the
  old server, so the upgrade checks include the old explicit path and the PATH pair, and
  `docs/ANTIGRAVITY.md` gets the replacement or recovery steps;
- the new isolation surface: `--gemini-dir` (GEMINI_HOME is ignored),
  `AGY_CLI_FORCE_FILE_TOKEN_STORAGE`, `AGY_CLI_DISABLE_AUTO_UPDATE=1`, the new profile
  layout and a bare `--version`. 1.5.29 accepts the `AGY_LLM_GATEWAY_*` variables over
  the openai wire.

Muse Code is registered but missing from the runtime skill's inventory and reference;
step 8 adds it.

## Dependency surfaces

Flutter 3.50.2 → 3.50.3 (Dart 3.14.3). Every surface the skill's Phase 0 sweep finds is
in scope: Dart pubspecs and lockfiles with codegen re-runs, SwiftPM, Fastlane, the
Android toolchain, GitHub Actions and the toolchains they install, Docker images, Node
(`tool/release_scheduler`) and pinned tool versions in scripts. `shared/no_slop_linter`
stays untouched.

## Steps

1. Plan, docs-only.
2. Flutter 3.50.3 and Dart dependencies (shared, bridge, client) with codegen, SwiftPM and Fastlane (#3359).
3. Android toolchain: no PR. Checked 2026-12-15, everything is already the latest stable
   (AGP 9.5.3, KGP 2.5.0, google-services 4.6.0, Crashlytics 3.0.8, app-side deps); the
   CI JDK stays 25. The step number is kept so the other titles stay stable.
4. a. GitHub Actions, CI toolchains, Docker images, Node and pinned script tools (#3357).
   b. Move the Fedora qualification fixtures from 44 to 45 (#3358). The dispatch
      qualification runs on `main` right after merge and must pass before the next Linux
      release; on failure, fix or revert to 44. `qualify_desktop_linux_session.py`
      prepares both runs with the current publisher, so a retained Fedora 44 run can't be
      the previous one: dispatch two successful `linux-packaging` runs after merge, both
      with `channel=internal`, increasing version/build numbers and the `.tool-versions`
      Flutter pin, then pass the older as `previous_packaging_run` and the newer as
      `packaging_run` to `linux-session`.
5. Grok Build 1.0.104 → 1.0.112.
6. Antigravity 1.5.2 → 1.5.29: held, no PR in this run (sign-in blocker above). The
   step number is kept so the other titles stay stable.
7. DeepSeek: pin the `sesori-deepseek-acp` release that embeds dsh 0.3.0-rc.2 (adapter
   0.3.1 from sesori-deepseek-acp#37, released as tag `v0.3.1` on merge commit 425147984c; #3360).
8. Retire this plan, record the dated run in the regression doc, and correct the skills (Muse inventory and any release-channel changes found).

Steps 2–7 touch separate files and run in parallel. Step 7 waits for the
`sesori-ai/sesori-deepseek-acp` adapter release. Harness steps edit their own rows in
`docs/HARNESS_CAPABILITIES.md` and `docs/regression/plugin-setup-and-lifecycle.md`;
later PRs rebase onto `main` to resolve adjacent-row conflicts.

## Other repositories

Same run, one PR per repository, titled `[runtime-refresh-2026-12-15]` without a step:
`sesori_auth_server`, `sesori_relay_server`, `sesori_analytics_platform`,
`landingpage`, `sesori-figma-review`, `app-stores-metadata`, `pr-monitor-plugin` and
`sesori-deepseek-acp` (dependencies plus the dsh 0.3.0-rc.2 migration and release).
Fastlane 2.243.0 with fastlane#30442 already shipped in `app-stores-metadata` #3.

## Verification

- Dependency steps: `make analyze`, `make test`, `make codegen` in shared, bridge and
  client; `flutter build apk --debug`; actionlint and the `.github/scripts` tests;
  every Dockerfile builds.
- Harness steps: managed-asset digests from the official release, owning package tests
  and analyzer, and a live sandbox check per the `sesori-live-harness-tests` rules
  (isolated HOME under `env -i`, model pinned to the 9router `test-oai`).

## Deferrals

Filled in as steps report; each names its blocker.

| Item | Current | Latest | Blocker |
|---|---|---|---|
| build_runner 2.17 / build 5 (client) | 2.16.2 / 4.0.11 | 2.17 / 5 | injectable_generator 3.1.4 requires build ^4 |
| xml | 7.0.1 | 7.2 | vector_graphics_compiler allows at most 7.0.1 |
| accessibility_tools | 2.8.0 | 3 | widgetbook 3.25 requires ^2.6 |
| desktop_drop / cross_file | 0.8.0 / 0.3.5+5 | 0.9 / 0.4 | share_plus, file_selector and image_picker require cross_file ^0.3 |
| test / test_api / material_color_utilities | SDK pins | newer | Pinned by the Flutter SDK |
| Gradle wrapper | 9.8.2 | 9.9.4 | KGP 2.5.0 supports Gradle only up to 9.8.1; take 9.9 once a KGP release lists it |
| Antigravity | 1.5.2 | 1.5.29 | ACP sign-in opens the bridge machine's browser (breaks mobile/remote sign-in); owner decision on the sign-in flow |
| Fedora qualification fixtures | 44 | 45 | Approved 2026-12-15; moves in step 4b with a dispatch qualification run |

Other repositories (single PRs: pr-monitor-plugin#49, landingpage#170,
sesori-figma-review#17, app-stores-metadata#14; analytics#38 merged; docs, .github and
sesori-distribution needed nothing):

| Item | Current | Latest | Blocker |
|---|---|---|---|
| oxlint | previous | 1.98.0 | npm 2-day release cooldown |
| Pi / pi-ai host floor (pr-monitor) | 1.4.0 | 1.10.0 | Raising the host floor is a breaking plugin release |
| @opencode/plugin and cli host floor (pr-monitor) | 2.1.4 | 2.5.1 | Same: host floor |
| OMP host floor (pr-monitor) | 18.12.6 | 19.6.1 | Same: host floor |
| TypeBox (pr-monitor) | 1.3.27 | 1.4.9 | Pinned by the host floors above |
| @types/node (pr-monitor, figma-review) | 24.x | 26.x | Types track the Node 22 runtime floor |
| cross-spawn override | 7.1.2 | — | Its consumers pin 7.0.6 |
| tar | 7.x | 8 | Breaks pacote under the OpenCode 2.1.4 floor |
| typescript (landingpage) | 6.0.3 | 7.x | typescript-eslint requires <6.1 |
| css-what via astro → svgo (landingpage) | 7.0.0 | 8.1.0 | svgo requires ^7; 5 moderate advisories, build-time only on our own SVGs |
| Ruby (app-stores-metadata CI) | 4.0 | 4.1 | 4.1 is still a preview |
| CFPropertyList, atomos, colored2, json, rouge | capped | newer | Capped by fastlane 2.243.0's constraints |
| Antigravity | 1.5.2 | 1.5.29 | Decision 2026-12-15: hold at 1.5.2 (option C); the forum request to Google waits on the owner |
| `@modelcontextprotocol/client` override (deepseek-acp) | 2.3.1 | 2.5.0 | Security override over upstream dsh's exact 2.2.0 pin; kept at the version upstream was audited against |
| tar (deepseek-acp) | 7.5.24 | 8 | Upstream dsh requires ^7.5.22; the 3 high findings sit on a path Sesori never reaches |
| @types/node (deepseek-acp) | 22.x | 26.x | Types track the engines floor (Node 22) |

Notes for step 8: AGP 9.5.3 builds through AGP's built-in Kotlin although KGP 2.5.0's table
caps AGP at 9.4.1 (accepted); `desugar_jdk_libs` is published on Google Maven, not Maven
Central, so the mvnrepository link in `client/app/android/app/build.gradle.kts` misleads
version checks. Also for step 8:

- update-dependencies 7.1: name the fully qualified tag each fixture digest tracks
  (`docker.io/library/ubuntu:24.04`, `docker.io/library/debian:13`,
  `registry.fedoraproject.org/fedora:45`, `docker.io/library/archlinux:latest`; record the Fedora tag that passed
  step 4b's qualification, 44 if 4b does not land). 7.2: a fixture moving to a new
  release runs its dispatch qualification on `main` after merge (the linux-signing
  environment only deploys from `main`): two post-merge linux-packaging runs with
  `channel=internal`, increasing version/build numbers and the same Flutter pin, then
  linux-session with the newer as `packaging_run` and the older as
  `previous_packaging_run` (both must carry the new fixture), and it must pass before the next Linux
  release (the publisher needs the new `fedora-<n>-fixture.json`); 6.4: `xcode-27` is a GitHub-hosted label.
- harnesses.md Grok: live checks run on 9router with no xAI account; drop the
  "needs authorized credentials" note.
- harnesses.md Antigravity: the new source (storage.googleapis.com tarballs plus raw
  Windows `.exe`), probe (bare `--version`, `--gemini-dir`), token and auto-update
  variables, the gateway note, and that ACP `authenticate` opens the bridge machine's
  browser.
- Add Muse Code to the skill inventory and reference.
- TypeScript 6+ defaults `types` to `[]`: list `"types": ["node"]` in tsconfig.
- setup-node v7 no longer exports a dummy `NODE_AUTH_TOKEN`; OIDC publishing is unaffected.
- "Latest stable" Ruby ignores `-preview` releases.
- update-dependencies 2.5: generators now write at 80 columns while the repo uses 120;
  commit only generated files with real changes. The verify loop starts with
  `make pub-get` (otherwise no_slop_linter fails with `uri_does_not_exist`); run the
  prefetch loop under `bash -c`, since `set -- $wp` doesn't split words in zsh; add
  `flutter build macos --debug` and `flutter build ios --simulator --debug` to the checks.
- harnesses.md DeepSeek: the producer's Node sha256s are for `.tar.xz` on darwin and
  linux and `.zip` on Windows; `npm pack`/install of an RC under two days old needs
  `--min-release-age=0`. Under `env -i` the asdf dart shim exits 126: use the real
  installed dart path for live checks.
- Hard rule near the top of BOTH update-dependencies and update-backend-runtimes SKILL.md
  (Sesori rule, 2026-12-15): refresh and dependency work never reads credential files
  (`~/.npmrc`, `~/.netrc`, `.env*`, `~/.config/gh/hosts.yml`, token files), not even
  filtered through grep. Only targeted lookups of a known non-sensitive key are allowed,
  such as `npm config get registry` or `npm config get min-release-age`; no bulk config
  output.

## Follow-ups

Step 8 applied the step 8 notes above to `update-dependencies`, `update-backend-runtimes` and its harness
reference (with a Muse Code inventory row and reference section), and recorded the run in
`docs/regression/plugin-setup-and-lifecycle.md`.

- **Antigravity 1.5.29:** held at 1.5.2 (owner decision 2026-12-15, option C) until the owner decides how sign-in
  should work; the forum request to Google waits on the owner. Taking it needs the work listed under Harnesses.
- **Gradle 9.9:** take it once a KGP release lists it (KGP 2.5.0 stops at 9.8.1).
- **Fedora 45 qualification on `main`:** pending. Two internal `linux-packaging` runs plus `linux-session`, as in
  step 4b; it must pass before the next Linux release, otherwise fix or revert to Fedora 44.
- **Auth server `mongodb-memory-server` 12:** not yet merged; sesori_auth_server#139 deferred it under the 7-day
  npm release age (clear from 2026-12-15 12:49 UTC).
- Every other row in Deferrals stays deferred with its blocker as listed.
