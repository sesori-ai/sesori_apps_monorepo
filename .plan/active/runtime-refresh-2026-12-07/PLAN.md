# Runtime refresh, 2026-12-07

Status: active.

Raise every registered harness to its current stable upstream release, following
`.agents/skills/update-backend-runtimes/SKILL.md`. Floors (`minPathVersion` /
`minVersion`) stay unchanged unless the owner approves a raise. This follows the
2026-12-03 refresh (`.plan/completed/runtime-refresh-2026-12-03/PLAN.md`); no earlier
`runtime-refresh-*` plan is still active. Seven harnesses released since then.

## Harnesses

All 11 `knownPlugins` entries in `bridge/app/lib/src/runtime/plugin_registry.dart` are covered.
Release channels were checked on 2026-12-07.

| Harness | Target before | Candidate | Floor (unchanged) | Update | Verification |
|---|---|---|---|---|---|
| OpenCode | 2.4.4 | 2.4.5 (`@opencode/cli` npm `latest`, GitHub `v2.4.5`) | PATH 1.14.0; v2 2.0.11 | Step 2 | Pending |
| Antigravity | 1.5.2 | 1.5.2 (ACP registry) | Exact package/server/ACP 1 pair | None, already newest | — |
| Codex | 0.173.0 | 0.174.0 (`rust-v0.174.0`, npm `latest`) | 0.139.0 | Step 3 | Pending |
| GitHub Copilot | 1.0.119 | 1.0.122 (`v1.0.122`, npm `latest`) | 1.0.78 | Step 4 | Pending |
| Cursor | 2026.12.02-8b70b6c | 2026.12.04-3564be9 (`cursor.com/install`) | date 2026.09.23 | Step 5 | Pending |
| Claude Code | 2.1.335 | 2.1.337 (`v2.1.337`, npm `latest`) | 2.1.221 | Step 6 | Pending |
| Hermes Agent | 0.23.6 | 0.23.6 (`v0.23.6`) | 0.20.0 | None, already newest | — |
| Pi | 1.8.0 | 1.8.0 (`v1.8.0`, npm `latest`) | 0.99.0 | None, already newest | — |
| Oh My Pi | 19.4.2 | 19.4.8 (`v19.4.8`) | 17.2.13 | Step 7 | Pending |
| DeepSeek | adapter 0.2.5 (dsh 0.2.2-rc.5) | dsh `next` 0.2.2-rc.5 | 0.1.5 | None, already newest | — |
| Grok Build | 1.0.100 | 1.0.104 (`x.ai/cli/stable`) | 1.0.5 | Step 8 | Pending |

## Steps

1. Plan, docs-only.
2. OpenCode 2.4.4 → 2.4.5, with v2 model and event regeneration.
3. Codex 0.173.0 → 0.174.0.
4. GitHub Copilot 1.0.119 → 1.0.122.
5. Cursor 2026.12.02-8b70b6c → 2026.12.04-3564be9.
6. Claude Code 2.1.335 → 2.1.337.
7. Oh My Pi 19.4.2 → 19.4.8.
8. Grok Build 1.0.100 → 1.0.104.
9. Retire this plan, add the dated run to the regression doc's intro, and correct the skill and reference.

Steps 2–8 touch separate plugin packages and run in parallel. Each also edits its
own rows in `docs/HARNESS_CAPABILITIES.md` and
`docs/regression/plugin-setup-and-lifecycle.md`; later PRs merge `main` to resolve
adjacent-row conflicts. Parity work found by an audit ships as its own PR after
its bump merges. Experimental or internal upstream APIs are tracked here, not built.

## Findings

Filled in as each audit reports.

## Follow-ups

Filled in at retirement.
