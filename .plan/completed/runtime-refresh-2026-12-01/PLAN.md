# Runtime refresh, 2026-12-01

Status: completed 2026-12-01. Every step is merged; the remaining verification is listed under follow-ups.

Raise every registered harness to its current stable upstream release, following
`.agents/skills/update-backend-runtimes/SKILL.md`. Floors (`minPathVersion` /
`minVersion`) stay unchanged unless the owner approves a raise. This follows the
2026-11-30 refresh (`.plan/completed/runtime-refresh-2026-11-30/PLAN.md`); no earlier
`runtime-refresh-*` plan was still active. Four harnesses released since then.

## Harnesses

All 11 `knownPlugins` entries in `bridge/app/lib/src/runtime/plugin_registry.dart` are covered.
Release channels were checked on 2026-12-01.

| Harness | Target before | Target after | Floor (unchanged) | Update | Verification |
|---|---|---|---|---|---|
| OpenCode | 2.4.3 | 2.4.3 (`@opencode/cli` npm `latest`) | PATH 1.14.0; v2 2.0.11 | None, already newest | — |
| Antigravity | 1.5.2 | 1.5.2 (ACP registry) | Exact package/server/ACP 1 pair | None, already newest | — |
| Codex | 0.172.0 | 0.172.0 (npm `latest`) | 0.139.0 | None, already newest | — |
| GitHub Copilot | 1.0.117 | 1.0.118 (`v1.0.118`, npm `latest`) | 1.0.78 | Step 2 (#2980) | Offline, macOS arm64 |
| Cursor | 2026.11.22-e9042b2 | 2026.12.01-2cce722 (`cursor.com/install`) | date 2026.09.23 | Step 5 (#2981) | Offline, macOS arm64 |
| Claude Code | 2.1.332 | 2.1.333 (`v2.1.333`, npm `latest`) | 2.1.221 | Step 3 (#2982) | Offline, macOS arm64 |
| Hermes Agent | 0.23.5 | 0.23.5 (`v0.23.5`) | 0.20.0 | None, already newest | — |
| Pi | 1.7.0 | 1.7.0 (`v1.7.0`, npm `latest`) | 0.99.0 | None, already newest | — |
| Oh My Pi | 19.4.0 | 19.4.0 (`v19.4.0`) | 17.2.13 | None, already newest | — |
| DeepSeek | adapter 0.2.5 (dsh 0.2.2-rc.5) | dsh `next` 0.2.2-rc.5 | 0.1.5 | None, already newest | — |
| Grok Build | 1.0.92 | 1.0.97 (`x.ai/cli/stable`) | 1.0.5 | Step 4 (#2979) | Offline, macOS arm64 |

## Steps

1. Plan, docs-only (#2978).
2. GitHub Copilot 1.0.117 → 1.0.118 (#2980).
3. Claude Code 2.1.332 → 2.1.333 (#2982).
4. Grok Build 1.0.92 → 1.0.97 (#2979).
5. Cursor 2026.11.22-e9042b2 → 2026.12.01-2cce722 (#2981).
6. Retire this plan, add the dated run to the regression doc's intro, and correct the skill reference (this PR).

## Findings

### GitHub Copilot 1.0.118

- Six digests from the GitHub release asset digests; independent downloads match them and `SHA256SUMS.txt`. Asset set and archive layout unchanged.
- Signed-out ACP answers (`initialize`, session methods, `logout`, an unknown method) are identical to 1.0.117 apart from the version.
- Track only: ACP turns now keep running when the client answers a permission request with an error (Sesori always answers with a result); new sessions honor `customAgents.defaultLocalOnly`; `/logout` stays signed out; resume fixes for a session open in another process and for parallel tool calls; `COPILOT_ALLOW_PROCESS_SPAWN=0`; SDK-only `session.feedback_nudge` and `enableHostHooks`.

### Claude Code 2.1.333

- No managed assets. The probe archive matched `SHASUMS256.txt` and the GitHub digest.
- 2.1.333 stops a launch when `--allowedTools` / `--tools` swallowed what looks like the prompt. Sesori passes `--allowedTools` as several values; every Sesori launch shape (new, resume, catalog probe, rules with spaces, quotes, commas and non-ASCII paths) still starts and answers `initialize`.
- SDK sessions now end background commands once the host is gone and may print `keep_alive` lines. Sesori already sends SIGTERM after closing stdin; a `keep_alive` line becomes `ClaudeUnknownMessage` (one debug log line).
- Track only (internal): control requests `set_host_prompt_open` and `ui_view`, a `ui_audio` system frame, and `hostLineRunsOwn` on some `initialize` commands.
- Every plugin string literal present in 2.1.332 is still present; error, result subtype, stop reason and terminal reason sets are unchanged.

### Grok Build 1.0.97

- Release notes for 1.0.93–1.0.97 and a string diff of the macOS arm64 binaries. Initialize, `session/list` and logged-out `grok models` match 1.0.92 apart from the version.
- `x.ai/toggle_plan_mode` was removed; Sesori never sent it.
- Track only (vendor extensions): an `x.ai/autoAsk` `_meta` key with "needsPerson" on permission requests (Sesori picks options by their standard kind); 1.0.94/1.0.95 permission-prompt frequency changes. (Corrected by the 2026-12-03 run: `x.ai/fs/search` and `x.ai/interjectRelease`, first listed here, were adjacent strings run together in the dump, not methods.)

### Cursor 2026.12.01-2cce722

- Four package hashes from our own downloads equal the same-host `.sha256` files; the old packages still match the old pins.
- No changelog. A module-by-module diff of the `darwin/arm64` bundles found every ACP/RPC method, stop reason, `sessionUpdate` kind, auth copy, `status` copy and the `acp-sessions` path unchanged.
- New: on an interactive, logged-in launch, once a server-side gate opens, the CLI can repoint the user's `~/.local/bin/agent` (and a `cursor-agent` link into Cursor's versions folder) to the unified Grok CLI. It skips `acp`, `--print`, CI, proxies and Windows; Sesori's managed install is unaffected. Review (cubic, #2981) asked whether Sesori could then launch Grok through the Cursor plugin: it cannot. A PATH binary that fails the calendar-version check is reported outdated or unverified, PATH stays authoritative so the managed copy is not used, and start is blocked (`plugin_lifecycle_service.dart` start gate; the bare-name fallback in `cursor_plugin_descriptor.dart` applies only to a ready setup).
- Track only: the ACP login check also tries a key-bound (DPoP) session refresh; the API key is also read from `GROK_BUILD_API_KEY` (wins over `CURSOR_API_KEY`) and from new token files (`--auth-token-file`, `CURSOR_AUTH_TOKEN_FILE`, `CURSOR_API_KEY_FILE`), which Sesori's `CURSOR_API_KEY` shortcut does not see, so such a user falls through to the `status` check; a sub-agent that never started reports its error without an `agentId`.

### Process

- `supervised_e2e (xcode-27)` was cancelled with "The job was not acquired by Runner of type hosted even after multiple attempts" on #2980 and #2981; one rerun each passed.
- The four bump PRs share adjacent regression-doc rows, so the later ones merged `main` in after each earlier merge.

## Follow-ups

- Signed-in lifecycle on the new targets: Copilot (sessions, session options), Claude Code (stream-json, permissions, replay, interrupt, `side_question`, pre-compaction `--resume-session-at` refusal), Grok (new, prompt, replay, model selection, close), Cursor (load, replay, models, modes, sub-agents, DPoP refresh).
- Cursor: probe a PATH `cursor-agent` that the CLI has repointed to the Grok CLI and confirm Sesori shows a blocked setup card. If confirmed, ask the owner whether Sesori should fall back to its managed copy when the PATH binary is not Cursor.
- Platforms other than macOS arm64 for all four.
