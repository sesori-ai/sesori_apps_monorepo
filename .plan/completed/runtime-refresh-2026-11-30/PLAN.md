# Runtime refresh, 2026-11-30

Status: completed 2026-11-30. Every step is merged; the remaining verification is listed under follow-ups.

Raise every registered harness to its current stable upstream release, following
`.agents/skills/update-backend-runtimes/SKILL.md`. Floors (`minPathVersion` /
`minVersion`) stay unchanged unless the owner approves a raise. This follows the
2026-11-29 refresh (`.plan/completed/runtime-refresh-2026-11-29/PLAN.md`); no earlier
`runtime-refresh-*` plan was still active. Two harnesses released since then.

## Harnesses

All 11 `knownPlugins` entries in `bridge/app/lib/src/runtime/plugin_registry.dart` are covered.
Release channels were checked on 2026-11-30.

| Harness | Target before | Candidate | Floor (unchanged) | Update | Verification |
|---|---|---|---|---|---|
| OpenCode | 2.4.2 | 2.4.3 (`@opencode/cli` npm `latest`, `v2.4.3` `4e517ca4`); six npm platform tarballs match npm integrity and a second independent download; the GitHub darwin-arm64 asset matches its digest and holds the same binary | PATH 1.14.0; v2 2.0.11 | Step 2 (#2972) | Production managed install on macOS arm64, `opencode v2.4.3`; sandboxed loopback-only serve probe: authenticated `/api/info`, `401` without or with a wrong password, `server.connected` first, agent/model/provider/command/skill lists decode through regenerated v2 models |
| Antigravity | 1.5.2 | 1.5.2 (ACP registry) | Exact package/server/ACP 1 pair | None, already newest | — |
| Codex | 0.172.0 | 0.172.0 (npm `latest`) | 0.139.0 | None, already newest | — |
| GitHub Copilot | 1.0.117 | 1.0.117 (npm `latest`) | 1.0.78 | None, already newest | — |
| Cursor | 2026.11.22-e9042b2 | 2026.11.22-e9042b2 (`cursor.com/install`) | date 2026.09.23 | None, already newest | — |
| Claude Code | 2.1.332 | 2.1.332 (`v2.1.332`, npm `latest`) | 2.1.221 | None, already newest | — |
| Hermes Agent | 0.23.5 | 0.23.5 (`v0.23.5`) | 0.20.0 | None, already newest | — |
| Pi | 1.7.0 | 1.7.0 (`v1.7.0`, npm `latest`) | 0.99.0 | None, already newest | — |
| Oh My Pi | 19.3.0 | 19.4.0 (`v19.4.0` `b28a3d93`, stable); eight bare executables match `SHA256SUMS.txt`, GitHub digests and independent downloads | 17.2.13 | Step 3 (#2973) | Production managed install on macOS arm64, `omp/19.4.0`; network-denied, credential-free ACP probes (initialize, steering, `session/new` options, `models --json`, `--plugin-dir` skill, untitled empty listing, no replacement after delete, Sesori MCP served without a daemon) identical to 19.3.0 |
| DeepSeek | adapter 0.2.5 (dsh 0.2.2-rc.5) | dsh `next` 0.2.2-rc.5 | 0.1.5 | None, already newest | — |
| Grok Build | 1.0.92 | 1.0.92 (`x.ai/cli/stable`) | 1.0.5 | None, already newest | — |

## Steps

1. Plan, docs-only (#2971).
2. OpenCode 2.4.2 → 2.4.3 (#2972).
3. Oh My Pi 19.3.0 → 19.4.0 (#2973).
4. Retire this plan and add the dated run to the regression doc's intro (this PR).

No code fix was needed and no parity work came out of this run.

## Findings

### OpenCode 2.4.3

- Native database migration `20261123115523_space` adds a `space` table on first launch (additive,
  one-way). Recorded in the docs.
- A git folder with no commits now gets its own directory-based project instead of the shared
  `global` project (#67144), so it shows as its own project in Sesori. Small user-visible change; no
  Sesori code needed.
- Not applicable: `server.connected` gains `data.stream`; space events go only to space-subscribed
  streams; `session.shell` can return 503 (not called); new `realtime`/`embedding`/`transcription`
  model types (`/api/model` still lists chat models only); new optional `supportsSystemUpdates`
  model field; in-turn queued/steered prompt refactor; gzip provider request bodies.
- Matched upstream strings and the prompt, message, interrupt, permission and form shapes are
  unchanged.
- Track only (experimental upstream): Code Mode `agent()`/`llm()`, machine workers, the browser
  tunnel, spaces.
- New upstream conveniences with no Sesori counterpart, tracked here only: OpenCode Desktop
  automations view, richer push notifications, per-version MCP skill approval (versioned skills
  default to "ask"), `name` frontmatter for markdown agents, plugin tools calling other tools.

### Oh My Pi 19.4.0

- ACP no longer reaps `cmd &` background processes or sends the leftover-process reminder turn
  (3 model requests against 4 on 19.3.0). Such processes stay children of `omp`, so Sesori's stop
  still ends them; named services still survive under the daemon. Track only; docs and the skill
  reference updated.
- In ACP, sub-agents can no longer start their own sub-agents (`task.maxRecursionDepth` 2 → 1).
  User-visible upstream change, recorded in the regression row. Track only.
- A turn cut off by SIGTERM now saves "Previous OMP process exited before completing the turn."
  instead of "Interrupted by user"; `session/load` replays neither, so Sesori shows nothing
  different. Track only.
- Not applicable: boolean `ask` fields (shared elicitation mapper already handles them, checked from
  source only); new `<system-notice id="mcp-instructions">` block (already hidden by the tag rule);
  skill template moved from Handlebars to Jinja with identical rendered text; terminal exit codes
  (Sesori doesn't enable ACP terminals).
- 19.3.0 findings rechecked: `Could not restore model <provider/id>` unchanged verbatim from both
  load and resume; catalog-refresh latency unchanged; foreign-config code only refactored.
- Doc correction: `omp acp` mid-turn does not exit when its stdin closes (still running 20 s later
  on both 19.3.0 and 19.4.0); `docs/HARNESS_CAPABILITIES.md` is qualified. Only matters for the
  Windows bridge-crash case.

## Follow-ups

- Authenticated OpenCode 2.4.3 lifecycle: plugin SSE lifecycle, provider turns, live sub-agent
  report, history/write parity, native reconnect, upgrade from v1.
- Authenticated OMP 19.4.0 lifecycle, including a live `ask` round trip, a live daemon stop through
  Sesori's stop path, and the catalog-refresh latency with a real account.
- Platforms other than macOS arm64, including Windows ARM64.
