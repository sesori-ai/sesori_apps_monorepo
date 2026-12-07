# Runtime refresh, 2026-12-07

Status: completed 2026-12-07. Every step and the one follow-up fix PR are merged; the remaining verification is listed under follow-ups.

Raise every registered harness to its current stable upstream release, following
`.agents/skills/update-backend-runtimes/SKILL.md`. Floors (`minPathVersion` /
`minVersion`) stay unchanged unless the owner approves a raise. This follows the
2026-12-03 refresh (`.plan/completed/runtime-refresh-2026-12-03/PLAN.md`); no earlier
`runtime-refresh-*` plan was still active. Seven harnesses released since then.

## Harnesses

All 11 `knownPlugins` entries in `bridge/app/lib/src/runtime/plugin_registry.dart` are covered.
Release channels were checked on 2026-12-07.

| Harness | Target before | Target after | Floor (unchanged) | Update | Verification |
|---|---|---|---|---|---|
| OpenCode | 2.4.4 | 2.4.5 (`@opencode/cli` npm `latest`, GitHub `v2.4.5`) | PATH 1.14.0; v2 2.0.11 | Step 2 (#3005) | Offline, macOS arm64 |
| Antigravity | 1.5.2 | 1.5.2 (ACP registry) | Exact package/server/ACP 1 pair | None, already newest | — |
| Codex | 0.173.0 | 0.174.0 (`rust-v0.174.0`, npm `latest`) | 0.139.0 | Step 3 (#3004) | Offline plus a local-provider live probe, macOS arm64 |
| GitHub Copilot | 1.0.119 | 1.0.122 (`v1.0.122`, npm `latest`) | 1.0.78 | Step 4 (#3006) | Offline plus a custom-provider live probe, macOS arm64 |
| Cursor | 2026.12.02-8b70b6c | 2026.12.04-3564be9 (`cursor.com/install`) | date 2026.09.23 | Step 5 (#3002) | Offline, macOS arm64 |
| Claude Code | 2.1.335 | 2.1.337 (`v2.1.337`, npm `latest`) | 2.1.221 | Step 6 (#3007) | Offline, macOS arm64 |
| Hermes Agent | 0.23.6 | 0.23.6 (`v0.23.6`) | 0.20.0 | None, already newest | — |
| Pi | 1.8.0 | 1.8.0 (`v1.8.0`, npm `latest`) | 0.99.0 | None, already newest | — |
| Oh My Pi | 19.4.2 | 19.4.8 (`v19.4.8`) | 17.2.13 | Step 7 (#3008) | Offline, macOS arm64 |
| DeepSeek | adapter 0.2.5 (dsh 0.2.2-rc.5) | dsh `next` 0.2.2-rc.5 | 0.1.5 | None, already newest | — |
| Grok Build | 1.0.100 | 1.0.104 (`x.ai/cli/stable`) | 1.0.5 | Step 8 (#3003) | Offline, macOS arm64 |

## Steps

1. Plan, docs-only (#3001).
2. OpenCode 2.4.4 → 2.4.5 (#3005).
3. Codex 0.173.0 → 0.174.0 (#3004).
4. GitHub Copilot 1.0.119 → 1.0.122 (#3006).
5. Cursor 2026.12.02-8b70b6c → 2026.12.04-3564be9 (#3002).
6. Claude Code 2.1.335 → 2.1.337 (#3007).
7. Oh My Pi 19.4.2 → 19.4.8 (#3008).
8. Grok Build 1.0.100 → 1.0.104 (#3003).
9. Retire this plan, add the dated run to the regression doc's intro, and correct the skill and reference (this PR).

Follow-up PR opened by an audit:

- Claude Code: keep a resumed prompt busy past an unfinished-task notice (#3009): fix.

## Findings

### OpenCode 2.4.5

- Six npm tarballs match the npm integrity values and `npm pack`. The GitHub zip digest matches, and the binary is byte-identical. Ripgrep is now built in.
- GitHub `latest` now selects the v2 line (v2.4.5); the legacy `opencode-ai` package stays on v1. The reference and `bridge/AGENTS.md` are corrected.
- The regenerated v2 models changed their headers, an optional `requireSignature`, and a durable tool's `data` (unused). The new `session.tool.durable` event holds restart data only, and the parser skips it. #2998's "Always allow" rule still holds.
- Not applicable: declining a permission now ends the turn as a user stop (the adapter already ends the turn); interrupted steps close as `aborted`; deleting or moving a session rejects its pending permissions and forms; a prompt without a model uses the most recent session's model; a duplicate permission ID answers 409.
- Track only: server plugins answering session forms; the experimental automation-run and push-relay endpoints.

### Codex 0.174.0

- Six digests match `codex-package_SHA256SUMS` and the GitHub digests, and the layout is unchanged. All 19 probe checks pass, including side questions.
- The only new methods are the experimental `account/voiceSettings/read` and `write`. The reference now diffs methods from `protocol/common.rs`, because the generated schema omits experimental methods such as `thread/sample`.
- Declined command approvals are now saved (#64341, #64349). The live order is unchanged; `thread/read` now keeps the declined item, and Sesori's rollout reader ignores the extra record.
- Track only: reasoning summaries are on by default for OpenAI providers (#62903; the notifications Sesori maps are unchanged, the timing needs a real account); an interrupt during turn startup keeps the prompt (#63523); token usage after compaction on resume; idle root threads waking on sub-agent messages.

### GitHub Copilot 1.0.122

- Pin only; 1.0.120 and 1.0.121 were audited too. Six digests: the GitHub digests match `SHA256SUMS.txt` and our own downloads.
- Probe first, resolved as no change. 1.0.121 stopped treating `git branch` and `git tag` as read-only. A live custom-provider probe showed `ls` still runs without asking, while `touch` and `git branch <name>` ask, as `git branch` already did on 1.0.119.
- Track only: an organization's allow-all policy now requires the sandbox; new prompts no longer wait for background sub-agents; SDK additions (host-instruction roles, model-selection resolution, sampling approval, managed sandbox permissions, MCP annotations and icons, extension canvases).

### Cursor 2026.12.04-3564be9

- Four package hashes from our own downloads equal the same-host `.sha256` files. The ACP layer is unchanged: SDK 0.14.1, the same methods, stop reasons, sub-agent events, copy and `acp-sessions` path. The Grok switch only renamed identifiers.
- Track only: a hidden `--token-command` (`CURSOR_TOKEN_COMMAND`) trusted-issuer login; a non-retryable "session advanced elsewhere" error the CLI does not yet throw.

### Claude Code 2.1.337

- Pin only; 2.1.336 was audited too. The archives match `SHASUMS256.txt` and the GitHub digest, and 2.1.337 matches the npm platform package. All four launch shapes answer `initialize`, and the rewind refusal on a compacted fixture is unchanged.
- User-visible, accepted and documented. When auto mode cannot check some actions, the turn now ends as an error: "Auto mode could not check some actions Claude tried, so they did not run: …" (`auto_mode_unchecked`). Those actions did not run before either; only the reporting changed, and the error is honest, so it is left as is. Sesori does not set the opt-out `CLAUDE_CODE_DISABLE_UNCHECKED_ACTIONS_ERROR`.
- Fix, shipped separately as #3009 (pre-existing since at least 2.1.335). On resume with an unfinished background task, the CLI sends a failed task notification and its result before the pending prompt runs. That result settled the user's prompt early. A result from a task notification no longer settles a started prompt whose echo has not appeared. With no prompt pending, a real notice still shows a brief busy state and ends idle, which is honest.
- Helps Sesori: `--allowedTools` with an old tool name or a bare `*` works again (broken since 2.1.333).
- Track only: `/btw` side questions after a Remote Control resume; `org_signin_ended` startup reason.

### Oh My Pi 19.4.8

- Pin only; 19.4.3–19.4.7 were audited too. Eight digests: `SHA256SUMS` matches the GitHub digests and our own downloads.
- From 19.4.7, sessions that were never prompted are hidden from `session/list` and deleted on `session/close`; loading one by ID still works until it is closed. The plugin's own filter stays for PATH installs below 19.4.7.
- Accepted (very low damage): deleting a never-prompted session that OMP does not have open leaves its hidden file on disk.
- Track only: the cleanup fallback can fail with "ACP session load was cancelled" (only at the page limit, before and after); a streamed provider error reply ends with OMP's local HTTP log path; opt-in `mcp.acpServers`, the `--only-mcp`, `--skill` and `--agent-name` flags, and usage reports.

### Grok Build 1.0.104

- Pin only, no managed assets; 1.0.101–1.0.103 were audited. No ACP method was added or removed; `promptCapabilities.image` is still advertised, and `initialize` matches 1.0.100 apart from IDs and the version.
- Track only: `x.ai/session/history_tree/served` (the TUI's rewind tree); `_meta x.ai/throughGuest`, for a session already open in another Grok window (whether `session/load` behaves differently needs credentials).

### Process

- Seven bump PRs ran in parallel and merged `main` in to resolve adjacent rows.
- No live probe used an owner account. Codex and Copilot ran against the local test proxy, under `env -i` in a sandbox that allowed outbound traffic only to loopback.
- One Grok 1.0.100 `--version` check ran outside the sandbox with the real HOME. It read local config and used no credentials. The skill now says every candidate command runs inside the boundary.
- Reference additions: the Grok fake-endpoint `config.toml` keys, Cursor's minified-identifier normalization, the Codex `asdf which dart` and `codex login status` sandbox notes, the macOS `python3` shim's Xcode read access, and a note on the Copilot probe client.

## Follow-ups

- Signed-in lifecycle on the new targets for every bumped harness.
- Platforms other than macOS arm64 for every bumped harness.
- Codex: reasoning-summary timing with a real OpenAI account.
- Claude Code: an `auto_mode_unchecked` turn and the #3009 resume path against a real account.
- Grok Build: `session/load` for a session open in another Grok window.
- Earlier runs' open items stay open: the Cursor PATH Grok-switch setup card, Grok inline images with a real model, and the OMP provider-failure notice and headless credential storage.
