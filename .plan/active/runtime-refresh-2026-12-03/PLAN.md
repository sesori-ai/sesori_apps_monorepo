# Runtime refresh, 2026-12-03

Status: active.

Raise every registered harness to its current stable upstream release, following
`.agents/skills/update-backend-runtimes/SKILL.md`. Floors (`minPathVersion` /
`minVersion`) stay unchanged unless the owner approves a raise. This follows the
2026-12-01 refresh (`.plan/completed/runtime-refresh-2026-12-01/PLAN.md`); no earlier
`runtime-refresh-*` plan was still active. Nine harnesses released since then.

## Harnesses

All 11 `knownPlugins` entries in `bridge/app/lib/src/runtime/plugin_registry.dart` are covered.
Release channels were checked on 2026-12-03.

| Harness | Target before | Candidate | Floor (unchanged) | Update |
|---|---|---|---|---|
| OpenCode | 2.4.3 | 2.4.4 (`@opencode/cli` npm `latest`) | PATH 1.14.0; v2 2.0.11 | Step 2 |
| Antigravity | 1.5.2 | 1.5.2 (ACP registry) | Exact package/server/ACP 1 pair | None, already newest |
| Codex | 0.172.0 | 0.173.0 (`rust-v0.173.0`, npm `latest`) | 0.139.0 | Step 3 |
| GitHub Copilot | 1.0.118 | 1.0.119 (`v1.0.119`, npm `latest`) | 1.0.78 | Step 4 |
| Cursor | 2026.12.01-2cce722 | 2026.12.02-8b70b6c (`cursor.com/install`) | date 2026.09.23 | Step 5 |
| Claude Code | 2.1.333 | 2.1.335 (`v2.1.335`, npm `latest`) | 2.1.221 | Step 6 |
| Hermes Agent | 0.23.5 | 0.23.6 (`v0.23.6`) | 0.20.0 | Step 7 |
| Pi | 1.7.0 | 1.8.0 (`v1.8.0`, npm `latest`) | 0.99.0 | Step 8 |
| Oh My Pi | 19.4.0 | 19.4.2 (`v19.4.2`) | 17.2.13 | Step 9 |
| DeepSeek | adapter 0.2.5 (dsh 0.2.2-rc.5) | dsh `next` 0.2.2-rc.5 | 0.1.5 | None, already newest |
| Grok Build | 1.0.97 | 1.0.100 (`x.ai/cli/stable`) | 1.0.5 | Step 10 |

## Steps

1. Plan, docs-only (this PR).
2. OpenCode 2.4.3 → 2.4.4.
3. Codex 0.172.0 → 0.173.0.
4. GitHub Copilot 1.0.118 → 1.0.119.
5. Cursor 2026.12.01-2cce722 → 2026.12.02-8b70b6c.
6. Claude Code 2.1.333 → 2.1.335.
7. Hermes Agent 0.23.5 → 0.23.6.
8. Pi 1.7.0 → 1.8.0.
9. Oh My Pi 19.4.0 → 19.4.2.
10. Grok Build 1.0.97 → 1.0.100.
11. Retire this plan with findings and follow-ups, and add the dated run to the regression doc's intro.

Steps 2–10 touch separate plugin packages and run in parallel; they share only adjacent
rows in `docs/HARNESS_CAPABILITIES.md` and `docs/regression/plugin-setup-and-lifecycle.md`,
so later PRs merge `main` in after each earlier merge. Each step audits every upstream
change between the old and new target, pins managed-asset digests only from upstream
checksum files or GitHub digests, and verifies offline on macOS arm64. Parity work, if a
release enables any, ships as its own PR after its bump merges.
