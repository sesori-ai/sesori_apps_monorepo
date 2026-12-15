# Runtime and dependency refresh, 2026-12-15

Status: active.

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
| Antigravity | 1.5.2 | 1.5.29 (ACP registry `antigravity-acp`, 2026-12-11) | Exact package/server pair | Step 6 | Pending |
| Codex | 0.177.4 | 0.177.4 (`rust-v0.177.4`, npm) | 0.139.0 | None, already newest | — |
| GitHub Copilot | 1.0.126 | 1.0.126 (`v1.0.126`, npm) | 1.0.78 | None, already newest | — |
| Cursor | 2026.12.10-bbb5732 | — | date 2026.09.23 | Excluded: pinned while the owner decides on workspace trust | — |
| Claude Code | 2.1.347 | 2.1.347 (npm `latest`) | 2.1.221 | Done in #3353 | — |
| Hermes Agent | 1.0.4 | 1.0.4 (`v1.0.4`) | 0.20.0 | None, already newest | — |
| Pi | 1.10.0 | 1.10.0 (`v1.10.0`, npm) | 0.99.0 | None, already newest | — |
| Oh My Pi | 19.6.1 | 19.6.1 (`v19.6.1`) | 17.2.13 | None, already newest | — |
| DeepSeek | adapter 0.3.0 (dsh 0.2.2-rc.5) | dsh `next` 0.3.0-rc.2 | 0.1.5 | Adapter release, then step 7 | Pending |
| Grok Build | 1.0.104 | 1.0.112 (`x.ai/cli/stable`) | 1.0.5 | Step 5 | Pending |
| Muse Code | 1.4.28 | 1.4.28 (ACP registry `muse-code`) | 1.4.28 | None, already newest | — |

Antigravity 1.5.29 changes its distribution: the registry now points at
`antigravity-cli` tarballs on `storage.googleapis.com` (command `./antigravity acp
--process-per-session`) instead of the `agy-acp-server-*.zip` archives on
`dl.google.com`. Step 6 treats this as a compatibility change, not a pin edit.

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
2. Flutter 3.50.3 and Dart dependencies (shared, bridge, client) with codegen, SwiftPM and Fastlane.
3. Android toolchain: no PR. Checked 2026-12-15, everything is already the latest stable
   (AGP 9.5.3, KGP 2.5.0, google-services 4.6.0, Crashlytics 3.0.8, app-side deps); the
   CI JDK stays 25. The step number is kept so the other titles stay stable.
4. GitHub Actions, CI toolchains, Docker images, Node and pinned script tools.
5. Grok Build 1.0.104 → 1.0.112.
6. Antigravity 1.5.2 → 1.5.29, including the new archive layout.
7. DeepSeek: pin the `sesori-deepseek-acp` release that embeds dsh 0.3.0-rc.2.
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
| Gradle wrapper | 9.8.2 | 9.9.4 | KGP 2.5.0 supports Gradle only up to 9.8.1; take 9.9 once a KGP release lists it |

Notes for step 8: AGP 9.5.3 builds through AGP's built-in Kotlin although KGP 2.5.0's table
caps AGP at 9.4.1 (accepted); `desugar_jdk_libs` is published on Google Maven, not Maven
Central, so the mvnrepository link in `client/app/android/app/build.gradle.kts` misleads
version checks.

## Follow-ups

Filled in at retirement.
