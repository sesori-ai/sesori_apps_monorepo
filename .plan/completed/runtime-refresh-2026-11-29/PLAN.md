# Runtime refresh, 2026-11-29

Status: completed 2026-11-29. Every step is merged; the remaining verification is listed under follow-ups.

Raise every registered harness to its current stable upstream release, following
`.agents/skills/update-backend-runtimes/SKILL.md`. Floors (`minPathVersion` /
`minVersion`) stay unchanged unless the owner approves a raise. This follows the
2026-11-28 refresh (`.plan/completed/runtime-refresh-2026-11-28/PLAN.md`); no earlier
`runtime-refresh-*` plan was still active. One harness released since then.

## Harnesses

All 11 `knownPlugins` entries in `bridge/app/lib/src/runtime/plugin_registry.dart` are covered.
Release channels were checked on 2026-11-29.

| Harness | Target before | Candidate | Floor (unchanged) | Update | Verification |
|---|---|---|---|---|---|
| OpenCode | 2.4.2 | 2.4.2 (`@opencode/cli` npm `latest`) | PATH 1.14.0; v2 2.0.11 | None, already newest | — |
| Antigravity | 1.5.2 | 1.5.2 (ACP registry) | Exact package/server/ACP 1 pair | None, already newest | — |
| Codex | 0.172.0 | 0.172.0 (npm `latest`) | 0.139.0 | None, already newest | — |
| GitHub Copilot | 1.0.117 | 1.0.117 (npm `latest`) | 1.0.78 | None, already newest | — |
| Cursor | 2026.11.22-e9042b2 | 2026.11.22-e9042b2 (`cursor.com/install`) | date 2026.09.23 | None, already newest | — |
| Claude Code | 2.1.332 | 2.1.332 (`v2.1.332`, npm `latest`) | 2.1.221 | None, already newest | — |
| Hermes Agent | 0.23.5 | 0.23.5 (`v0.23.5`) | 0.20.0 | None, already newest | — |
| Pi | 1.7.0 | 1.7.0 (`v1.7.0`, npm `latest`) | 0.99.0 | None, already newest | — |
| Oh My Pi | 19.2.1 | 19.3.0 (`v19.3.0` `828ffec8`, stable); eight bare executables match `SHA256SUMS.txt`, GitHub digests and independent downloads | 17.2.13 | Step 2 (#2969) | Production managed install on macOS arm64, `omp/19.3.0`; network-denied, credential-free ACP probes (initialize, `session/new`, untitled empty listing, `/session delete` listing, removed-model restore `-32603`, `models --json`, `--plugin-dir` skill) identical to 19.2.1 |
| DeepSeek | adapter 0.2.5 (dsh 0.2.2-rc.5) | dsh `next` 0.2.2-rc.5 | 0.1.5 | None, already newest | — |
| Grok Build | 1.0.92 | 1.0.92 (`x.ai/cli/stable`) | 1.0.5 | None, already newest | — |

## Steps

1. Plan, docs-only (#2968).
2. Oh My Pi 19.2.1 → 19.3.0 (#2969).
3. Retire this plan and add the dated run to the regression doc's intro (this PR).

No code fix was needed and no parity work came out of this run.

## Findings

### Oh My Pi 19.3.0

- `Could not restore model <provider/id>` still holds verbatim (moved into its own
  `SessionModelRestoreError` source file); ACP still reopens stored sessions without model fallback.
- Upstream dropped the `tangent-notice` harness tag; a finished side agent is now a
  `<system-notice>`, which the filter already drops. `tangent-notice` stays in the filter for older
  sessions and PATH installs; only comments changed.
- ACP `session/new`, load, resume, fork and model selection now wait for the model catalog's
  background refresh: about +0.7 s offline (1.7 s against 1.0 s). Probe first.
- OMP no longer reads other agents' user-level config (Claude Code, Codex, Cursor and others), only
  their project-level config. Opted-in users get a one-time migration offer only in an interactive
  `omp` launch, not over ACP, so their Sesori OMP sessions lack that config until they accept it.
  Recorded in the regression row. Track only.
- Track only: Windows daemon breaks away from job objects (upstream #20722; Sesori already starts
  `omp` outside its job); only the owning process reaps a session's leftover `&` processes;
  `/fast` and `/computer` now toggle and `/ultrafast` is new (passed through unchanged).

## Follow-ups

- Authenticated OMP lifecycle on 19.3.0, including the catalog-refresh latency with a real account,
  the leftover-process reminder and service adoption, the live intent-tracing title, the live
  daemon tree-stop, the busy-window probes and a live `ask` form.
- Platforms other than macOS arm64, including Windows ARM64 and the new Windows job breakaway.
