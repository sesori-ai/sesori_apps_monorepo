# Runtime refresh, 2026-12-03

Status: completed 2026-12-03. Every step and both parity follow-ups are merged; the remaining verification is listed under follow-ups.

Raise every registered harness to its current stable upstream release, following
`.agents/skills/update-backend-runtimes/SKILL.md`. Floors (`minPathVersion` /
`minVersion`) stay unchanged unless the owner approves a raise. This follows the
2026-12-01 refresh (`.plan/completed/runtime-refresh-2026-12-01/PLAN.md`); no earlier
`runtime-refresh-*` plan was still active. Nine harnesses released since then.

## Harnesses

All 11 `knownPlugins` entries in `bridge/app/lib/src/runtime/plugin_registry.dart` are covered.
Release channels were checked on 2026-12-03.

| Harness | Target before | Target after | Floor (unchanged) | Update | Verification |
|---|---|---|---|---|---|
| OpenCode | 2.4.3 | 2.4.4 (`@opencode/cli` npm `latest`) | PATH 1.14.0; v2 2.0.11 | Step 2 (#2992) | Offline, macOS arm64 |
| Antigravity | 1.5.2 | 1.5.2 (ACP registry) | Exact package/server/ACP 1 pair | None, already newest | — |
| Codex | 0.172.0 | 0.173.0 (`rust-v0.173.0`, npm `latest`) | 0.139.0 | Step 3 (#2990) | Offline, macOS arm64 |
| GitHub Copilot | 1.0.118 | 1.0.119 (`v1.0.119`, npm `latest`) | 1.0.78 | Step 4 (#2989) | Offline plus a custom-provider live probe, macOS arm64 |
| Cursor | 2026.12.01-2cce722 | 2026.12.02-8b70b6c (`cursor.com/install`) | date 2026.09.23 | Step 5 (#2993) | Offline, macOS arm64 |
| Claude Code | 2.1.333 | 2.1.335 (`v2.1.335`, npm `latest`) | 2.1.221 | Step 6 (#2994) | Offline, macOS arm64 |
| Hermes Agent | 0.23.5 | 0.23.6 (`v0.23.6`) | 0.20.0 | Step 7 (#2996) | Offline, macOS arm64 |
| Pi | 1.7.0 | 1.8.0 (`v1.8.0`, npm `latest`) | 0.99.0 | Step 8 (#2988) | Offline, macOS arm64 |
| Oh My Pi | 19.4.0 | 19.4.2 (`v19.4.2`) | 17.2.13 | Step 9 (#2995) | Offline, macOS arm64 |
| DeepSeek | adapter 0.2.5 (dsh 0.2.2-rc.5) | dsh `next` 0.2.2-rc.5 | 0.1.5 | None, already newest | — |
| Grok Build | 1.0.97 | 1.0.100 (`x.ai/cli/stable`) | 1.0.5 | Step 10 (#2991) | Offline plus a loopback fake-endpoint probe, macOS arm64 |

## Steps

1. Plan, docs-only (#2987).
2. OpenCode 2.4.3 → 2.4.4 (#2992).
3. Codex 0.172.0 → 0.173.0 (#2990).
4. GitHub Copilot 1.0.118 → 1.0.119 (#2989).
5. Cursor 2026.12.01-2cce722 → 2026.12.02-8b70b6c (#2993).
6. Claude Code 2.1.333 → 2.1.335 (#2994).
7. Hermes Agent 0.23.5 → 0.23.6 (#2996).
8. Pi 1.7.0 → 1.8.0 (#2988).
9. Oh My Pi 19.4.0 → 19.4.2 (#2995).
10. Grok Build 1.0.97 → 1.0.100 (#2991).
11. Retire this plan, add the dated run to the regression doc's intro, and correct the skill and reference (this PR).

Follow-up PRs opened by the audits after their bumps merged:

- Grok Build inline images (#2997): parity.
- OpenCode v2 "Always allow" only when the request can be saved (#2998): fix.

## Findings

### OpenCode 2.4.4

- Six npm tarballs match the npm integrity values and `npm pack`. The GitHub zip digest matches, and the binary is byte-identical. The regenerated v2 models changed only their headers, and the event schemas are identical.
- Not applicable: prompt, command, shell and skill no longer unarchive a session OpenCode archived (Sesori keeps its own archive state). OpenCode runs four database migrations in its own store, and Sesori's database is untouched. Also not applicable: token counts follow the context size, `outputPath` is renamed `fullOutputPath`, and there is a `session.http.request` hook.
- Fix, shipped separately as #2998: the v2 adapter offered "Always allow" on every permission request. OpenCode treats "always" as "once" when the request has no `save` patterns, and Desktop hides the button then. The button now shows only when `save` is non-empty. v1 has no equivalent field, so it is left unchanged and documented, because v1 is being retired.
- Track only: Code Mode answers 409 for closed sessions; the experimental `permission.save` managed policy and `metadata.required`; the Blob and `machine.update` endpoints.

### Codex 0.173.0

- Six digests match `codex-package_SHA256SUMS` and the GitHub digests, and the layout is unchanged. The app-server method surface is unchanged, and all 16 probe checks pass, including side questions.
- Track only: resume replays pending approvals in a background task after it responds (#62609). Paginated threads drop completed MCP tool results from memory and reload them on resume (#62641).

### GitHub Copilot 1.0.119

- Six digests: the GitHub digests match `SHA256SUMS.txt` and an independent download.
- Probe first, resolved as no change. The TUI auto-approves shell commands marked `readOnly: true`, and the SDK docs suggested that ACP hosts might now be asked about read-only commands. A live ACP probe in offline custom-provider mode, pointed at the local test proxy, ran `ls` without `session/request_permission` on both 1.0.118 and 1.0.119. A `touch` control still asked. The capability row stands.
- Not applicable: ACP reports the current mode before control updates (Sesori drops `current_mode_update`).
- Track only: ACP honors `--max-ai-credits`; an opt-in change-session-directory tool; a session resumes when a background agent fails; the SDK's experimental `executionWorkingDirectory`, `mcp3pEnabled`, third-party MCP policy query, discovered-model list, loaded-skills snapshot and workflow arguments.

### Cursor 2026.12.02-8b70b6c

- Four package hashes from our own downloads equal the same-host `.sha256` files. Of 942 bundle modules (937 before), 99 changed. The ACP layer is unchanged: SDK 0.14.1, the same methods, stop reasons, copy and `acp-sessions` path.
- The switch to the Grok CLI moved from `agent-host-switch/background-switch.ts` to `commands/update.ts`, with the same gates and no notice after switching. The `docs/HARNESS_CAPABILITIES.md` caveat is reworded to match.
- Track only: a message for an expired trusted-issuer token (API-key login, which Sesori does not use); reconnect replays tool calls that already ran; `smart_mode_approval` and `skip_approval` exec fields.

### Claude Code 2.1.335

- Pin only; 2.1.334 was audited too. The archive matches `SHASUMS256.txt`, the GitHub digest and the npm platform package.
- `--help` is identical. All four Sesori launch shapes answer `initialize`, and the string literal, result subtype and error sets are unchanged.
- The pre-compaction `--resume-session-at` refusal was verified offline on a fixture transcript, so the check no longer needs the proxy.
- Not applicable: plugins load on a headless first start (Sesori passes `--plugin-dir`); the `resume_target_not_found` startup reason (same text); `consumer_terms_*` reasons; auto-compaction at about 400K on 1M-context models; the Interrupt hook; null-uuid and `-p --resume` title fixes. A small side benefit: a running command keeps its result on SIGTERM.
- Track only: `menuDescription` and `descriptionEnding` on `initialize` commands (undocumented; would allow a shorter command list); SDK `duration_ms` on shell task notifications; `utilization_precise` on rate-limit info.

### Hermes Agent 0.23.6

- Recommended fix, made in #2996: three new failure copies, copied verbatim from `agent/turn_failure_copy.py`, now show as error notices: a rejected reasoning level, a region-blocked request, and a saved sign-in that can no longer be renewed (Qwen OAuth).
- Not applicable: the ACP adapter's modules moved; `/model` drops the large-model notice; the wording of the patch tool's start preview. Replay now marks a paraphrased compaction summary as a summary, which is an improvement. The messaging-platform, memory-provider, cron and `/mute` changes are outside ACP.

### Pi 1.8.0

- Six digests: `SHA256SUMS` matches the GitHub digests and our own downloads, and the layout is unchanged. The RPC, event, main and agent packages are byte-identical, and the stop reasons and matched copy are unchanged.
- Checked, no change: `/new`, `/fork` and `/clone` from a file-opened session go to the cwd's default directory (Sesori uses `--fork`). The session directory is created lazily (the reader treats a missing one as empty). Concurrent idle prompts are now queued (Sesori steers).
- Track only: `pi.appendUsage()` (Sesori shows no Pi usage); more auto-retried provider errors and request-size compaction (existing events); the bundled `/mcp` extension with MCP 2026-07-28 and its `mcp.json` schema.

### Oh My Pi 19.4.2

- Pin only; 19.4.1 was audited too. Eight digests: `SHA256SUMS` matches the GitHub digests and our own downloads.
- User-visible, accepted and documented in both docs. When a provider request fails over HTTP, OMP streams the error text as a reply, then fails `session/prompt` with -32603 "Internal error: Provider request failed". 19.4.0 ended the turn normally. Sesori now ends the turn as failed and shows a red notice under the reply. That is honest, so it is left as is.
- Refusal detection changed upstream, and refusals still end normally.
- Probe first, then track: 19.4.1 encrypts stored credentials in the OS vault when it can do so without a prompt. A headless bridge falls back to the old storage.
- Track only:
  - tool calls carry `_meta.intent` (a parity candidate)
  - `--session-id` accepts caller UUIDs
  - Windows Authenticode and `SHA256SUMS.txt.p7s`
  - MCP form elicitation over ACP
  - parallel tool calls
  - a busy session queues prompts
  - background task progress routing
  - thinking-loop recovery
  - `images.autoResize` renamed
  - 56 commands instead of 55 (`/sampling` added, `/slow` status removed)

### Grok Build 1.0.100

- Pin only, no managed assets; 1.0.98–1.0.100 were audited. No ACP or `x.ai/` method was added or removed, and every changelog item is outside Sesori's ACP seam.
- Parity, shipped as #2997. Grok has advertised `promptCapabilities.image: true` since 1.0.92 or earlier, but the plugin still declined inline images, based on a stale note about 1.0.30. A probe against a loopback fake OpenAI-compatible endpoint confirmed that on 1.0.30 and 1.0.100 an image block reaches the model as an `image_url` data URL with its exact bytes, and `session/load` replays it. Every harness now takes inline images.
- Correction: the 2026-12-01 plan's track-only `x.ai/fs/search` and `x.ai/interjectRelease` were adjacent strings run together in the dump. That plan is corrected, and the reference now says to read new names in context.
- Track only: a "Grok Build 2.0" installer that creates a `cursor-agent` command when that name is free; the alpha channel at 1.0.103; new `session/load` failure kinds (`daemon_busy`, `held_by_other_process`, `checkpoint_corrupt`, and others).

### Process

- Nine bump PRs ran in parallel. They share adjacent regression-doc and capability rows, so the later ones merged `main` in after each earlier merge.
- No live probe used an owner account. Copilot ran in offline custom-provider mode against the local test proxy, and Grok ran against a loopback fake endpoint. Both ran under `env -i` in a sandbox that allowed outbound traffic only to loopback.
- A sandbox rule allowing `local ip "localhost:*"` turned out to let every outbound connection through. The skill now says to allow only `remote ip "localhost:*"` and to confirm with an external request that fails.

## Follow-ups

- Signed-in lifecycle on the new targets for every bumped harness.
- Platforms other than macOS arm64 for every bumped harness.
- Cursor: probe a PATH `cursor-agent` that was repointed to the Grok CLI, now possibly also created by Grok Build 2.0's installer, and confirm Sesori shows a blocked setup card.
- Grok Build: inline images with a real xAI model, and on 1.0.5–1.0.29.
- Oh My Pi: a friendlier notice for provider failures, built from the error's provider, model and status; check credential storage in the OS vault on a headless bridge.
