# Plugin Setup And Lifecycle

## Capability

How the bridge discovers, gates, starts, suspends, and reports each registered coding
harness: setup inspection, eligibility, runtime resolution, demand-driven activation and
idle suspension, the management snapshot, and lifecycle commands.

MCP server OAuth is distinct from coding-harness account authentication. Server
management uses an already available runtime and declared native capability;
inventory does not implicitly activate a session or write configuration. Native
authentication leases its exact runtime generation through settlement. Shutdown
settles bridge waiters and releases local ownership without claiming cancellation
or deleting credentials when the native API cannot cancel. Forgetting has its
own declared effect scope and does not remove server definitions or prove that a
resident connection has disconnected. Provider/MCP browser ownership is shared
without cross-owner cancellation; exercise both start orders in the
[MCP regression matrix](mcp-management.md#regression-levels).

## Runtime Target Coverage

Targets audited on **2026-11-12**, covering all eleven registered harnesses; all eleven moved
(DeepSeek with its owned adapter release `0.2.2`; since moved to `0.3.2`, see its row). Managed assets were independently downloaded and
hashed: OpenCode 6, Antigravity 6, Codex 6, Copilot 6, Cursor 4, Pi 6, OMP 8 and DeepSeek 6. npm integrity, GitHub digests,
available checksum lists and the Antigravity registry's published archive hashes agree. Cursor
hashes are locally computed, not publisher attestations. Direct-CLI targets (Claude, Hermes, Grok)
are recommendation metadata, not forced upgrades. Compatible PATH binaries remain authoritative.
Independent minimums are unchanged; Antigravity retains its exact-version policy rather than an
independent floor. On 2026-11-12 the production managed install (digest sentinel) passed on macOS
arm64 for all eight managed harnesses; it had network and normal file reads. The native probes
below ran with network denied, home reads denied and no credentials. Later runs raised Antigravity
on 2026-11-16 (`runtime-refresh-2026-11`), Hermes on 2026-11-17 (`runtime-refresh-2026-11-17`), and
OpenCode, Codex, Copilot, Cursor, Claude Code, OMP, Grok and DeepSeek on 2026-11-18
(`runtime-refresh-2026-11-18`), Cursor, Claude Code and OMP on 2026-11-19 (`runtime-refresh-2026-11-19`),
Codex, Claude Code, Hermes, Pi, OMP and Grok on 2026-11-20 (`runtime-refresh-2026-11-20`),
Antigravity and OMP on 2026-11-21 (`runtime-refresh-2026-11-21`),
OpenCode, Cursor and OMP on 2026-11-23 (`runtime-refresh-2026-11-23`),
Codex, GitHub Copilot, Claude Code and Hermes on 2026-11-24 (`runtime-refresh-2026-11-24`),
Claude Code, Pi and OMP on 2026-11-25 (`runtime-refresh-2026-11-25`),
OpenCode, GitHub Copilot and OMP on 2026-11-26 (`runtime-refresh-2026-11-26`),
GitHub Copilot, Hermes Agent and Pi on 2026-11-28 (`runtime-refresh-2026-11-28`),
OMP on 2026-11-29 (`runtime-refresh-2026-11-29`),
OpenCode and OMP on 2026-11-30 (`runtime-refresh-2026-11-30`),
GitHub Copilot, Claude Code, Grok Build and Cursor on 2026-12-01
(`runtime-refresh-2026-12-01`),
OpenCode, Codex, GitHub Copilot, Cursor, Claude Code, Hermes Agent, Pi, OMP and
Grok Build on 2026-12-03 (`runtime-refresh-2026-12-03`),
OpenCode, Codex, GitHub Copilot, Cursor, Claude Code, OMP and Grok Build on
2026-12-07 (`runtime-refresh-2026-12-07`),
GitHub Copilot on 2026-12-09 (`runtime-refresh-2026-12-09`),
OpenCode, Pi and OMP on 2026-12-10 (`harness-pins-2026-12-10`),
OMP and Hermes Agent on 2026-12-11 (`bump-omp-hermes`),
Codex and Pi on 2026-12-12 (`pin-codex-0177-3-pi-1-10`),
Grok Build and DeepSeek on 2026-12-15 (`runtime-refresh-2026-12-15`),
and OpenCode on 2026-12-31 (`opencode-2.7.0`); each of those rows records its own run's evidence and probe conditions.

| Harness | Target | Minimum / exact policy | Current-target native evidence and outstanding coverage |
|---|---|---|---|
| OpenCode | `2.7.0` | PATH `1.14.0`; v2 `2.0.11` | Six archive hashes (npm sha512 integrity matches) and layouts (`package/bin/opencode[.exe]`) verified on 2026-12-31. v2 models regenerated against `v2.7.0` (`0bca64a0`): the only change since `2.6.6` is the additive optional `supportsToolUpdates` on model compatibility. The SSE manifest needed no change (upstream only dropped its `env-secret` events, which the bridge never read). The texts the bridge matches are unchanged ("The user declined this tool call"). Sub-agent reports no longer list running background work or say `state="running"`, since `subagent_join` is always on. Live on 2026-12-31 through a sandbox bridge (`env -i`, isolated HOME, no internet) with a scripted model, `2.6.6` against `2.7.0`: the same transcript for a plain chat, shell steps (finished, failed, JSON, long, silent, missing file, declined, approved) and file edits (approved, declined), and the same rows after a bridge restart. The bridge also downloaded and installed `2.7.0` itself from npm, then ran a plain chat, an allowed and a refused command, and a restart on it. Not run on this bump: a real model provider, native Windows and Linux, web fetching through Code Mode and its `opencode_api` permission, a live sub-agent report, upgrade from v1. Earlier evidence (`2.6.6`): Six archive hashes (npm sha512 integrity matches an independent registry download) and layouts (`package/bin/opencode[.exe]`) verified on 2026-12-22; the macOS arm64 binary is byte-identical to the one in the GitHub release's `opencode-darwin-arm64.zip`, whose GitHub digest matches. v2 models regenerated against `v2.6.6` (`bd15a6c2`): additive optional fields only since `2.5.1` (`credentialID` on assistant and compaction messages, `Model.Info.realtime`, model `defaultVariant`, OAuth attempt `notice`, integration `experimental.status`), and no schema change since `2.6.1`; the SSE manifest needed no change (`session-event.ts` only adds `credentialID` to step and compaction payloads, which the bridge ignores; `permission.ts`, `form.ts`, `question.ts`, `project.ts`, `server-event.ts` unchanged; the sub-agent report envelope is unchanged unless the experimental `subagent_join` flag is on). Live on 2026-12-22 under `env -i` with an isolated HOME, a `sandbox-exec` profile that denied the real home and allowed only localhost network, and the local proxy model, driven through the plugin's own `OpenCodeV2Api`, `SseConnection` and `V2EventParser`: `serve` with a password, agent/model/default-model/provider/command/skill/project catalog decode, `POST /api/session`, `POST /api/session/{id}/prompt`, and message-history decode. From `2.6.4` the server gzips `/api/event` for clients that accept it, which Dart's HTTP client does by default: the stream was `content-encoding: gzip`, and 38 `session.text.delta` frames still arrived one by one over 3.7 s. The build agent allows `shell` by default, as it does in `2.5.1`, so a shell command ran with no `permission.asked`. With `permission.bash: ask` set, a `permission.asked` for `shell` answered `once` ended in `session.execution.succeeded`, and one answered `reject` ended in `session.execution.interrupted` without running the command. No SSE frame was dropped as malformed. First launch applies OpenCode's own native migrations one-way: new `blob_ref_v2` and `session_asset` tables, an `automation.timeout` column and a `session_v2.doorbell` column. Sesori's database is not touched. Not run on this bump: production managed install, native Windows and Linux, a live sub-agent report, native reconnect and upgrade from v1. |
| Antigravity | CLI `1.5.29` | Exact `1.5.29`/ACP 1 | Six asset hashes and sizes pinned from registry commit `3947e4d`; live `1.5.29` checks confirmed bare `--version` output `1.5.29`, the initialize identity (`Antigravity ACP Server` `1.5.29`) and `-32000` on an unauthenticated `session/new`. Native managed installs per target and authenticated behavior remain unverified. |
| Codex | `0.180.0` | `0.139.0` | Six package archives downloaded on 2026-12-31 match `codex-package_SHA256SUMS` and the GitHub asset digests of `rust-v0.180.0`. The app-server protocol only gains fields and methods. New: Codex's own reviewer decides approvals by default with an OpenAI provider, see "Commands the harness runs without asking" in [HARNESS_CAPABILITIES.md](../HARNESS_CAPABILITIES.md), and its catalog adds the effort `persistent`, ranked above `ultra`. Live on 2026-12-31 on macOS arm64 through a bridge built from this branch, with a scripted model and no provider account: Sesori was set up on it and called one of its own tools, a plain session ran a command, an approval allowed once ran its command, a rejected one did not and showed as failed, the chat was the same after a bridge restart, and the next prompt resumed the session. The same run on `0.179.0` gave the same transcript, including two rows for one Sesori tool call (Codex's script beside the tool). The bridge's managed install placed the pinned package and ran the app-server from it, with the same transcript. Not run on this bump: a real sign-in and model, account switch, sub-agents, native Windows and Linux. Earlier evidence (`0.179.0`): Six package archives downloaded on 2026-12-22 match `codex-package_SHA256SUMS` and the GitHub asset digests of `rust-v0.179.0`. The app-server protocol only adds optional fields (`isolatedDynamicTools`, workspace announcements). New behavior: retrying a sandboxed command without the sandbox needs its own approval, sent with the same `itemId` and a new `approvalId`; the plugin tracks approvals by request id, so it is a second prompt. From the source, it happens only where Codex may retry a blocked command: a project it marks untrusted, a `granular` policy that allows sandbox approvals, or a managed-network block; the default `on-request` policy does not retry. Verified live on 2026-12-22 through a bridge built from this branch, with an untrusted project and a read-only sandbox: both requests were shown with their own ids; approving both created the file, rejecting the second did not and the turn ended; in a session set to approve everything, both were approved and the turn ended. Live on 2026-12-22 on 0.179.0 in the `l3-sandbox.sh` sandbox (all checks PASS) under `env -i` with an isolated HOME, a `sandbox-exec` profile that denied the real home and allowed only localhost network, and the 9router model `test-oai`, driving the harness directly (not the bridge): over stdio a turn streamed, one `item/commandExecution/requestApproval` answered `accept` ran the command, one answered `decline` did not, `thread/sample` answered with the plugin's parameters, and `thread/resume` from a fresh process returned the history; over `--listen ws://` one turn completed. Not run on this bump: bridge managed install, account switch, sub-agents, native Windows and Linux. Earlier evidence (`0.178.0`): The six package hashes equal the GitHub asset digests of `rust-v0.178.0`, and the bridge's managed install of the macOS arm64 package verified its pin. The 0.178.0 app-server protocol only adds fields and methods (`accountSession/add`, `thread/images/read`, `itemsRevision`, deferred images and output on history reads) and makes thread, turn and item types generic with the same wire shape; nothing the plugin sends or reads is removed. The per-thread `thread_unload_delay_secs` override (on start, resume and fork) and `thread/closed` after `thread/unsubscribe` unloads a thread are unchanged; `thread_unsubscribe.rs` is byte-identical. On 2026-12-16 a bridge built from the bump branch ran in the `l3-sandbox.sh` sandbox (all checks PASS) under `env -i` with an isolated HOME, every harness on 9router `test-oai`: a plain session ran a turn, and a Codex orchestrator switched from the computer's login to a fixture account and back with a prompt 0.04 s after each switch; both prompts answered on the right server (writer-lock holder checked with `lsof`) with no 409 or "still loaded" warning. Earlier evidence (`0.177.4`): Six package hashes match `codex-package_SHA256SUMS` (whose own digest matches its GitHub digest) and the GitHub asset digests; the macOS arm64 archive was downloaded and hashed, keeps the same package layout and reports `codex-cli 0.177.4`. The 0.177.3 to 0.177.4 compare holds one change (#67501): composer predictions no longer inherit the source turn's cyber access program (`core` session/turn context and the app-server `thread_sample` path drop that carry-over); no app-server protocol, event, auth or flag change. Live on 2026-12-13 on 0.177.4 through the app-server stdio protocol (not the bridge), in the `l3-sandbox.sh` sandbox (all checks PASS) under `env -i` with an isolated HOME and `CODEX_HOME` and the local proxy model over `/v1/responses`: initialize with `experimentalApi`, `thread/start`, a turn whose shell command raised `item/commandExecution/requestApproval`, was accepted and ran, `turn/completed`, `thread/read` and `thread/turns/list`. Not run on this bump: production managed install and the bridge end to end. Earlier evidence (0.177.3): Six package hashes match `codex-package_SHA256SUMS` (whose own digest matches its GitHub digest) and the GitHub asset digests; the macOS arm64 archive was downloaded and hashed and reports `codex-cli 0.177.3`. 0.177.2 was tagged but never published (no GitHub release, no npm version); the 0.177.1 to 0.177.3 compare holds three commits. 0.177.3 only adds GPT-6.3 Astra to the bundled model catalogs as the default (and to Bedrock and Vertex AI) and hides unsupported reasoning and Fast options there; no app-server protocol, event, auth or flag change. The plugin reads the default model from `model/list`, so it follows the new default without a change. Live on 2026-12-12 on 0.177.3 through the app-server stdio protocol (not the bridge), under `env -i` with an isolated HOME and `CODEX_HOME` and the local proxy model over `/v1/responses`: initialize with `experimentalApi`, `thread/start`, a turn whose shell command raised `item/commandExecution/requestApproval`, was accepted and ran, `turn/completed`, `thread/read` and `thread/turns/list`. Not run on this bump: production managed install and the bridge end to end. Earlier evidence (0.177.1): Six package hashes match `codex-package_SHA256SUMS` (whose own digest matches its GitHub digest) and the GitHub asset digests; the macOS arm64 archive was downloaded and hashed, keeps the same package layout and reports `codex-cli 0.177.1`. 0.177.1 changes no app-server protocol, event, auth or flag surface: it hides the safety-buffering UI when the server releases buffering, improves context token estimates for inline audio, and builds the x86-64 Linux musl package for baseline CPUs. Live on 2026-12-11 on 0.177.1 through the app-server stdio protocol (not the bridge), under `env -i` with an isolated HOME and `CODEX_HOME` and the local proxy model over `/v1/responses`: initialize with `experimentalApi`, `thread/start`, a turn whose shell command raised `item/commandExecution/requestApproval`, was accepted and ran, `turn/completed`, `thread/read` and `thread/turns/list`. Not run on this bump: production managed install and the bridge end to end. Earlier evidence (0.177.0): Six package hashes match `codex-package_SHA256SUMS` (whose own digest matches its GitHub digest) and the GitHub asset digests; the macOS arm64 archive was downloaded and hashed and reports `codex-cli 0.177.0`. The stable app-server schema changes from 0.175.0 are additive (`clientTurnId`, `metadata` on listed turns with `steer`, `steerInlineImage` and `attachment` records from 0.177.0, `outputSchema` on dynamic tools, `httpUrl` on MCP status); the server-request methods and approval params are unchanged. From 0.177.0 paginated history stores MCP tool-call arguments over 256 KiB as `null`; the rollout reader reads `function_call` arguments, which this does not touch. From 0.176.0 approvals go to the client by default; before, OpenAI sessions with a workspace-write sandbox defaulted to automatic (Guardian) review unless `approvals_reviewer` was set. Live on 2026-12-11 on 0.176.0 and again on 0.177.0 through the app-server stdio protocol (not the bridge), under `env -i` with an isolated HOME and `CODEX_HOME` and the local proxy model over `/v1/responses`: initialize with `experimentalApi`, `thread/start`, a turn whose shell command raised `item/commandExecution/requestApproval`, was accepted and ran, `turn/completed`, `thread/read` and `thread/turns/list`, then `thread/sample` on the idle thread answered and left the rollout byte-identical. Not run on this bump: production managed install and the bridge end to end. Earlier evidence (0.174.0): Six package hashes match `codex-package_SHA256SUMS` (whose own digest matches its GitHub digest) and the GitHub asset digests, and the macOS arm64 archive was downloaded and hashed; the release ships the same package assets and archive layout as 0.173.0. On 2026-12-07 the production managed install on macOS arm64, with a PATH that hid the host's own Codex, wrote the digest sentinel, kept `bin/codex`, `codex-code-mode-host`, `codex-exec-server`, `codex-path/rg` and `codex-resources` together, and the package reports `codex-cli 0.174.0`. Through the production stdio and WebSocket clients, with an isolated HOME and `CODEX_HOME`, an allowlisted environment and a deny-by-default sandbox allowing only loopback network, initialize and `thread/list` passed, and turns against a credential-free loopback Responses fixture completed. `thread/sample` answered on an idle thread with the earlier turn in its request and left the rollout byte-identical; mid-turn it answered with `allowInProgressTurn` while the turn kept running, and was refused ("sample source must be idle") without the flag. A 5,000-byte sample prompt was accepted (0.172.0 dropped the 4,000-byte cap), and a sample on a stale turn id was refused ("sample source turn must be the latest turn"). Afterwards the thread had 2 turns, 2 user messages and 1 rollout file without the side question, the production rollout reader parsed the 0.174.0 rollout, and `thread/turns/list` returned the newest turn. A declined command approval still arrives live as `item/started` (command), the approval request, `item/completed` (`declined`) and `turn/completed`, in that order, and the command does not run; from 0.174.0 `thread/read` also keeps the declined command item, which 0.173.0 dropped. On 0.167.x a no-account probe confirmed that a thread started with a non-configured `modelProvider` rejects its first turn (`modelProviderMismatch`), which is why Sesori sends none. Turns with a real OpenAI account remain unverified. |
| GitHub Copilot | `1.0.129` | `1.0.78` | Six archives downloaded on 2026-12-22 (each into its own empty directory) match `SHA256SUMS.txt` and the GitHub digests. The 1.0.129 changelog changes no ACP method, flag, auth or config path the plugin uses. Live on 2026-12-22 on 1.0.129, offline with no GitHub sign-in, in the `l3-sandbox.sh` sandbox (all checks PASS) under `env -i` with an isolated HOME, a `sandbox-exec` profile that denied the real home and allowed only localhost network, and the 9router model `test-oai`, driving the harness directly (not the bridge): a turn ended `end_turn`; a `touch` asked and ran after allow once, and did not run after reject; `git status` ran without a prompt with `approveReadOnlyShellCommands` and asked without it; `session/load` from a fresh process replayed the reply. Not run on this bump: managed install, a signed-in account, native Windows and Linux. Earlier evidence (`1.0.128`): Six archive hashes downloaded on 2026-12-16 (each into its own empty directory) match `SHA256SUMS.txt` and the GitHub digests. The 1.0.128 changelog changes no ACP method, flag, auth or config path the plugin uses (Agent Plugins 1.1 with MCP profiles, switching away from a retired model, fewer repeated compactions, Assisted Permissions prompt tweaks). Live on 2026-12-16 in the `l3-sandbox.sh` sandbox (all checks PASS) under `env -i` with an isolated HOME, `COPILOT_HOME` and cache and a `sandbox-exec` profile that denied the real home and allowed only localhost network, the hash-verified macOS arm64 binary (`--version` reports `1.0.128`) run `--no-auto-update --acp` offline against the local proxy model (`COPILOT_OFFLINE=true`, no GitHub sign-in), sending the plugin's `approveReadOnlyShellCommands` opt-in: initialize (agent `1.0.128`, protocol 1, `copilot-login`, `loadSession`, session `close` and `list`), `session/new` (current model `test-oai`), a prompt that ran `ls` with no permission request and ended with `end_turn`, and a prompt that ran `ls && touch created.txt`, which raised one `session/request_permission` and created the file after allow once. No `copilot` process was left behind. Not run on this bump: the production managed install, MCP tool calls, `session/load`, native Windows and Linux. Earlier evidence (`1.0.127`): Six archive hashes downloaded on 2026-12-15 (each into its own empty directory) match `SHA256SUMS.txt` and the GitHub digests. The 1.0.127 changelog changes no ACP method, flag, auth or config path the plugin uses, with one behaviour change: in manual permission mode, ACP sessions now ask before running read-only shell commands (marked `_meta["github.com/copilot"].readOnly: true`) unless a rule approves them or the client opts in with `approveReadOnlyShellCommands: true`; The plugin now opts in at `initialize` (`clientCapabilities._meta["github.com/copilot"].approveReadOnlyShellCommands: true`), so read-only shell commands keep running without a prompt as before. Live on 2026-12-15 in the `l3-sandbox.sh` sandbox (all checks PASS) under `env -i` with an isolated HOME, `COPILOT_HOME` and cache, the hash-verified macOS arm64 binary (`--version` reports `1.0.127`) run `--no-auto-update --acp` offline against the local proxy model (`COPILOT_OFFLINE=true`, custom OpenAI-compatible provider, no GitHub sign-in): initialize (agent `1.0.127`, protocol 1, `copilot-login`, `loadSession`, session `close` and `list`), `session/new` (current model `test-oai`), one `session/prompt` that streamed the reply and ended with `end_turn`, and `session/load` from a fresh process with the same `COPILOT_HOME`, which replayed the earlier user and agent messages and answered a follow-up prompt from that history. Without the opt-in, a prompt asking for `ls` raised `session/request_permission` for the `execute` tool call. With the opt-in sent at `initialize`, the response echoed `approveReadOnlyShellCommands: true`, `ls` ran with no permission request, and `touch created.txt` still raised one before creating the file. No `copilot` process was left behind. Not run on this bump: the production managed install, the network-denying `sandbox-exec` boundary, MCP tool calls, native Windows and Linux. Earlier evidence (`1.0.126`): Six archive hashes downloaded on 2026-12-14 (each into its own empty directory) match `SHA256SUMS.txt` and the GitHub digests. The 1.0.126 changelog changes no ACP method, flag, auth or config path the plugin uses: headless server mode now reuses MCP OAuth sign-ins across processes sharing one `COPILOT_HOME`, stalled MCP tool calls and MCP sign-ins now time out instead of hanging, a `reasoningSummary` setting is added, and sandboxed shells always isolate `GH_CONFIG_DIR` (Copilot's own `/sandbox`, which Sesori does not enable). Live on 2026-12-14 in the `l3-sandbox.sh` sandbox (all checks PASS) under `env -i` with an isolated HOME, `COPILOT_HOME` and cache, the hash-verified macOS arm64 binary (`--version` reports `1.0.126`) run `--no-auto-update --acp` offline against the local proxy model (`COPILOT_OFFLINE=true`, custom OpenAI-compatible provider, no GitHub sign-in): initialize (agent `1.0.126`, protocol 1, `copilot-login`, `loadSession`, session `close` and `list`), `session/new` (current model `test-oai`), and one `session/prompt` that streamed the reply and ended with `end_turn`; no `copilot` process was left behind. Not run on this bump: the production managed install, the network-denying `sandbox-exec` boundary, MCP tool calls, permission prompts, `session/load`, native Windows and Linux. Earlier evidence (`1.0.125`): Six archive hashes downloaded on 2026-12-11 (each into its own empty directory) match `SHA256SUMS.txt` and the GitHub digests. The production managed install (the descriptor's `installRuntime` through the shared installer) was run on macOS arm64 on 2026-12-11 in the `l3-sandbox.sh` sandbox (all checks PASS) under `env -i` with an isolated HOME and a PATH with no user install: it downloaded, verified the checksum, listed and extracted the archive, validated the candidate and installed `1.0.125` with a digest sentinel matching the pinned hash. The installed binary then ran `--no-auto-update --acp` offline against the local proxy model (`COPILOT_OFFLINE=true`, custom OpenAI-compatible provider, no GitHub sign-in): initialize (agent `1.0.125`, protocol 1, `copilot-login`, `loadSession`, session `close` and `list`), `session/new`, and one `session/prompt` that streamed the reply and ended with `end_turn`; no `copilot` process was left behind. The 1.0.125 changelog adds ACP follow-up messages during an active turn without cancelling it (additive; the plugin does not send them). Not run on this bump: the network-denying `sandbox-exec` boundary, MCP tool calls, permission prompts, `session/load`, native Windows and Linux. The GitHub-signed-in lifecycle, including the Context Size session option, remains unverified. |
| Cursor | `2026.12.29-c9d2c23` | date `2026.09.23` | Four package hashes from our own downloads (2026-12-31), each equal to the published same-host `<package>.sha256`; `cursor.com/install` names this build. Cursor publishes no CLI notes for it. On 2026-12-31 the macOS arm64 packages of `2026.12.15-99da7c2` and this build ran under `env -i` with an isolated HOME, no sign-in, and network and home reads denied: the same answers to ACP `initialize` (`loadSession`, `sessionCapabilities` list and subagents, `cursor_login`) and `session/list` (authentication required), `status` prints `Not logged in`, and `--trust` still writes the folder's trust marker. The bridge downloaded and installed this build itself and then reported that a sign-in is needed. Later the same day it ran signed in through a sandbox bridge (access token only, `AGENT_CLI_CREDENTIAL_STORE=memory`, deleted afterwards): plain turns, a shell step that succeeds, one that fails, one approval allowed and one refused, `list_tasks` before and after a bridge restart, and the history after it. Not run on this bump: changing the model, sub-agents, native Linux, and Intel Macs. Earlier evidence (`2026.12.15-99da7c2`): Four package hashes from our own downloads (2026-12-16), each equal to the published same-host `<package>.sha256`; `cursor.com/install` names this build. Cursor publishes no CLI notes for it. On 2026-12-16 a bridge built from the bump branch ran in the `l3-sandbox.sh` sandbox (all checks PASS) under `env -i` with an isolated HOME, every harness on 9router `test-oai`, except Cursor, which ran on the owner's access token only (no refresh token, `AGENT_CLI_CREDENTIAL_STORE=memory`, deleted afterwards): the bridge's managed install verified the macOS arm64 pin, the project was trusted, and a session ran a turn. Earlier evidence (`2026.12.10-bbb5732`): Four package hashes from our own downloads (2026-12-11), each equal to the published same-host `<package>.sha256`. The macOS arm64 package reports `2026.12.10-bbb5732` and, under `env -i` with an isolated HOME and no sign-in, answers ACP `initialize` (protocol 1, `cursor_login`, `loadSession`, `sessionCapabilities.list`). Turns were not run on this bump (no test account). Earlier evidence (`2026.12.04-3564be9`): Four package hashes from our own downloads (2026-12-07), each equal to the same-host `<package>.sha256` Cursor publishes beside it (integrity only, not a signed manifest). On 2026-12-07 the production managed install on macOS arm64 (filtered environment, home reads denied) wrote the digest sentinel; the managed package reports `2026.12.04-3564be9` and, network and home reads denied, answered ACP initialize and `session/list` (protocol 1, `cursor_login`, `sessionCapabilities` list and subagents, authentication required for the list) exactly as `2026.12.02-8b70b6c`, and `status` still prints `Not logged in`. Its ACP method and `sessionUpdate` sets match `2026.12.02-8b70b6c`. Since `2026.12.01-2cce722` the CLI can switch the user's own `agent`/`cursor-agent` links to the Grok CLI in the background, only from an interactive launch's update check (not `acp`, `--print` or CI); Sesori's managed package is not linked there. Configured load/replay/model/mode and cleanup remain unverified, as does a PATH `cursor-agent` repointed to the Grok CLI: by code, its failed version probe makes setup report outdated or unverified and blocks start, with no fallback to the bare command or the managed package. The floor is the oldest build with evidence for native sub-agent child sessions, which Sesori always enables; an older PATH build is reported outdated and asked to update. Sub-agent frame shapes are not checked live; the authenticated live checks (spawn/state pair, child streaming, nested and resumed children, root stop cascade, refused child stop, stop-and-send) and the open questions (child-id `session/load` transcript, children in `session/list`, `agentId` in pre-capability transcripts) remain pending. |
| Claude Code | `2.1.358` | `2.1.221` | npm `2.1.358` (`latest`, GitHub release 2026-12-24); the macOS arm64 package matches its registry sha512 integrity. The changelogs since `2.1.353` change no flag or stream-json shape the plugin uses, and every string literal the plugin uses that was in the `2.1.353` binary is in the new one, with the same control and system subtypes. `2.1.354` makes Opus 5.6 and Sonnet 5.6 the defaults on most plans, starting at medium effort. Live on 2026-12-31 on macOS arm64 through a bridge built from this branch, with a scripted model and no provider account: Sesori was set up on it and called one of its own tools, a plain session ran a command, an approval allowed once ran its command, a rejected one did not and showed as failed, the chat was the same after a bridge restart, and the next prompt resumed the session. The same run on `2.1.353` gave the same transcript. Not run on this bump: a real sign-in, the new models, a side question, rewinding behind a compaction, native Windows and Linux. Earlier evidence (`2.1.353`): npm `2.1.353` (2026-12-18); the macOS arm64 package matches its registry sha512 integrity. The `2.1.352` and `2.1.353` changelogs change no flag or stream-json shape the plugin uses. The `2.1.353` changelog says that with `ANTHROPIC_AUTH_TOKEN` and a custom `ANTHROPIC_BASE_URL` only `ANTHROPIC_API_KEY`, `apiKeyHelper` or a custom header now sets `x-api-key`. Against a local server that recorded header names, a token alone sent only `Authorization` on `2.1.351`, `2.1.352` and `2.1.353` alike, so the older behavior was not reproduced; on `2.1.353` each of those three settings added `x-api-key`. Live on 2026-12-22 on 2.1.353 in the `l3-sandbox.sh` sandbox (all checks PASS) under `env -i` with an isolated HOME, a `sandbox-exec` profile that denied the real home and allowed only localhost network, and the 9router model `test-oai`, driving the harness directly (not the bridge): a stream-json turn, `--resume` from a fresh process that recalled the reply, one `--permission-prompt-tool stdio` request allowed (command ran) and one denied (it did not). Not run: a real sign-in, MCP. Earlier evidence (`2.1.351`): Target raised to `2.1.351` (npm `latest`). The `2.1.350` and `2.1.351` changelog entries only say "Bug fixes and reliability improvements", so on 2026-12-17 both npm packages were compared directly: `--help`, `auth login --help` and `mcp login --help` are identical to `2.1.349`, and so is the set of quoted string literals in the macOS arm64 binary. On 2026-12-17 in the `l3-sandbox.sh` sandbox (all checks PASS) under `env -i` with an isolated HOME and a `sandbox-exec` profile that denied the real home and allowed only localhost network, npm `@anthropic-ai/claude-code@2.1.351` reported `2.1.351 (Claude Code)` and ran on 9router `test-oai` (`ANTHROPIC_BASE_URL`, every model alias pinned) with the plugin's launch shape (`--input-format`/`--output-format stream-json`, `--include-partial-messages`, `--replay-user-messages`, `--permission-prompt-tool stdio`, `--append-system-prompt`, `--permission-mode default`, `--session-id`): two Bash calls each raised one `can_use_tool` control request, ran after allow and ended `result/success`, and a `--resume` turn remembered the first reply. Not run on this bump: the bridge end to end, MCP tool calls, a real Claude sign-in. Earlier evidence (`2.1.349`): Target raised to `2.1.349` (npm `latest`). Its changelog changes no stream-json, permission prompt tool, `--resume`/`--session-id` or MCP flag the plugin passes. Relevant fixes: a resumed session is now told that a command or edit cut off by a crash may already have run, and `-p` keeps a tool call that a `PreToolUse` hook deferred (the plugin sets no such hook). The note that `git status`, `diff` and `log` now ask first did not show in `-p` default mode: a live `git status` in the project ran with no permission request. On 2026-12-16 in the `l3-sandbox.sh` sandbox (all checks PASS) under `env -i` with an isolated HOME and a `sandbox-exec` profile that denied the real home and allowed only localhost network, npm `@anthropic-ai/claude-code@2.1.349` reported `2.1.349 (Claude Code)` and ran on 9router `test-oai` (`ANTHROPIC_BASE_URL`, every model alias pinned): a stream-json turn (`--input-format`/`--output-format stream-json`, `--include-partial-messages`, `--replay-user-messages`, `--permission-mode default`) answered `PONG` with `end_turn`, and a `--resume` turn remembered it and ran a Bash `git status`. Not run on this bump: the bridge end to end, the permission prompt tool, MCP tool calls, a real Claude sign-in. Earlier evidence (`2.1.348`): Target raised to `2.1.348` (npm `latest`). Its changelog changes no stream-json, permission prompt tool, `--resume`/`--session-id` or MCP flag the plugin passes; `claude -p` now stops before a Claude plan's chat continues on a Console API key, which account switches between Claude logins do not reach. On 2026-12-16 a bridge built from the bump branch ran in the `l3-sandbox.sh` sandbox (all checks PASS) under `env -i` with an isolated HOME, every harness on 9router `test-oai`: npm `@anthropic-ai/claude-code@2.1.348` reported `2.1.348 (Claude Code)` and a session ran a turn through the bridge. Earlier evidence (taken on `2.1.337`): That target was npm `latest`, tag `v2.1.337`; `2.1.336` was audited in the same range. On 2026-12-07 the official macOS arm64 archive (matches `SHASUMS256.txt` and the GitHub digest; its binary is byte-identical to the npm `@anthropic-ai/claude-code-darwin-arm64` package) ran network denied with an isolated config: `--version` reports `2.1.337 (Claude Code)`, `auth login --help` and `mcp login --help` are unchanged from `2.1.335`, and `--help` only adds the `accept-program` subcommand, so every public launch flag Sesori passes is still listed. Sesori's full argument shape, with its `--plugin-dir` skill folder, answered a stream-json `initialize` on new-session, catalog-probe, resume and `--resume-session-at` launches with a handshake identical to `2.1.335` apart from the version. A missing resume target fails with the same result, error text and `startup_failure_reason`. `--resume-session-at` behind a compaction in a fixture transcript still fails with "No message found with message.uuid" on `2.1.336` and `2.1.337`. Every plugin string literal found in the `2.1.335` binary is still in the `2.1.337` one, and the assistant error, result subtype and terminal reason value sets are unchanged; the new control and system subtypes are internal and opt-in. New in `2.1.337`: in `auto` permission mode, a turn whose actions auto mode could not check ends with `is_error: true` and an `errors` entry that names them (those actions are refused and do not run, as in `2.1.335`; only the turn-level reporting changed); from the plugin source, the app then shows that text as the turn's error (not run live). Current-target authenticated stream-json/permissions/replay/interrupt, the `side_question` probe and real provider behavior remain unverified. |
| Hermes Agent | `1.1.2` | `0.21.4` | `v1.1.2` (2026-12-28). The `v1.0.8...v1.1.2` source was read for `acp_adapter/` and the gateway methods Sesori uses: the in-process ACP server is gone and only the gateway-backed one Sesori already talks to is left, with the same methods. Every Hermes text Sesori matches in `v1.0.8` is still in `v1.1.2`. Its two new failure texts, for a model that keeps sending unreadable tool calls and for a refused `persistent` effort, are matched too (from the source, not run). Live on 2026-12-31 on macOS arm64 from the tagged source, through a locally built bridge, with a scripted model, no provider account and `approvals.mode: manual`: Sesori was set up on it and called one of its own tools (Hermes finds it with `tool_search` and runs it through `tool_call`), a plain session ran a command, an approval allowed once ran its command, a rejected one did not and showed as failed, stopping ended a running command, the chat was the same after a bridge restart, and the next prompt resumed the session. The same run on `1.0.8` gave the same transcript. Not run on this bump: a real provider, sub-agents, profiles, native Windows and Linux. Earlier evidence (`1.0.8`): `1.0.7` and `1.0.8` are roll-up patch releases (curated notes deferred to `1.1.0`), so on 2026-12-22 the `v1.0.6...v1.0.8` source was diffed. `acp_adapter/` now advertises and serves `session/close`, so deleting a resident session in Sesori also closes it in Hermes; its transcript stays loadable. `agent/turn_explainers.py` rewords storage failures after a tool round, and the plugin matches the new copy next to the old. The other failure templates, the `hermes sessions delete` messages and the profile keys the plugin reads are unchanged (config schema 60). `1.0.8` contains the session-MCP fix ([#172734](https://github.com/NousResearch/hermes-agent/pull/172734); not in `1.0.7`), so `sessionMcpKeepsProfileServersVersion` is `1.0.8`; the own-servers check stays for `0.22.3` to `1.0.7`. Live on 2026-12-22 from sandbox copies of `v1.0.8` (commit `a6a705983d77`) and `v1.0.6`, installed as for `1.0.6` plus `hermes pm install --extra mcp` (without it no MCP server connects), in the same `l3-sandbox.sh`, `env -i` and `sandbox-exec` isolation. Each profile had a `config.yaml` stdio server and an enabled Agent Plugin's `mcp.json` server, and the ACP session brought an HTTP server with a bearer token. On `1.0.8` one session called a tool on all three, and did again in each of three `session/close` and `session/load` cycles; on `1.0.6` both profile servers answered "not connected". `session/close` answered at once for an idle session and after a cancelled turn. One turn after a reload ended in a model-provider error, and in a later run one turn after a reload hit the 240 s client limit while the provider took 52 to 78 s per call and answered three of four with 503 "overloaded". Both were on `1.0.8`; the cause is not confirmed. To compare, `1.0.6` and `1.0.8` then ran 10 reloads each, alternating turn by turn with the same single-tool prompt, model and logging proxy: all 22 turns finished and no call stalled (slowest first byte 2.9 s on both; one provider rate-limit 503, on `1.0.6`), and the requests had the same options, tools and header names. A sandbox bridge against `1.0.8` relayed permission prompts for a flagged `rm -rf`: allowing once ran it, rejecting left the folder in place. Hermes defaults to `approvals.mode: smart` (as on `1.0.6`), where a model may approve a flagged command without asking, so the check needs `approvals.mode: manual`. Afterwards no Hermes process was left and nothing under the real `~/.hermes` changed. Deletion through a sandbox bridge with the delete fix ([#3548](https://github.com/sesori-ai/sesori_apps_monorepo/pull/3548)) on `1.0.8`: an idle session, one running a long shell command and one with a model call that never answered were deleted, and Hermes stopped the command and dropped the call at once; so were a session already removed with `hermes sessions delete` and one whose gateway had been killed. A second loaded session's background command kept running. With `session/close` unanswered (ACP process or gateway frozen), the bridge ended the ACP process about 20 s after the delete. That also ended the turn when that process had started the Hermes gateway. When the gateway was already running outside Sesori, the deleted turn went on after the ACP process ended; it stopped only if the frozen gateway later resumed and read the queued cancel. From there a new ACP process (load, then cancel or close) and `hermes sessions delete` did not stop it; `session.interrupt` sent to the gateway stopped only that turn; SIGTERM or SIGKILL to the gateway stopped it and the other sessions' turns, and SIGTERM their background commands too. A session's own background command outlives its deletion. Not run: a live `not_found` refusal through the bridge, and `hermes gateway stop`. Earlier evidence (`1.0.6`): `1.0.6` is another roll-up patch release (curated notes deferred to `1.1.0`; the release notes cover Hermes Cloud push notifications, inline image shrinking and gateway timeout wording), so on 2026-12-17 the `v1.0.5...v1.0.6` source was diffed: in `acp_adapter/` only `gateway_session_meta.py` changes, offering per-model reasoning effort levels in the `thought_level` config option (the plugin does not read it); `agent/turn_failure_copy.py`, `agent/turn_explainers.py` and the `hermes sessions` commands are unchanged, and `config.py` adds no schema migration the plugin reads. The upstream session-MCP fixes (#166305, #154438, #167455) are still open, so `sessionMcpKeepsProfileServersVersion` stays null. Live on 2026-12-17 from a sandbox copy, installed as for `1.0.5` (a `v1.0.6` clone, commit `bfc3c81caa28`, `uv sync --frozen --extra acp`, then `hermes pm install --tools-only` and `--extra acp`, with outbound network for the install only), inside the `l3-sandbox.sh` sandbox (all checks PASS) under `env -i` with an isolated HOME and `HERMES_HOME` and a `sandbox-exec` profile that denied every read and write under the real home and allowed only localhost network and local sockets; the sandbox config pinned the custom provider to the local proxy model with `auth.adopt_external_logins: false`. `hermes acp --version` printed `1.0.6`; `hermes acp` answered initialize (protocol 1, `loadSession`, session `fork`, `list` and `resume`), `session/new` (model `custom:test-oai`), and a `session/prompt` that streamed the reply and ended with `end_turn`. A fresh process then ran `session/load`, which replayed the user and agent text, and a prompt whose terminal tool call created a file and ended with `end_turn`; `session/list` listed the session. After `hermes gateway stop` no Hermes process was left and nothing under the real `~/.hermes` changed. Not run on this bump: the bridge end to end, MCP tool calls, permissions and persisted deletion. Earlier evidence (`1.0.5`): `1.0.5` is another roll-up patch release (curated notes deferred to `1.1.0`), so on 2026-12-16 the `v1.0.4...v1.0.5` source was diffed: `acp_adapter/`, `agent/turn_failure_copy.py` and `agent/turn_explainers.py` are unchanged, `hermes sessions` only changes how `prune` cleans up, and `config.py` adds no schema migration the plugin reads. The upstream session-MCP fixes (#166305, #154438, #167455) are still open, so `sessionMcpKeepsProfileServersVersion` stays null. Live on 2026-12-16 from a sandbox copy: a `v1.0.5` clone (commit `e84079c39520`) installed with `uv sync --frozen` from its `uv.lock` (a plain `pip install -e` no longer resolves on Python 3.14: Pillow 13 against `browser-harness`'s Pillow 12 pin, which only the lock's uv override settles), plus `hermes pm install --tools-only` and `--extra acp` (Hermes's package manager now provides the ACP extra), all inside the `l3-sandbox.sh` sandbox (all checks PASS) under `env -i` with an isolated HOME and `HERMES_HOME` and a `sandbox-exec` profile that denied every read and write under the real home. The install steps had outbound network; the run itself allowed only localhost network and local sockets (the gateway's control socket needs a unix-socket bind). The sandbox config pinned the custom provider to the local proxy model with `auth.adopt_external_logins: false`. `hermes acp --version` printed `1.0.5`; `hermes acp` answered initialize (protocol 1, `loadSession`, session `fork`, `list` and `resume`), started its gateway, `session/new` (model `custom:test-oai`), and one `session/prompt` that streamed the reply and ended with `end_turn`. The gateway kept running after the ACP process ended, as designed, until `hermes gateway stop`; then no Hermes process was left and nothing under the real `~/.hermes` changed. Not run on this bump: the bridge end to end, MCP tool calls, permissions, load/replay and persisted deletion. Earlier evidence (`1.0.4`): `1.0.4` is another roll-up patch release (curated notes deferred to `1.1.0`), so on 2026-12-14 the `v1.0.3...v1.0.4` source was diffed: `acp_adapter/` is unchanged. In `agent/turn_failure_copy.py` the templates the plugin matches are unchanged; a provider that words its own refusal (`display_message`, from CLI-backed provider plugins) is now shown as is, which the plugin shows as plain assistant text, and login commands may carry an env prefix. Config schema 59 only migrates `voice.gpt_live.model`; the `mcp_servers` and project-plugin keys are unchanged, and the upstream session-MCP fixes (#166305, #154438, #167455) are still open, so `sessionMcpKeepsProfileServersVersion` stays null. Live on 2026-12-14 from a sandbox copy for the first time: a `v1.0.4` clone (commit `3158e0779add`) installed editable into a venv inside the `l3-sandbox.sh` sandbox (all checks PASS), run under `env -i` with an isolated HOME and `HERMES_HOME` and a `sandbox-exec` profile that denied every read and write under the real home and allowed only localhost network; the sandbox config pinned the custom provider to the local proxy model with `auth.adopt_external_logins: false`. `hermes acp --version` printed `1.0.4`; `hermes acp` answered initialize (protocol 1, `loadSession`, session `fork`, `list` and `resume`), started its gateway, `session/new`, and one `session/prompt` that streamed the reply and ended with `end_turn`; no Hermes process was left behind and nothing under the real `~/.hermes` changed. Not run on this bump: the bridge end to end, MCP tool calls, permissions, load/replay and persisted deletion. Earlier evidence (`1.0.3`): `hermes acp --version` prints a derived version (`1.0.3`, or `1.0.3+<n>.g<sha>` ahead of a tag), which the existing parser accepts. `1.0.3` is another roll-up patch release (curated notes deferred to `1.1.0`), so on 2026-12-13 the `v1.0.2...v1.0.3` source was diffed: in `acp_adapter/` only `/reset` also drops the chat's prepared compaction summary and two imports move (`tools/patch_parser.py` to `tools/builtin/files/v4a.py`); `server.py`, `gateway_server.py` and `provenance.py` are unchanged. `compression.prepare_ahead` now defaults on (the next compaction summary is written between turns, not after a stopped one); the summary prefix the replay collector strips is unchanged. The failure-copy templates (`turn_failure_copy.py`, `turn_explainers.py`), the `mcp_servers` and project-plugin keys the plugin reads are unchanged (config schema 58 only pins `voice.voice_chat_mode`), and the upstream session-MCP fixes (#166305, #154438, #167455) are still open, so `sessionMcpKeepsProfileServersVersion` stays null. No live run on this bump (the launcher writes to the real `~/.hermes`); the existing adapter tests pass. Earlier evidence (`1.0.2`): `1.0.1` and `1.0.2` are roll-up patch releases (curated notes deferred to `1.1.0`), so on 2026-12-11 the `v1.0.0...v1.0.2` source was diffed instead: `acp_adapter/gateway_server.py` is unchanged; `server.py` now runs a `/steer` the turn ended before absorbing as the next queued prompt, sent as literal text (or, after the user's Stop, returns it as agent text); `edit_approval.py` leaves the old file text out of an edit proposal whose terminal backend is not local; `session.py` picks the custom provider serving the session's model when several share one base URL. The failure-copy templates, the `sessions delete` messages and the profile/plugin config keys the plugin reads are unchanged, and no upstream session-MCP fix (#166305, #154438, #167455) is merged, so `sessionMcpKeepsProfileServersVersion` stays null. No live run on this bump (the launcher writes to the real `~/.hermes`); the existing adapter tests pass. Earlier evidence (`1.0.0`): `1.0.0` rewords two failure messages (the no-training data policy and the account-free rate limit); the plugin matches the new templates and keeps the old ones because `minVersion` stays `0.20.0`. The ACP surface, install method and gateway daemon model are unchanged from `0.23.6`, and the upstream session-MCP fixes are not in `1.0.0`, so `sessionMcpKeepsProfileServersVersion` stays null. On 2026-12-10, a local bridge under `env -i` with an isolated HOME ran a Hermes `1.0.0` turn with the shell tool and the Sesori `list_tasks` tool, warm and after a cold gateway restart. The very first session after install once lost the Sesori tools (`sesori_bridge failed discovery`) and the setup probe hit its 10-second limit on the first cold launch; neither repeated. Configured load/replay and persisted deletion remain unverified. |
| Pi | `1.12.0` | `0.99.0` | Six archives downloaded on 2026-12-31 match `SHA256SUMS` and the GitHub digests of `v1.12.0`; archive layout unchanged. No commit since `1.10.0` touches `modes/rpc`; the session file format and the no-model texts are the same, and a call to a tool the agent does not have can now carry a more helpful error text. Live on 2026-12-31 on macOS arm64 through a bridge built from this branch, with a scripted model and no provider account: Sesori was set up on it and called one of its own tools (Pi looks it up with `tool_search` first), a plain session ran three commands (Pi asks for no approvals), the chat was the same after a bridge restart, and the next prompt resumed the session. The same run on `1.10.0` gave the same transcript. The bridge's managed install placed the pinned archive and ran Pi from it, with the same transcript. Not run on this bump: a real sign-in and model, steering, stopping, native Windows and Linux. Earlier evidence (`1.10.0`): Six archive hashes downloaded on 2026-12-12 match the published `SHA256SUMS` and GitHub digests; archive layout (`pi/` tree) unchanged. No commit since `1.9.1` touches the RPC seam source (`modes/rpc`, `session-manager.ts`, `main.ts`, the CLI). The one breaking change is in the `codemode` extension API (`reachesTools` returns no tools; late tools declare `pi.registerPendingNamespace()`), which the plugin does not use. Live on 2026-12-12 under `env -i` with an isolated HOME and agent dir and the local proxy model: `--mode rpc --approve --session-id`, `get_state`, `prompt`, streamed text deltas, a `bash` tool run, then `agent_end` and `agent_settled`, and the session file was written. Earlier evidence (`1.9.1`): Six archive hashes downloaded on 2026-12-11 match the published `SHA256SUMS` and GitHub digests; archive layout (`pi/` tree) unchanged. The RPC seam source (`rpc-mode.ts`, `session-manager.ts`, `main.ts`) is unchanged from `1.9.0`; 1.9.1 adds the current model to the system prompt. Live on 2026-12-11 under `env -i` with an isolated HOME and agent dir and the local proxy model: `--mode rpc --approve --session-id`, `get_state`, `prompt`, streamed text deltas, a `bash` tool run, then `agent_end` and `agent_settled`. Earlier evidence (`1.9.0`): Six archive hashes downloaded on 2026-12-10 match the published `SHA256SUMS` and GitHub digests; archive layout (`pi/` tree) unchanged. RPC source (`rpc-mode.ts`, `rpc-types.ts`, `messages.ts`, `session-manager.ts`, `auth-guidance.ts`, `main.ts`) is identical to `1.8.0`. Live on 2026-12-10 under `env -i` with isolated HOME and agent/session dirs and the local proxy model: `--mode rpc --approve --session-id`, `get_state`, `prompt`, streamed `message_update` text deltas, an `extension_ui_request` `confirm` from a probe gate extension answered with `extension_ui_response`, then `agent_end` and `agent_settled`. Behaviour carried from `1.8.0` (source unchanged in `1.9.0`): a `--session` launch without a custom session directory creates later `/new`, `/fork` and `/clone` sessions in the cwd's default directory rather than the opened file's folder, and the session directory is created only when the first session file is written; the plugin sends none of those RPC commands, forks with `--fork`, and already treats a missing session directory as empty. Two prompts that reach an idle session in the same tick queue the second by its `streamingBehavior` (the plugin always sends `steer`) instead of failing it. Not run on this bump: production managed install, native Windows and Linux. Settlement/retry/compaction, queue and fresh-process reuse on the current target remain unverified. |
| Oh My Pi | `19.9.1` | `17.2.13` | Eight direct binaries downloaded on 2026-12-31 match `SHA256SUMS.txt` and the GitHub digests of `v19.9.1`. Live on 2026-12-31 through a sandbox bridge (`env -i`, isolated HOME) with a scripted model, `19.8.6` against `19.9.1`: the same chat, shell steps (finished, failed, one that asks for a terminal, refused, one that moves to the background) and file edit. Two differences, both handled: from 19.8.10 a notice about a finished background command replays without its `system-notice` block, so it is dropped by its first words; from 19.9.0 OMP names ACP sessions with extra model requests, turned off with `PI_NO_TITLE=1`. The bridge installed `19.9.1` itself and ran the same script: the same rows as `19.8.6`, live and after a bridge restart, with 22 model requests on both and none for naming. From 19.8.7 advisor notes also arrive as live user chunks, which the shared mapper ignores (from the source). Not run on this bump: sub-agents, a real model provider, native Windows and Linux. Earlier evidence (`19.8.6`): Eight direct binaries downloaded on 2026-12-22 match `SHA256SUMS.txt` and the GitHub digests of `v19.8.6`. `v19.7.1...v19.8.6` changes only `acp-agent.ts` under `modes/acp/`: `/plan` switches the session mode, and a symlink spelling of the loaded directory counts as the same directory. The Factory Droid provider is removed. Live on 2026-12-22 on 19.8.6 in the `l3-sandbox.sh` sandbox (all checks PASS) under `env -i` with an isolated HOME, a `sandbox-exec` profile that denied the real home and allowed only localhost network, and the 9router model `test-oai`, driving the harness directly (not the bridge), with `approvalMode: always-ask`: a turn ended `end_turn`, a shell command ran after allow once and did not run after reject, and `session/load` from a fresh process replayed the reply. Not run on this bump: managed install, sub-agents, native Windows and Linux. Earlier evidence (`19.7.1`): Eight direct-binary hashes downloaded on 2026-12-17 (into one fresh empty directory) match `SHA256SUMS.txt` and the GitHub digests of `v19.7.1`. `v19.7.0...v19.7.1` changes `packages/coding-agent/src/modes/acp/` only in a code comment (`/reload-plugins` became `/reload keep`, a slash command the plugin does not send). CLI flags the plugin passes (`acp`, `--session-dir`, `--plugin-dir`, `--config`, `models --json`) are unchanged; `--system-prompt`/`--append-system-prompt` files are now re-read on every prompt rebuild, which the plugin does not pass. Session leases now survive daemon restarts and drops. Live on 2026-12-17 in the `l3-sandbox.sh` sandbox (all checks PASS) under `env -i` with an isolated HOME, a `sandbox-exec` profile that denied the real home and allowed only localhost network, the hash-verified macOS arm64 binary and the local proxy model (`nine/test-oai` as `modelRoles.default`): `omp acp` answered initialize (protocol 1, `omp/19.7.1`, auth `agent`), `session/new` reported `nine/test-oai` as the `model` config option, a prompt streamed the reply and ended with `end_turn`, and a `bash` call raised one `session/request_permission` (`execute`; allow once, allow always, reject once, reject always) and created its file after allow once. A fresh process ran `session/load`, which replayed the user and agent text, and answered a follow-up from that history; `session/list` listed the session. The `__omp_worker_daemon` it starts exited on its own within two idle minutes. Not run on this bump: the production managed install, the bridge end to end, MCP tool calls, native Windows and Linux. Earlier evidence (`19.7.0`): Eight direct-binary hashes equal the GitHub digests of `v19.7.0`, and the bridge's managed install verified the macOS arm64 pin. In ACP, ordinary tool approvals now arrive as `session/request_permission` (allow once, always for the session, reject) instead of a form, and `session/prompt` answers only after the turn's updates are sent. On 2026-12-16 a bridge built from the bump branch ran in the `l3-sandbox.sh` sandbox (all checks PASS) under `env -i` with an isolated HOME, every harness on 9router `test-oai`: a session ran a turn, then a `bash` call showed as a permission (`execute`, always allowed) and ran after allow once. Earlier evidence (`19.6.1`): Eight direct-binary hashes downloaded on 2026-12-14 (into one fresh empty directory) match `SHA256SUMS.txt` and the GitHub digests; the release ships the same asset set as `19.6.0`. `v19.6.0...v19.6.1` changes `packages/coding-agent/src/modes/acp/` only in a code comment; CLI flags (`cli/args.ts`) are unchanged. The one breaking change is to model presets: `/modelpreset switch` now sets a `modelPreset` default for new sessions instead of rewriting `modelRoles`, and each ACP `session/new` binds that preset; with no preset set, `modelRoles` applies as before. The plugin sets no preset and picks the model through the `model` config option. The `out://` mid-turn reply channel is removed (the plugin does not use it). Live on 2026-12-14 in the `l3-sandbox.sh` sandbox (all checks PASS) under `env -i` with an isolated HOME, the hash-verified macOS arm64 binary and the local proxy model (`nine/test-oai` as `modelRoles.default` in the sandbox config): `omp acp` answered initialize (protocol 1, `omp/19.6.1`, auth `agent`), `session/new` reported `nine/test-oai` as the `model` config option, `session/set_config_option` on it succeeded, and one `session/prompt` streamed `agent_message_chunk`s and ended with `end_turn`; `session/list` listed the session and no `omp` process was left behind. Not run on this bump: the production managed install, permission, busy-window, model-restore, shared-helper and background-job probes, `session/load`, MCP tool calls, native Windows and Linux. Earlier evidence (`19.6.0`): Eight direct-binary hashes downloaded on 2026-12-13 (into one fresh empty directory) match `SHA256SUMS.txt` and the GitHub digests; the release ships the same asset set as `19.5.1`. `v19.5.1...v19.6.0` changes `packages/coding-agent/src/modes/acp/` only in two small fixes: edit `tool_call` locations now carry the first changed `line`, and a prompt queued behind a session that closes is rejected instead of hanging. `omp acp` also re-reads rule and context files on each `session/new`/`session/load`/`session/fork`. CLI flags (`cli/args.ts`) are unchanged; the upstream install scripts only raise their own version floor. The production managed install (the descriptor's `installRuntime` through the shared installer) was run on macOS arm64 on 2026-12-13 in the `l3-sandbox.sh` sandbox (all checks PASS) under `env -i` with an isolated HOME and a PATH with no user install: it downloaded, verified and installed `19.6.0` with a digest sentinel matching the pinned hash. The installed binary then ran `omp acp` against the local proxy model (`nine/test-oai` pinned in the sandbox config): initialize (protocol 1, `omp/19.6.0`, auth `agent`), `session/new`, and one `session/prompt` that streamed `agent_message_chunk`s and ended with `end_turn`; no `omp` process was left behind. Not run on this bump: permission, busy-window, model-restore, shared-helper and background-job probes, `session/load`, MCP tool calls, native Windows and Linux. |
| DeepSeek | `0.3.2` | `0.1.5` | Owned adapter release v0.3.2 (tag at `e71106a9e4`) has the same harness and dependencies as v0.3.1. It adds the mode and reason of a requested sandbox escape to a permission request, and a shell step's exit code to its result. On 2027-01-01 the pinned digests of all six release assets matched the published `checksums.txt` and the GitHub digests. Live on 2027-01-01 with the published 0.3.2 adapter on macOS, a real bridge and a scripted model, in a sandbox: the approvals for a command, a refused command, a new file and an edit each said that the step runs outside DeepSeek's sandbox and gave DeepSeek's reason, with the whole command or file; each allowed step took effect and the refused one did not. Not run with 0.3.2: an ordinary command inside DeepSeek's own sandbox, and the managed install on Linux and Windows. What follows was checked with v0.3.1 (tag on merge commit `425147984c`), embedding DeepSeek Harness `0.3.0-rc.2` (tag `dsh-v0.3.0-rc.2` at `3c8592f5`); extension protocol 2 is unchanged and no ACP method, config option or extension field changed. Harness behaviour change: a session's MCP servers can be remounted on `session/load` even with an unchanged `mcpServers` list (for example once the client went idle). A Sesori tool call started while the old client is gone still waits for the remount, but then returns `UNKNOWN_TOOL` instead of running, because 0.3.0 resolves tools before the hook where the adapter holds calls; the following call reaches the new client. A regression check should expect that pending call, not treat it as a hang. On 2026-12-15 all six release assets matched the published `checksums.txt` and the GitHub digests. The production managed install (the descriptor's `installRuntime` through the shared installer) was run on macOS arm64 in the `l3-sandbox.sh` sandbox (all checks PASS) under `env -i` with an isolated HOME: it downloaded, verified the pinned hash, listed and extracted the archive, validated the candidate and installed `0.3.1`, which reports `sesori-deepseek-acp/0.3.1 deepseek-harness/0.3.0-rc.2 acp/1`. The installed adapter then passed `check --state-dir`, and with a sandbox profile patch routing the default model to the local proxy (`test-oai`): initialize (adapter `0.3.1`, harness `0.3.0-rc.2`, extension protocol 2, `loadSession`), `session/new` (`deepseek.model` on the proxy route), one `session/prompt` that streamed the reply and ended with `end_turn`, and `session/load` in a fresh process that replayed the user and agent messages; stderr stayed empty. Not run on this bump: MCP tool calls, permissions, web search, native Windows and Linux. Previous target 0.3.0 (tag on merge commit `6765fab028`), embedding DeepSeek Harness `0.2.2-rc.5`: 0.3.0 accepts ACP `mcpServers` per session, which gives DeepSeek sessions Sesori's tools (see `HARNESS_CAPABILITIES.md`). On 2026-12-10 all six archives, downloaded independently, matched the published `checksums.txt`; every archive's `BUILD-METADATA.json` names adapter `0.3.0`, harness `0.2.2-rc.5` and source commit `6765fab028`, and the darwin-arm64 binary reports `sesori-deepseek-acp/0.3.0 deepseek-harness/0.2.2-rc.5 acp/1` under an empty environment. The managed install of 0.3.0 and the evidence below for 0.2.5 were not repeated. Previous target 0.2.5 (tag commit `4b66ba981a`, harness tag `dsh-v0.2.2-rc.5` at `9c2670d3bc`): From `0.2.2-rc.4` the harness ends a turn its content safety review refused with `CONTENT_REFUSED`; the adapter forwards DeepSeek's explanation as one `deepseek-refusal-` message and ends the prompt with `refusal`, which Sesori shows as a failed-turn notice (see `HARNESS_CAPABILITIES.md`). Six hashes computed from downloads on 2026-11-18 match both `checksums.txt` and the GitHub digests; every archive's `BUILD-METADATA.json` names adapter `0.2.5`, harness `0.2.2-rc.5` and source commit `4b66ba981a`, and every bundled `@deepseek-ai/dsh-*` package in the darwin-arm64 archive is `0.2.2-rc.5`. On 2026-11-18 the production managed install on macOS arm64 (filtered environment, isolated HOME, a PATH without user installs, every child network denied) wrote the digest sentinel, and the managed adapter reports `sesori-deepseek-acp/0.2.5 deepseek-harness/0.2.2-rc.5 acp/1`. Network denied, home reads denied and with no credentials, `check` returned ok and ACP initialize answered (adapter `0.2.5`, harness `0.2.2-rc.5`, extension protocol 2), as did `session/new` and `session/list`. The producer's packaged fake-provider smoke passed on all six platforms in its release workflow. Without a provider credential the harness lists no models, so discovery fails with setup guidance. No authenticated turn was run. From harness `0.2.2-rc.2` the read-before-edit guard is off (owner decision 2026-11-12: keep it off); writes still need approval. `apply_patch` is off and `list_agents` is gone upstream. From `0.2.2-rc.5`, `web_search` in a session on a DeepSeek model (API key or account route) runs DeepSeek Messages search (no per-search charge, billed as model tokens) at `web-search-deepseek`'s own endpoint (default `https://api.deepseek.com/anthropic/v1`, not the chat `baseURL`), so a profile that points DeepSeek at a gateway must also set `web-search-deepseek.baseURL`; other model routes keep the DeepSeek Search API on the chat route's origin. Each such search adds a known `web/deepseek-search-llm-request` session event that the adapter does not surface. Live search on rc.5 is unverified.
| Muse Code | `1.5.5` (build `1.5.5-R11585.1`) | `1.4.28` | Six raw executables from Meta's `muse-stable` channel, downloaded on 2026-12-31, match the sha256s in the ACP registry (macOS arm64, macOS x64, Linux and Windows for both architectures). The exported protocol schema only gains two optional fields, and Meta's notes list security fixes: forced `git checkout`, `git push --mirror`, typing into a running terminal and writes to protected files such as `.mcp.json` now need approval. Live on 2026-12-31 on macOS arm64 through a bridge built from this branch, with a scripted model, a dummy key and no Meta account: Sesori was set up on it and called one of its own tools, a plain session ran a command, an approval allowed once ran its command, a rejected one did not and showed as failed, the chat was the same after a bridge restart, and the next prompt resumed the session. The same run on `1.5.1` gave the same transcript, with a reviewer model that passes the question on; see "Commands the harness runs without asking" in [HARNESS_CAPABILITIES.md](../HARNESS_CAPABILITIES.md) for the reviewer. The bridge's managed install placed the pinned `1.5.5` file and ran `muse serve` from it, logged out and with a dummy key; a project's planted `.mcp.json`, `.muse/settings.json` and `.muse/hooks.json` never ran. Not run on this bump: a signed-in account, Meta's own models, the plan limits, native Windows and Linux. Earlier evidence (`1.5.1`): Six raw executables from Meta's `muse-stable` channel at `lookaside.facebook.com`, each pinned by sha256 (the ACP registry lists the same files and digests). Managed install verified live on macOS arm64 in an isolated HOME (1.4.28 on 2026-12-11, 1.5.1 on 2026-12-21); other native targets and a signed-in run are pending the step 7 live run. |
| Grok Build | `2.0.25` | `1.0.5` | Unified channel (`https://x.ai/cli/unified/install.sh`, what xAI's docs install) on 2026-12-26; the 1.x stable channel still serves `1.0.116`. Live through the bridge on 2026-12-26 on both, in `tool/local_bridge` sandboxes with the 9router model `test-oai` and no xAI account: a turn with an approved command, a follow-up, a stop and a turn after it, a sub-agent with its child session, Sesori's MCP tool, history and a follow-up after a bridge restart; on 2.0.25 also a stopped sub-agent, and a 1.0.116 chat went on after the switch to 2.0.25. Not run: a real xAI sign-in on 2.0. Before that, 1.0.116: stable channel (`https://x.ai/cli/stable`) on 2026-12-22. The 1.0.113 to 1.0.116 release notes change nothing the plugin uses; whether every extension name it reads is still there is not checked live. Live on 2026-12-22 on 1.0.116 with the production launch and no xAI account, in the `l3-sandbox.sh` sandbox (all checks PASS) under `env -i` with an isolated HOME, a `sandbox-exec` profile that denied the real home and allowed only localhost network, and the 9router model `test-oai`, driving the harness directly (not the bridge): a turn ended `end_turn`, a shell `touch` ran, and `session/load` from a fresh process replayed the reply. The `touch` raised no permission request, the same as on 1.0.112, because Grok allows bare `touch` and `mkdir` itself. Through the bridge, `curl` and `python3` commands were shown and did not run after reject. Not run: approving a request, sub-agents and model switch. Earlier evidence (`1.0.112`): Official stable-channel evidence only (the public source repository stops at `1.0.45`; xAI publishes no checksums or signatures; the `.gz` and `.zst` downloads decompress to the same binary). On 2026-12-15 the official macOS arm64 binary reported `grok 1.0.112 (87734434fd21)`. Under `env -i` with an isolated HOME and no xAI account, the model pointed at the local OpenAI-compatible test proxy through `XAI_API_BASE_URL`/`GROK_XAI_API_BASE_URL`, the exact production launch answered ACP initialize (protocol 1; load, list, resume and close, `promptCapabilities.image` `true`, `agentVersion` `1.0.112`, the same capabilities, `_meta` keys and commands as `1.0.104`), `session/new`, a prompt turn that reached the proxy model and ended `end_turn`, `session/list` (`updatedAt` and `_meta["x.ai/session"]`), `session/load` from a fresh process replaying the user and agent text, and `session/close`. Logged-out `grok models` still printed "You are not authenticated." Tool, approval, subagent and model-switch turns remain unverified on this release. |

Target/asset/descriptor unit coverage does not prove native or authenticated
behavior. Other-platform native behavior is not inferred from macOS ARM64.
Launch, approval and authentication policies are unchanged. Configured checks require isolated authorized fixtures, not ambient
credentials; a completed helper must not hide failed load, replay or teardown.

## Required Behavior

- Quota auto continuation uses declared reporting support and named-session
  readiness; it cannot infer support from a harness name or a generic 429.
  Missing, busy, retrying, queued or awaiting-input readiness never authorizes
  a send. An unavailable harness keeps an existing preference disableable, and
  an enabled due wait pauses with bounded rechecks. Stale runtime generations
  cannot persist or cancel current observations. See
  [Quota auto continuation](quota-auto-continuation.md) and the
  [capability matrix](../HARNESS_CAPABILITIES.md#quota-reset-auto-continuation).

- Existing chat interaction consumes the shared management snapshot, not a separate
  poller. It resolves the session's exact plugin ID rather than the default harness;
  a missing exact entry blocks only that chat, and unrelated harness changes do not
  reload it. Disabled, authentication-required, missing-runtime, unavailable,
  stopping, uninspected, unknown and missing-harness states block interaction. Ready
  setup with dormant, starting, active or degraded runtime remains routable.
  The plugin list reports a stopping runtime as ready, like a starting one, so the
  new-session chooser and the desktop bridge status never show a merely stopping
  harness as degraded; only a degraded or failed runtime is named in the desktop
  bridge status, with its hint. While a runtime is degraded by a status that needs
  the user, the hint the plugin reported with it replaces the generic degraded hint
  in the plugin list (seen by phone and desktop clients) and the harness management
  row (setup hints still win in the row). It clears on any status other than that
  degradation (restarting, ready, failed, stopping) and on a degradation that does
  not need the user. A failed runtime keeps the generic failed hint, because a
  plugin's failure message is a diagnostic for the log, not an instruction. Only
  a start failure the plugin explained in a sentence written for the user
  (`PluginStartException.userFacing`) also reports that sentence as the
  management row's `failureReason`: the harness list shows it as a second line
  under "Failed" (two lines at most; the row opens the detail page), fading in
  while the row eases its height, and the detail page shows it whole as its own
  row in place of the generic failed hint, which shows only for a failure without
  a reason. When the harness restarts or fails while the detail page is open,
  its status-card rows size and fade out or in while the rows and sections below
  glide; nothing snaps. A chat on that harness shows the reason under its
  unavailable notice in place of the generic hint, but only when the harness's
  setup is ready and its start failed; a setup that isn't ready keeps its own
  hint. The plugin list includes an enabled harness that failed to start
  (never as the default) and carries the same sentence as `failureReason`: the
  new-session harness picker reads "Failed · <reason>" on one line, and the
  desktop tray popover shows it in place of the generic hint. A failed or
  unavailable harness in the picker is never picked, but a tap on it opens
  harness settings instead of being ignored. Any other failure, and an older
  bridge, add nothing. The reason clears with the failed state.
- Only an authentication-required or unavailable block offers Check setup in a chat. It
  runs the same setup refresh command as harness settings' Check setup for the chat's
  harness, so a fix made elsewhere (a terminal login, a corrected gateway) clears the
  block; it does not authenticate. When the bridge refuses the command it falls back to a
  status read. Disabled and every other blocked reason omit that action. A first check failure
  remains blocked and keeps its original error for local diagnosis. Retained refresh
  errors show a warning without changing the last established decision. An older public
  bridge without management support keeps interaction available with an upgrade
  warning; a request failure is never treated as endpoint absence.
- Disconnect preserves an established block. Reconnect requires fresh connected
  management evidence before restoring positive availability, then refreshes session
  prerequisites before restoring blocked input. Setup evidence is advisory rather
  than continuous credential validation: a provider can still reject an admitted
  turn before a later management refresh reports the change.

- Registration is inert: it contributes CLI options and listing presence but starts
  nothing, and all registered harnesses appear in the snapshots. Setup inspection never
  installs, logs in, or starts a backend, reporting a bounded state and action hint
  without secrets or raw output.
- All setup checks of one harness together take at most 25 seconds, at start and on a refresh. After that
  its check has failed, the processes it still runs are ended, and the other harnesses aren't affected.
- When a harness check or another short harness command takes too long, what it started ends with it,
  for example the harness behind a wrapper script. A background service a harness shares with its other
  sessions keeps running: OpenCode's shared service, Hermes's gateway and Oh My Pi's daemon.
- A bridge start waits at most 5 seconds for the setup checks, then goes online. A harness
  whose check still runs is listed as being checked and stays the default if it was. Whatever
  needs it (a prompt, a new session, a duty) waits for the check instead of failing, and no
  harness is swapped for another. A late "ready" makes it usable without a restart; a late
  failure gives the same state as before. Ending the bridge ends the running checks' processes.
<a id="a-refused-sign-in-is-checked-again"></a>

- A refused sign-in is checked again, for every harness whose setup check looks at its login, because a harness
  can refuse one turn while its other sessions keep working with the same login. About 3 seconds after a
  refused turn the bridge checks the harness once, however many sessions were refused. Until then no card
  shows, nothing stops, running turns go on and new messages run.
  - Login fine: no card, and the harness keeps running.
  - Still signed out, or the check can't tell: the card shows and the harness stops.
  - Refused again within 5 minutes of a good check, by the same session or by one the harness doesn't
    name: the card shows and the harness stops at once, and no check runs by itself, since the check
    can't tell (an expired login). Another session refused in that time gets its own check. A setup check
    that ran for another reason, as on opening the harness settings, doesn't start those 5 minutes again.
  - The setup check of Copilot, DeepSeek and Hermes doesn't look at the login, so a refusal there shows the
    card and stops the harness at once, and only the user's own check or sign-in clears it.
- A harness its first check finds signed out, as at a bridge start, still reads as being checked until a
  second check about 3 seconds later. The bridge start doesn't wait for it; a message does. Only a second
  "signed out" shows the card. A message that waited for the second check runs once when the login is fine.
  When it isn't, the bridge refuses the message and keeps nothing of it, so it stays in the app as a send
  that failed, with Retry. A message the last bridge left unsent, and what Sesori and its agents have
  waiting, stays with the bridge as before.
- A harness found signed out is checked again after about 3 seconds and once more after 30, then left
  alone. Opening one of its chats checks it again. When it is signed in by then, the card goes without a
  tap and what Sesori and its agents have waiting is sent. A message of the user's
  that wasn't sent waits for Retry. A follow-up check that times out or can't tell leaves the card as it is.
  A gateway or cloud provider that refused its credentials isn't checked by itself.
- While a harness is being checked, harness settings list it under the enabled ones with "Checking…",
  its chats show "Checking <harness>…" in place of the message box, without a settings button, and
  Sesori's setup and the first screen say "Checking…" instead of offering an install. All move on by
  themselves when the check ends; a typed, unsent message and its attachments are back, and focus stays
  where the user is typing.
  A turned-off harness stays "Not inspected".
  Known limit: Hermes and DeepSeek are missing from the first screen until their check ends, so someone
  who has only one of them, and a slow one, sees install offers for some seconds before it appears.
- Host process spawning explicitly selects environment inheritance. Each harness
  retains its declared inheritance policy; an isolated launch must not receive
  parent variables again through either the OS spawn or ACP host adapter.
- Everything the bridge starts of a harness reaches addresses on this computer directly: with a proxy in its environment,
  `NO_PROXY` and `no_proxy` both hold the user's entries from either plus `localhost`, `127.0.0.1` and `::1`. `*` stays `*`,
  and without a proxy nothing is added.
- Plugin JSON child scopes select one directory segment without filesystem I/O, retain
  bare-file/reserved-name restrictions, and share the root's per-directory atomic-update
  lock owner across authentication and live hosting. An interrupted update leaves the
  last completed settings write readable.
- ACP output interception, when configured, bounds each raw partial line before decoding
  or logging. Consumed stdout/stderr never reaches logs; other bytes and useful diagnostics
  remain intact, including fragmented UTF-8, CRLF and EOF partial lines. Failures never echo
  payload text, and idle-stream interception must not delay cancellation or process cleanup.
  A failed interceptor detaches and tears down its process generation, including failures before
  any request; later requests fail immediately until a fresh connection is established.
  Without interception the existing ACP transport behavior is unchanged.
- Runtime resolution before start may resolve a suitable existing or managed binary but
  never downloads or mutates files, and failure there is non-fatal. Eligible descriptors
  resolve and start concurrently, and each settled descriptor closes its generation stream
  independently. The check for a second live bridge runs once, when the bridge starts, under
  the startup mutex; a harness start never repeats it, so a second bridge that appears later
  can't stop one. The persisted disable list is the only durable eligibility policy,
  with setup deciding blocked versus routable.
- Startup ensures the "No project" project (see `projects-and-sessions.md`) before any catalog hydration, import,
  debug route, or relay traffic, so the first hydration of every harness binds scratch sessions to it. A scratch
  root that cannot be created is logged and does not fail startup.
- Managed selection prefers the pinned target and otherwise takes the newest installed
  managed version still at or above the harness's minimum, so raising the target leaves
  the previous install usable rather than reporting the runtime as missing. A managed
  version below the minimum is never selected.
- Each setup or start check of a harness (its version, sign-in or model list command) may take 20 seconds, so a busy
  computer does not make a working harness unavailable. A stuck harness delays the bridge's start by up to 20 seconds
  per check; Hermes has two in a row. Windows' version check has 30 seconds and Antigravity's 90.
- Hermes is a direct-CLI harness with no managed install. Setup distinguishes a missing or
  pre-ACP binary, a Hermes Agent release below `0.21.4`, and missing model/provider
  configuration; startup revalidates the effective PATH or explicit `--hermes-bin` executable
  while preserving an explicit path as authoritative.
  A pending Hermes self-update does not stall the `hermes status` probe: the probe skips
  Hermes' launch-time update completion, which the `hermes acp` launch still runs; that
  launch waits up to 10 minutes for the ACP handshake so the update can finish.
  Provider setup remains an out-of-band Hermes CLI action, so authentication-required
  Hermes entries give local setup guidance rather than offering bridge-managed login.
- DeepSeek is an ACP harness with six-platform managed package archives. Its
  descriptor honors an explicit `--deepseek-bin` path before a compatible PATH
  release (`>=0.1.5`) and then a managed release at or above that minimum,
  preferring the pinned `0.3.2` target. An outdated explicit
  binary is rejected; an old or malformed PATH candidate falls through to managed
  selection. It performs bounded parseable-version and
  side-effect-free `check --state-dir` probes, advertises install only on a
  supported platform without an explicit path, and gives local DeepSeek
  provider/setup guidance. Managed installation verifies the immutable archive
  digest and preserves the packaged launcher with its bundled Node runtime. Startup
  validates standard ACP v1 plus DeepSeek extension protocol v2, owns one stdio
  child through the host process seam, degrades on an unexpected exit, lazily
  reconnects on demand, and shuts down idempotently without treating its own
  termination as a crash. Scoped-stop phone QA on unchanged published adapter
  0.1.4 verified that the bridge and native runtime survived atomic cancellation
  of an independently resumed child and its grandchild after #1379, and accepted
  a successful follow-up turn. That evidence does not requalify current managed
  target 0.3.2 or cover setup selection, crash reconnect, idle suspension/reap,
  bridge restart, desktop, or another platform.
- Standard ACP owns DeepSeek lifecycle, prompts, config options, and permissions;
  `deepseek/*` adds catalog, detached history, rename, questions, bounded statuses,
  and correlated sub-agent lifecycle on that same connection. Normal `DSH_HOME` remains the source
  of credentials (`.credentials.yaml` or the environment) and skills, but its session
  root is never scanned. Since adapter 0.2.0 (DeepSeek Harness 0.2.0-rc.2), provider
  settings live in `$DSH_HOME/profiles/sesori/cordis.patch.yml`; `settings.yaml` is
  ignored with no automatic import, and a custom provider `baseURL` must speak the
  Anthropic Messages API. The adapter initializes and loads only the application-owned
  `$DSH_HOME/profiles/sesori` profile at startup, so explicitly installed bundle and
  patch plugins run after restart, including after `dsh --profile sesori` rewrites the
  profile root; a pinned-graph fallback after that rewrite is a failure. The adapter
  resolves one immutable entry snapshot,
  then reapplies its pinned storage, telemetry, hot-reload, sandbox, approval,
  agent/sub-agent, and transport constraints. A failing optional profile plugin is reported
  on stderr and skipped while the rest of the profile runs; an unavailable or invalid
  profile, or a failing required row, falls back once to the pinned in-memory graph
  without changing active ACP sessions. Profile plugins are trusted local in-process code with access to prompts,
  files, credentials, Node APIs, and the network; this local trust grant does not
  extend to a future cloud or otherwise managed-trust runtime. Session, attachment,
  query, and spill mutations stay below plugin state, and session-local
  model/reasoning writes never modify user settings.
- Antigravity is an ACP v1 harness over Google's official proprietary CLI (`antigravity acp`). An explicit
  `--antigravity-bin` is authoritative; otherwise only the installed managed binary is used, never PATH (an
  `antigravity` there is usually the IDE launcher). Setup inspection runs bounded `--version` (exactly `1.5.29`)
  without initializing ACP, reports personal-auth readiness from token-file presence without reading it, and asks to
  "Log in from Sesori." when the token is missing. Login uses the pasted-code flow. Inspection never imports ambient
  credentials, opens a browser or downloads a runtime. Managed Install is explicit,
  available on macOS x64/arm64, Linux x64/arm64 and Windows x64/arm64, absent with an override, and preceded
  by Google terms/documentation guidance visible on the detail screen before installation. The overview download icon
  opens that screen rather than starting a download. Preparation, exact identity/version probing, login and live start use the same isolated profile/environment
  with parent inheritance disabled.
- GitHub Copilot is a standard ACP v1 harness launched as
  `copilot --no-auto-update --acp`. Setup keeps an explicit `--copilot-bin`
  authoritative, otherwise prefers a compatible PATH release (`>=1.0.78`) over
  a managed release at or above that minimum, preferring the pinned target.
  Version output must retain Copilot branding, and
  startup uses only the runtime selected during provisioning. Authentication is
  local and out of band; setup never reads credentials or runs `copilot login`.
  An unexpected owned-process exit degrades only Copilot, and demand reconnects
  it without affecting another harness.
- OpenCode health requires a JSON 200: `/global/health` for v1, or `/api/info`
  when the v1 route returns HTML or another invalid body. Each response retains
  at most 64 KiB; oversized bodies are rejected without consuming the remaining
  stream. A large v2 web UI response still permits the `/api/info` fallback.
  HTML-only endpoints and a booting `/api/info` 503 remain unhealthy.
- A reachable OpenCode 2.x server is detected through `/api/info` and selects the
  v2 adapter at 2.0.11 or newer; v1 retains its existing adapter. Below-minimum v2
  fails with an upgrade hint, never a downgrade recommendation. An owned runtime
  is stopped before refusal; an attached server is never stopped. Cancellation
  during the probe wins over refusal. Managed downloads target `2.7.0` via npm;
  first v2 launch migrates the native database one-way, while PATH v1 stays supported.
  Attach mode without a server retains degraded v1 recovery; a later-started v2
  server requires a bridge restart to select its adapter.
- A managed OpenCode start first looks for OpenCode 2's shared background server:
  `<XDG_STATE_HOME or home/.local/state>/opencode/service.json`. It uses that server
  when `/api/info` answers `200` for the registered pid at 2.0.11 or newer. Like
  OpenCode's own client, it connects to whatever host the file lists, using the
  file's password, with no loopback or tunnel check. The URL must be `http` with
  an explicit port and no path beyond `/`; a wildcard host is dialled over loopback.
  - **Attached:** the server is never owned, signalled, restarted or interrupted,
    and diagnostics report `mode: shared` without the password. A private server
    orphaned by a replaced bridge is still reclaimed first.
  - **Not usable:** a missing, corrupt or non-`http` registration, or a booting,
    failed, foreign, unreachable or too-old server, logs the reason. The bridge
    then runs `<binary> service start` with the selected runtime (the PATH CLI
    when it meets the minimum, otherwise the bundled runtime). It waits as long
    as OpenCode's own 120-second start wait, a bridge shutdown stops the
    command, and the bridge attaches to the service it
    registers exactly as above. The service is OpenCode's own detached process:
    it keeps running after the bridge stops, as one started by the TUI does, and
    `opencode service stop` stops it.
  - **Private fallback:** the bridge spawns a private server as before, with one
    log line, when the selected runtime is OpenCode 1, when
    `opencode service get disabled` prints `true` or cannot be read, or when the
    start fails, times out or still leaves no usable service. Known limitation: a
    service started later on the same database can resume that private server's
    in-flight turns.
  - **Service drops or moves:** when the shared service stops answering, the
    plugin fails unless the service answers again within the 5-second debounce. At
    start after discovery it shows degraded during that debounce; after a lasting
    event-stream disconnect it goes from ready straight to failed. The bridge retires that generation, and the next request
    starts a fresh one that runs discovery and, if needed, `service start` again,
    so it re-attaches wherever the service now listens. In-flight requests during
    that window fail once. A failed or over-budget cold start on the shared
    service ends the same way. Attach and private servers keep degrading and
    retrying the same address.
  - **Sharing off:** with `--opencode-no-shared-service`, an explicit
    `--opencode-bin` or attach mode. None of these runs an OpenCode `service`
    command. `--opencode-port`, `--opencode-host` and
    the password flags do not turn sharing off; they shape only the private
    fallback server, and a degraded private start reports `mode: managed`.
    `--opencode-no-password` is logged and ignored when the shared service is
    used; a private OpenCode 2 server whose `--version` is readable fails at
    once, before spawning, with an error naming the flag, because OpenCode 2
    always requires a password; the app shows that error under "Failed". An unreadable version keeps the OpenCode 1 path.
  - **Rediscovery:** the next plugin start looks for the service again.
- Pi and Claude Code report degraded when their binary fails to spawn and ready
  on the next successful spawn. A spawn that fails because the session's
  recorded folder no longer exists (for example a deleted worktree) fails only
  that session's request with a typed "folder no longer exists" error and leaves
  plugin health unchanged; the local log keeps the path.
- The bridge log records each plugin entering degraded (warning, with the
  degraded status and hint) and returning to active (info), once per transition.
- A managed harness whose first handshake stalls does not hang bridge startup.
  Codex and OpenCode wait a bounded 15 seconds for that cold start: succeeding
  within it reports connected, failing within it reports degraded, and exceeding
  it starts the harness degraded while the cold start keeps running in the
  background, where a later failure is logged rather than surfacing as an
  unhandled error. OpenCode skips the bounded wait whenever it holds no server
  handle — its attach probe found nothing reachable, or managed provisioning
  produced no runnable binary — and instead reports degraded immediately and
  retries the cold start in the background, because a cold start against a
  server that is not there has no bound of its own. An abort observed after the
  cold start still rolls back everything the start acquired.
- Codex setup inspection classifies a bounded `codex login status`: "Not
  logged in" is authentication-required; a zero exit with any "Logged in
  using …" mode (ChatGPT, access token, personal access token, Bedrock,
  workload identity) or the 0.167 API-key wording "API key configured - …" is
  ready; anything else is unknown without echoing the output. Failure signal:
  an API-key login on the managed runtime shows "Codex authentication could
  not be determined" and blocks the plugin.
- Grok Build is a direct-CLI ACP v1 harness with no managed install. An explicit
  `--grok-bin` path is authoritative; otherwise setup uses `grok` from PATH and
  requires version `1.0.5` or newer. Setup inspection and pre-start resolution
  run bounded `--version` and `models` probes, and setup then asks for ACP
  `initialize`: they never read credentials, authenticate, invoke login or
  create a session. A listing that reports not being authenticated is
  authentication-required carrying the resolved version, a listing that cannot
  be run is unknown, and so is a release whose `initialize` answer the plugin
  can't read: it never shows as ready. Grok Build 2.0 (since 2026-11-30, the
  1.x CLI joined with Cursor's) lets only one process open a session, so its
  history is replayed on the process that holds it. 2.0 also installs a
  `cursor-agent` command when that name is free; Cursor's setup then says so
  and points to Grok Build or `cursor-agent update --channel cursor`. Startup launches exactly
  `--no-auto-update agent --no-leader stdio` through the host process seam and
  accepts only advertised headless authentication. Interactive-only
  authentication becomes local-login-required without invoking it. An
  unexpected exit degrades only Grok, demand reconnects it, and owned shutdown
  remains idempotent and is not reported as a crash. Exit cleanup publishes
  cancellation and idle for every running Grok child, clears autonomous-root
  holds, then clears tracker state and releases a deferred root idle. Corrected
  production-composition QA after PR #1429 kept the same runtime usable through
  named-child cleanup, already-finished handling, full-stop settlement, and
  fresh-session dispatch. Phone setup separately verified source bridge health
  and relay connection before UI automation failed to start; this is no visible
  lifecycle claim.
- Pi and Oh My Pi are registered harnesses with managed installs where a platform
  archive exists and explicit `--pi-bin`/`--omp-bin` paths stay authoritative. Pi
  sessions always launch with `--approve` (project-local Pi settings, extensions,
  skills, and prompt templates are trusted without prompts); OMP launches `omp acp`
  without an approval-mode override, leaving approval behavior to OMP. Provider login
  for both happens locally, never from the phone.
- Pi setup inspection follows its version probe with a bounded `--list-models`
  run in the same environment. A listing that reports no available models is
  authentication-required carrying the resolved version, any other listing is
  ready, and a listing that cannot be run is unknown rather than ready. The
  probe never starts a backend, opens an RPC session, or invokes login, so a
  managed install with no provider credentials stops being reported as ready
  and stops offering start.
- OMP setup inspection follows its version probe with a bounded `models --json`
  run in the same environment. Only a listing that parses and reports an empty
  model array is authentication-required; an unparsable or non-zero listing
  leaves setup ready, because supported releases predate that flag and a
  working older install must not regress. A listing that cannot be run at all
  is unknown.
- Muse Code runs on `muse serve` behind an in-process ACP adapter, with six-platform managed direct-binary installs. An
  explicit `--muse-bin` path is authoritative and removes Install; otherwise setup
  uses a managed or PATH `muse` of `1.4.28` or newer. Setup inspection follows the
  version probe with a bounded `muse usage --json`, which starts no session. Output
  containing "not logged in" is authentication-required with the hint to run
  `muse login` on the bridge machine; any other answer leaves setup ready, and a
  probe that cannot run is unknown. Logged out, `muse serve` still starts sessions
  and lists models, so session creation and discovery succeed; the first turn fails
  with the `muse login` hint (ACP `auth_required`) and a "Muse Code needs a login"
  toast. Sesori never runs a Muse login flow. Phone login is not implemented. Checked
  live logged out with a custom endpoint, not with a signed-in account.
- Backend `tui.toast.show` SSE events render through the backend-neutral toast
  surface, presented with the design-system popup alert on the root navigator's
  overlay. Session-attributed events appear only while that session's detail
  route is on top, or while the home shows it as Sesori's chat; unattributed events remain app-wide. Every accepted toast
  is a new effect (equal repeated guidance included), toasts with no renderable
  text are dropped, and unknown variants degrade to info.
- Listings order by display name case-insensitively with the identifier as tie-breaker,
  and the default is the preferred harness when selectable, else the first selectable.
  `GET /plugin` lists the selectable harnesses plus any enabled harness an operation's
  authentication failure blocked, marked with `failureBlock`, state `unavailable` and its
  setup hint, from the shutdown that failure starts until a setup check no longer finds
  the login or access refused; it is never the default. A harness that setup inspection
  alone blocked stays out.
- Client-owned branding maps recognized built-in harness ids to their stable names and
  theme-specific artwork. Hermes renders as `Hermes Agent` with its light or dark
  NousResearch logo, Pi as `Pi` with its official glyph, and Oh My Pi as `Oh My Pi`
  with its official icon. DeepSeek renders as `DeepSeek` with its official
  theme-independent brand-blue whale mark. GitHub Copilot renders with its
  Primer interface icon in black or white for the active theme. Grok renders as
  `Grok Build` with xAI's dark mark on light UI and light mark on dark UI.
  Muse renders as `Muse Code` with its light or dark mark for the active theme.
  Surfaces without recognized metadata retain the generic icon and raw-id
  fallback.
- Harnesses start on demand unless eager; a transient one may suspend after a confirmed
  idle window and a resident one never does, and idle timeouts survive restart. With no
  configured default or per-harness override, every harness uses the bridge's 45-minute
  fallback. Enable, disable, restart, and refresh are offered only where declared, with
  enable persisting eligibility, re-inspecting setup, then starting when ready.
- Session-open plugin warm-up always runs and has no setting: the bridge starts the plugin
  owning a session when a client begins viewing that session, including Sesori's chat, so
  the open profile's orchestrator harness starts when its chat comes on screen. Loading
  the session screen never waits for warm-up, and warm-up never stops an already-running
  plugin; ordinary residency and idle-suspension policy still owns shutdown, so an idle
  harness can still be suspended while its chat stays open. The current app and CLI offer
  no warm-up switch. A
  `warmUpPluginsOnSessionOpen` key left in `config.json` is ignored and dropped at the
  next settings write. For v1.16 apps the bridge still reports the setting as on, and
  answers their switch with on without storing anything.
- A resident harness that keeps the idle-timeout capability (Claude Code or Pi) reports
  the configured timeout instead of zero and consumes it internally through the host.
  Each plugin reaps its idle per-session CLI/RPC child process after that window and
  transparently resumes it on the next prompt, so the settings knob stays effective
  without a competing whole-plugin suspension timer. A runtime timeout change
  immediately re-arms each currently idle session from the change, while busy
  sessions pick it up at their next idle transition; no timeout invalidates the
  existing idle timer and keeps the child resident.
- A harness generation cold-started solely because catalog snapshot import fell back
  to the live plugin path, or solely to discover session options, uses a transient
  idle residency cap of five minutes.
  A shorter positive configured timeout stays shorter and a non-positive timeout
  stays disabled. Any ordinary plugin acquisition, explicit/eager start, session
  warm-up, or session operation monotonically promotes that same generation to its
  configured normal residency and immediately re-arms applicable idle ownership;
  importing through an already-running or starting generation never changes its
  profile. This policy controls post-use idleness only: it is not an import,
  enumeration, server-start, or publication deadline.
- A Claude session whose CLI scheduled a `ScheduleWakeup` loop wakeup is not reaped
  before the wakeup fires (the in-process timer would die and `--resume` cannot rearm
  it); a wakeup that never fires stops deferring one idle window past its fire time.
  The wakeup-fired turn the CLI starts on its own is surfaced busy, then idle on its
  result, and abort interrupts it like any enqueued turn.
- A Claude session with a running background task (sub-agent, shell, or workflow the
  CLI reported) is busy for lifecycle purposes: the idle reap does not arm, the plugin
  work state stays busy so a safe stop or suspension refuses, and only a forced stop, a
  full-scope session stop, delete, or process exit ends it. A main-agent-only stop
  keeps the process resident for its tasks. A shell left running after the turn
  keeps the process this way while the session's status reads idle.
- A signed-out Cursor shows `Run <full path>/cursor-agent login in a terminal on the
  computer running Sesori`, in setup and when a chat can't start because Cursor refuses its
  login or can't open a browser to sign in (a server). Before Sesori starts Cursor it asks `cursor-agent status`; if
  that prints "Not logged in", no sign-in page opens on the computer and the message fails at once. No clear answer within
  5 seconds starts Cursor as before. Unless the answer was a clear "signed out", so also after no answer, Sesori asks
  again after 10 minutes at the earliest. A copy Sesori installed isn't on the PATH, so the command must run as shown; a path
  with spaces is quoted (after `&` on Windows, for PowerShell). Cursor checks its login over
  the network: without a connection it stays signed in for Sesori, and the next message tries
  again.
- Cursor keeps its process resident through the held-open root prompt and its
  running native sub-agent children, background ones included.
- A busy harness conflicts explicitly, forcing needs confirmation and is sent once, the
  snapshot changes only on real content change with a new token, and a terminal failure
  removes only that harness's routing and new-session choice.
- Deliberate bridge shutdown enters each live harness's lifecycle shutdown before closing
  its transport directly. Stdio transports close child stdin before graceful termination
  and bounded force-kill. Managed runtime monitors disarm before transport or process
  teardown, so a clean owned-runtime exit is neither reported nor restarted as a crash.
  Three paths stop an owned Codex or OpenCode runtime: the shutdown stop, stale cleanup
  after a crash, and the cleanup of a newly spawned child after an aborted start or a
  failed record build. On each path, if the graceful request fails or finds the process
  already gone, the stop skips the grace wait and goes straight to its force checks.
  Windows `taskkill` without `/F` fails this way for a windowless console process.
  On the shutdown stop and the new child's cleanup the bridge holds the child's handle, so
  the grace wait ends as soon as the runtime exits; a shutdown with Codex and a private
  OpenCode server active finishes in well under a second. Stale cleanup has no handle;
  when a graceful request reached a stale runtime, or the batch of requests timed out,
  it polls the process table every 100 ms and ends the wait once every signalled
  runtime is gone, still capped at the grace period before survivors are force stopped.
  On macOS and Linux, an owned Codex or OpenCode runtime is stopped on shutdown and
  reclaimed by stale cleanup after a crash in every launch shape: a native binary, an
  npm `#!/usr/bin/env node` shim (`ps` shows `node <shim> <args>`), and a launcher
  that execs its native binary in the same pid (`ps` shows `<native> <args>`). A
  record matches a live process by pid, start marker and the spawn arguments at the
  end of its command line. A shim or exec'd child that an earlier bridge release
  already leaked stays running: that bridge deleted the record when the match failed.
  Windows has no start marker and launches the runtime through `cmd.exe`; its
  matching uses the pid and executable path only and is not covered by this guarantee.
- On Windows, every backend runtime the bridge spawns (Codex, OpenCode, Claude, Pi
  and the ACP harnesses) starts inside one kill-on-close job object, so the `cmd.exe`
  the bridge launches it through and the runtime the shell starts are in the job
  before they run; they and their descendants end when the bridge exits, crash
  included. The job allows breakaway, so a descendant a runtime starts with
  `CREATE_BREAKAWAY_FROM_JOB` leaves the job and survives. Short commands stay out of
  the job, so the shared OpenCode 2 service that `opencode service start` detaches
  keeps running. Starting inside the job needs Windows 10 1607 or later. If it fails,
  older Windows included, the bridge logs the Win32 error, starts the runtime normally
  and binds it right after; a runtime the shell launched before that bind, or one
  whose bind fails too (also logged), may then keep running after a bridge crash. The
  `bridge-windows-tests` job of the hourly release proves that a runtime `cmd.exe` starts inside
  the job ends when the bridge process is killed, that the in-job start gives the same
  stdin, stdout, stderr, working directory, environment, arguments and exit code as a
  normal start, with an explicit variable replacing the parent's whatever its case,
  and that a late-bound process ends when the process holding the job exits while an
  unbound one survives.
- On macOS and Linux, stopping a running backend runtime (bridge shutdown or plugin
  restart) signals the runtime and every process descending from it at that moment,
  detached ones included, so tool commands and helpers it started end with it. Oh My
  Pi's shared helper (the per-user `__omp_worker_daemon` from 19.0.0, the per-project
  `__omp_worker_daemon_broker` and the tiny and mnemopi shared workers before) is
  spared with everything under it, whichever `omp` spawned it: it serves terminal
  sessions too, keeps named `bash` services running until `omp ps stop`, and exits on
  its own once idle. Hermes's shared gateway (the process with `--idle-exit`) is spared
  the same way: the user's own Hermes turns run in it. On Windows both harnesses start
  outside the job object and their stop force-kills each non-helper process from a
  `Win32_Process` snapshot instead of
  `taskkill /T`; the `bridge-windows-tests` job of the hourly release proves the tool command
  ends and the helper survives. Short commands keep
  root-only signals, so the detached OpenCode 2 service survives. Failure signals:
  after a bridge SIGTERM mid-turn, `ps` still shows a tool command reparented to
  init, or a terminal `omp` session loses its daemon or services.
- On macOS and Linux, a harness process whose bridge died without stopping it (a crash
  or `kill -9`) ends at the next bridge start, before any plugin starts or resumes a
  session. The bridge records each harness process in `harness-processes.json` in its
  data folder before using it and drops the record when it exits. At start it ends a
  recorded process, with every process descending from it, only when its pid, OS start
  time and program all match the record and the bridge that started it is gone: first
  gracefully, after 10 seconds by force. The harness process ends before its commands,
  because one that sees its command end first carries on its turn: it then takes in a
  message the resumed session gets again. What it leaves behind ends the same way, by
  force after 2 seconds. Shared helpers and what runs below them are spared as above. It
  reads the process table up to three times when that fails, and the bridge start waits at
  most 20 seconds; what is left goes on in the background. Anything else is left alone with
  one log line: a reused pid, a missing start time, a process of a bridge that still runs, and
  processes no bridge recorded, such as Claude Code in a terminal in the same folder. A
  bridge with another data folder never sees the records. After a time zone change the
  start time reads differently, so the process is left alone too. A corrupt list counts
  as empty and is replaced. Failure signals: after `kill -9` of the bridge mid-turn and a restart, `ps`
  shows two processes for one session, a message sent before the kill arrives twice, or a terminal harness session ends.
- When such a process outlives even the forced stop, a prompt, command, process start or automatic compaction of a
  session of the same harness in the same folder tries once more to end it, waits at most 8 seconds,
  and is refused while it still runs: "Claude Code is still running in this folder from
  before Sesori restarted, and it couldn't be stopped. Try again in a moment. If it keeps happening,
  restart the computer Sesori runs on." Nothing reaches the harness, and the message stays with
  Retry and Remove. Opening the session is not held up. A process seen running whose end isn't
  confirmed within those 8 seconds refuses the prompt too; the attempt goes on in the background and
  a retry joins it. When the process can't be checked at all, or is no longer the recorded one, its
  record is dropped and the prompt goes on. This covers Claude Code and Pi, which run one process per
  session in its folder. The other harnesses share one process that runs in the bridge's own folder,
  so only the bridge log names one that did not end. The first prompt of a new session and side questions are not checked. Failure signals: a second process starts next to one that
  did not end, a refused message is lost, or a process Sesori did not start blocks a prompt.
- The shared Codex app-server starts with `--ws-auth capability-token` and a new connection key each time, and the
  bridge connects with that key. Both pins above support it. Failure signal: Codex starts, then stays degraded.
- Codex keeps its long-lived app-server connection active with a local in-memory RPC;
  idle keepalives never trigger remote model discovery, and stop when the plugin is disposed.
  Codex PATH installs newer than the managed target (0.162.1, and 0.169.0 under API-key
  auth) exit on its own (code 0) when idle despite the keepalive, after a time that
  varies: 5 to 20 minutes on 0.162.1, and on 0.169.0 from about 31 idle minutes for the
  first app-server down to seconds or a couple of minutes for one started for one turn. The bridge treats a clean exit after startup as a stop: the harness
  reports dormant, not failed, while and after the generation is torn down, so an open
  chat stays usable and the next request starts a fresh app-server. A nonzero exit, a
  clean exit before startup completes, a terminal plugin failure, a failed teardown,
  or a failed start still reports failed. A connection refused because the app-server
  exited fails only that connection attempt and is logged; it never crashes the bridge.
  A root remains busy for lifecycle and safe-stop purposes while any tracked
  child turn runs, even after the root's own turn completes. Lifecycle-wide
  interruption snapshots active roots, children, pending turn admissions, and
  pending input, then starts an exact per-thread interrupt for every selected
  session; native terminal notifications settle status without synthetic idle.
  Thus safe stop continues to refuse tracked descendant work, while forced stop
  drains that work through the same owned transport before teardown. Disconnect
  first cancels every open inline child tile, then clears connection-scoped
  child state and emits visible idle cleanup for both a provisional child and
  its effective root before resetting work state. Already-terminal tiles retain
  their child-derived state.
- Codex session metadata uses the top-level `model` and `model_provider` values from
  `~/.codex/config.toml` when durable rollout metadata omits them; rollout metadata
  remains authoritative when present.
- A new Codex thread sends the chosen `model` but never a `modelProvider`, so it
  runs on the provider Codex resolves from its own config and profiles. Codex
  0.166.0 to 0.167.x rejects every prompt on a thread whose provider differs from
  that one (`modelProviderMismatch`), so on such a PATH install a failure here
  shows as a new session whose first prompt errors with "This chat uses X, but
  your current provider is Y".
- Interactive authentication is optional per descriptor. A capable harness owns its
  backend process and credentials, exposes only a safe challenge and sanitized terminal
  state, cancels cooperatively, and settles process cleanup before the operation ends.
- When a harness reports a failed sign-in, an error ends it, or it ends without a result, the app reads "The sign-in
  didn't work. Try again." for every harness, and the reason is only in the bridge's log. Two cases keep their own text:
  a credential on the computer that takes precedence, and a finished sign-in whose setup isn't ready or can't be checked.
- Shared management metadata advertises authentication independently and reports idle,
  in-progress, or fail-closed unknown state. Device-code and pasted-code challenges remain request-scoped;
  only sealed completed, failed, or cancelled progress enters the global SSE stream.
- Cursor and Grok Build sign in through a link (`linkAuthentication`, in place of `authentication`). The app opens the
  page at once, shows "Sign in on the page, then come back here.", "Open the sign-in page again" and Cancel, and for
  Grok Build also which site the page is on. A code the tool prints is shown to compare, never to type. Nothing comes
  back through the app: the tool's own login command waits for the approval, and after it ends the setup check decides
  whether the sign-in worked.
- The bridge takes only an HTTPS link on cursor.com or, for Grok Build, also accounts.x.ai. The link and the code
  are never logged; a failed command's output is, without links, codes and long opaque values. The command gets 60 seconds to print a link and 10 minutes in all;
  cancelling, a time limit and a wrong link end it.
- Apps that don't know `linkAuthentication` keep showing the command to run on the computer.
- Management snapshots report the display-ready version of the exact usable local
  runtime selected by each harness's existing inspection precedence. Older bridges and
  configurations without a selected versioned local runtime omit it; the mobile harness card
  shows a Version fact only when the bridge reports one.
- The bridge exposes explicit plugin-scoped start and cancel routes. Duplicate starts join
  the active operation, management commands conflict while it runs, cancellation settles
  upstream cleanup, and setup reinspection remains authoritative before normal startup.
- Client authentication orchestration accepts only absolute HTTPS challenge URLs, retains
  challenge data ephemerally, and opens the browser only after the user asked for the sign-in or the page.
  Start and cancel response loss remain uncertain; terminal SSE is presented only for an
  operation this client started, then triggers an authoritative management refresh.
- Browser challenges require a current client, exact loopback callback-shape validation, and one-shot redirect
  submission; unknown challenges fail closed with update guidance.
- A start says whether the app passes a browser return on (`acceptsBrowserReturn`). Older apps don't send it and keep
  getting a code. A harness that can't start its browser sign-in may answer with a code instead.
- When the app can't go on with a browser sign-in, such as when the callback port is taken, it asks for the way with a
  code by itself (`POST /plugin/:id/authentication/use-code`). The bridge replaces the running attempt for the same
  login; the replaced one reports no outcome and a cancellation meanwhile wins. A later request returns the same code; a
  second one during the switch gets a conflict. When the bridge has no such way (an older one answers 404), the sign-in
  is cancelled. No log or error text holds the return address.
- Codex signs in through the browser: sign in, and the page leads back to Sesori without a code to copy, for the
  computer's login, "Sign in again" and added accounts. The bridge passes on only a return with this sign-in's exact
  address and state, once, directly to Codex. When Codex answers with its own local page, the bridge opens that page
  too. When that doesn't finish the sign-in, the app goes on with a code.
- Claude Code signs in the same way on macOS and Linux bridges, with a pasted code as the way out; see
  [Claude Code authentication](claude-code-authentication.md).
- While a browser sign-in waits, the sheet and the first setup screen offer "Open the sign-in page again" and "Use a
  code instead". Closing the page on the phone keeps the sign-in open and says so; it used to cancel it. On the
  computer the page is in the user's browser, so Sesori can't tell that it was closed.
- Pasted-code challenges carry only an absolute HTTPS sign-in URL. The client and
  `POST /plugin/:id/authentication/code` apply one neutral code rule (trimmed, non-empty, at most 512 characters, no
  whitespace or control characters), so the client keeps an invalid code editable instead of sending it. Redirects
  and codes share one continuation per operation: a second submission is `alreadySubmitted`, and a continuation of
  the other kind is `wrongKind` without consuming it. A code the plugin rejects ends the operation with terminal
  failure, and the remote failure text stays generic. The code and URL never enter logs, snapshots, or SSE; the one
  accepted exception is a malformed successful challenge body from a defective bridge, kept in the local client
  parsing error as for the other challenge kinds.
- Authentication ownership and challenge state are fenced to the current connection epoch
  and bridge identity and clear on reconnect, identity change, or disposal. External
  operations still update shared management metadata without claiming local presentation.
- Browser start/retry/cancel requires an opaque owner bound to the bridge connection and provider/MCP purpose.
  A different owner receives busy without replacing the active callback listener. The blocked provider challenge remains
  visible with “Finish the current sign-in first” and an explicit retry; it neither cancels the other flow nor queues consent.
  Scoped cancellation/disposal cannot close another owner's listener. Local direct browser flows retain ownership until
  native settlement or the existing five-minute expiry; pending listener cleanup retains ownership until closure completes.
  Provider disposal waits for owned listener cleanup already started by settlement or connection invalidation.
  Cover provider-then-MCP and MCP-then-provider overlap, foreign retry/cancel, surviving callback delivery, and busy retry.
  The shared sign-in sheet eases height changes between retry, browser progress and terminal feedback; reduced motion
  presents the same states directly. Native recordings should show no abrupt layout snap during retry or cancellation.
- Mobile and desktop show login only for authentication-required harnesses that declare the
  capability, on "This computer's login" in the harness's Accounts section
  ([harness accounts](harness-accounts.md)). The shared sheet's title names the harness. Its
  device-code variant keeps anti-phishing guidance and the
  selectable/copyable one-time code visible, opens the external browser only on explicit
  intent, and separates sheet dismissal from cancellation. One tap on "Copy code to clipboard and
  open secure website" copies the code, then opens the browser. When the copy fails it still opens,
  and the sheet says under the code that it wasn't copied. The button's text wraps, never cut or
  shrunk, at 320 pt and 2x text. Only one harness authentication
  flow can start at a time; an uncertain cancellation challenge can be reopened from its
  login's row. Terminal progress closes the sheet and refreshes setup.
- The shared sheet's pasted-code variant names the harness by display name, keeps the same
  anti-phishing guidance, opens the sign-in page only on explicit tap, and submits one code.
  After submission it waits for terminal progress. A code the neutral rule rejects stays
  editable with a hint, and a lost or failed submission response stays editable for a
  resubmission that either lands or reports the code as already submitted. Dismissal keeps
  the operation, which its harness row reopens.
- Any import that some or all harnesses failed also raises the
  lists' shared alert naming those harnesses by their display names; the bridge's message for
  each is logged locally.

- Mobile and desktop share a grouped overview (Needs attention, Enabled, Not installed,
  Disabled) and URL-addressable `/settings/harnesses/:pluginId` details. Registry order is
  retained within groups; empty groups disappear. Installing entries belong to Not installed;
  genuinely disabled entries belong to Disabled; only ready dormant/starting/active entries
  are Enabled. Degraded remains attention even though its separate scan capability is routable.
  A stopping harness belongs to Disabled — where a toggled-off harness settles — and keeps its
  `Stopping` status there instead of jumping through Needs attention while it drains.
  A harness that changes group closes in the section it left while opening in the section it
  joined, and an emptied section closes with its last row rather than disappearing under it;
  reduced motion keeps the same result without the transition.
- A harness below the minimum version (`runtimeOutdated`) reads Needs an update with the warning dot, in the overview and
  on its page, where the setup hint stays. When the bridge reports a `newerRuntimeVersion`, the page's Version row adds
  "‹version› is available." and "Update it the way you installed it." below the label; the row eases to its new height.
  The overview never shows that line, and there is no button, badge or push for it. An older bridge omits the field, so
  nothing shows.
- Harness names and the separate download target open details without starting installation;
  detail installs only from its "Install ‹harness›" button. The page shows any setup hint the
  bridge sends, without reading its text. The harness's plugin sends none when it isn't installed and
  Sesori's own install is all there is to do; it sends one where Sesori can't install the harness, or
  when there is more to know first (Antigravity's terms, a bridge that needs a newer runtime). Switches send
  actual enable/disable intent and retain the bridge's
  known enabled preference while blocked by setup or another operation; unknown runtime
  has no inferred switch. A harness whose runtime is not installed shows its switch off and
  unavailable in whichever section it sits, and sends nothing. Its status reads Not installed,
  or Installing while an installation runs. Its stored preference is untouched and reappears
  once the runtime is installed. A tap on a switch, on the detail install button or on the
  default timeout that can't run right now changes nothing and says why in a toast: install the
  harness first, or wait for the install, the running action or the open sign-in. The overview's
  download target always opens the details. A pending toggle replaces only that harness's switch with an
  in-place indicator in the same 64×44 slot; the list and unrelated harness toggles stay
  usable. Each harness retains its own pending action, failure or safe-conflict confirmation
  across refresh and overview/detail navigation. Same-harness commands, overrides, installs
  and authentication cannot conflict locally; a global timeout update excludes pending
  harness actions/confirmations in both directions. Independent results never erase a peer's
  feedback, and dismissals apply only to the displayed attempt. Local authentication
  ownership releases on terminal progress even if reconciliation fails and retained
  metadata still reports in-progress; that metadata never proves success or blocks retry.
  Remote conflicts and uncertain retries remain explicit failures. An owned retained
  challenge can reopen, except while a global action is pending. Retained installation
  or authentication alone does not prevent editing the global idle-timeout setting.
- Force conflicts can auto-open only on an uncovered flow. Additional conflicts retain a
  named Review action on their harness, within a single grouped surface on both overview
  and detail; Review opens the existing confirmation without sending force. No stacked
  dialogs or automatic queue: confirmation and cancellation
  require the exact current attempt, and loading, identity replacement, unsupported/failure
  reset and close fence old completions and sheet callbacks.
- A harness's status is one row that says whether it can be used. "Ready to use" with a green dot
  means set up, on and free. A dormant harness reads the same, since the bridge starts any enabled
  harness when a task needs it. "Working" with a breathing green dot means reported busy session
  work, not merely an active runtime. Every other state keeps its own words and is never green: "Not
  installed", "Installing", "Checking…", "Not signed in", "Starting", "Stopping", "Needs attention",
  "Failed", "Blocked", "Disabled", and "Unknown" when the bridge can't tell whether a running harness
  is free. After an install the status goes from Installing through Checking… to Ready to use by
  itself; "Check setup" is never a needed step. The overview uses the same words. Its entries that are
  ready to use have no subtitle section; disabled entries also omit it unless their runtime is not
  installed. Installation/setup problems remain visible on eligible entries. Global timeout is last;
  its value remains visible but not editable during per-harness commands, and only its own all-harness
  update shows progress.
- Detail reports only the status and a known version, never a fabricated session count.
  Missing runtime has setup/install content rather than operational actions. Unknown and
  externally managed capabilities remain honest. Individual timeout inheritance, custom
  minutes and no-timeout are all available through the timeout editor.
- Fixed requirement: Claude Code's settings page installs it directly, with Anthropic's official
  installer, on phone and desktop, as the first setup does. Never remove it, hide it or replace it
  with a command to copy.
- One flow-owned cubit and transient-presentation owner survives overview/detail navigation.
  Opened from Settings, overview and detail show only left Back: detail returns to overview,
  then overview returns to the same Settings page. Opened modally from New Session,
  overview shows only right X and detail shows left Back plus right X. Detail Back retains
  the overview flow; X from either page dismisses only the harness modal, preserving the
  same New Session page and draft. In the mobile app (desktop has no harness routes and
  opens the Settings window on Bridge with its Harnesses page instead), direct detail links
  construct overview ancestry without creating an unrelated Settings page, and links without an opener fall back to
  the signed-in home. Removed IDs show an unavailable detail, not another harness.
  Authentication and force sheets belong to this flow and leave with it; sheet dismissal
  remains distinct from cancelling authentication. Safe lifecycle conflicts still authorize
  force confirmation, never an install retry.
- Shared cards use surface2 on overview and detail alike, on phone and desktop. On the phone
  they have a 26px radius, 16px page/section gaps, 68px minimum overview/action rows and 52px
  minimum detail facts, growing at larger text sizes; desktop keeps its pointer cards' 12px
  radius and 44/56px minimum rows. Switches keep their
  64×28 visual track inside an independently tappable, labeled 64×44 target; padding taps
  toggle rather than navigate. Overview groups omit dividers and default badges.
  Unsupported automatic-update and install pause/stop controls
  are hidden rather than simulated.
- Account email (the other account rules are in [harness accounts](harness-accounts.md)): on a harness with added
  accounts, each login's email shows as secondary text under its
  name. The harness settings rows show it under "This computer's login" and under each added account. The
  agent page and orchestrator account chooser show it under each choice, the computer's login included.
  The label (for example "Codex (Work)") never changes, and an email equal to the label is not repeated.
  - The email comes only from what the harness keeps on the bridge machine, never from a network call.
    Codex reads the `email` claim of `tokens.id_token` in `auth.json` in the computer's `CODEX_HOME`
    or the account's home. Claude reads `oauthAccount.emailAddress` from `.claude.json` (in
    `CLAUDE_CONFIG_DIR`, else the home directory) for the computer's login only. Claude accounts
    added with `claude setup-token` keep no email, and Cursor has no accounts. No token is logged
    or sent; only the email reaches the snapshot.
  - A login without an email (a keychain or API key Codex login, a missing file, a token without the
    claim) shows no secondary text. A harness that is not ready shows no computer email.
  - The bridge reads the emails again when the added accounts change, when a harness becomes ready,
    and when a sign-in completes, for an added account or the computer's login. A failed sign-in does
    not re-read them.
  - A failed read shows no email and logs a warning with the harness, the login, the error and the
    stack. A parse error's source text is dropped from the log, because it could quote the login file.
  - Both wire fields (`HarnessAccountSummary.email`, `PluginManagementMetadata.computerAccountEmail`)
    are optional: an older bridge omits them and the app shows no email.

## Regression Levels

| Level | Additional coverage |
|---|---|
| L1 Smoke | A started bridge inspects every registered harness and publishes a coherent management snapshot with each harness's setup state. A ready fixture has a selectable default; a fixture with no usable harness has zero selectable entries and no default without failing startup. Automated client projection covers the exact session harness for ready/routable versus disabled, setup-blocked, stopping, failed, unknown, missing-entry, initial-loading, initial-failure and public-old-bridge unsupported evidence. Headless bridge; all registered harnesses listed. Automated account email: the Codex login file's ID token claim and its absent cases, Claude's `.claude.json` read through its repository, the runtime passthrough, `HarnessAccountService.watchAccounts` re-reading on account, readiness and completed sign-in changes (not a failed one), the listener forwarding until disposed, and the settings rows and chooser captions. |
| L2 Routine | Automated client coverage retains an established block through disconnect, requires current evidence after reconnect, preserves a supported snapshot's decision across refresh failure, and retains an initial check failure's original cause for local diagnosis. Demand-driven start of a ready harness, non-blocking session-open warm-up that a stored switch cannot turn off, with v1.16 apps' switch answered on, clean lifecycle-owned bridge shutdown, Codex keepalive traffic remaining local and stopping on disposal, Codex root work remaining busy until its last child settles, and Codex lifecycle interruption covering active descendants plus pending turn admission without synthetic settlement; setup refresh and the disable list surviving restart with eligibility and ordering intact. Package automation covers DeepSeek explicit/PATH/managed selection, immutable six-platform archive metadata, readiness, extension refusal, crash/reconnect, and idempotent shutdown. Copilot package automation covers branded version parsing, explicit/PATH/managed precedence, exact six-archive metadata, provisioning-authoritative startup, and local-login-required failure. Grok package automation covers explicit/PATH authority, bounded branded version parsing, read-only inspection, local-login-required startup, crash/reconnect, and owned shutdown. Automated runtime coverage proves the bounded cold start reports connected on success, degraded on failure, and degraded on budget exhaustion while absorbing the late failure. Headless bridge; representative managed harness for start and shutdown, every registered harness for listing and ordering. Automated client service coverage separately proves that a management SSE-triggered GET during enable/restart preserves the correlated acknowledgment without publishing its superseded snapshot; a failed reconciliation retains its typed refresh error. Representative neutral fixtures, no live plugin or rendered UI claim. Cubit/service composition and shared-widget automation prove two independent toggles dispatch before either response, per-target progress/errors and peer padding taps; bridge lifecycle fixtures prove independent named command slots and settings preservation. Automated pasted-code coverage proves the wire variant and its `unknown` fallback, the shared neutral code rule on client and route, the shared continuation gate, and the phone and desktop sheet states. Link sign-in fixtures run a made-up login command: each printed form, refused links, both time limits, cancelling, what a failure logs, and the sheet and first setup with and without a code and a site. |
| L3 Release | The shared mobile and desktop management surface as rendered: per-harness selected runtime version when reported, setup, runtime and work state, capability-appropriate controls, built-in name and light/dark artwork, grouped overview and per-harness detail navigation, enable/disable, restart, idle-timeout default plus override persisted across a bridge restart. Copilot renders the exact `GitHub Copilot` name and Primer interface icon in both themes. Grok renders as `Grok Build` with the official contrasting mark, selected version, local setup guidance, and no managed-install control. Client end to end on both product surfaces; every harness declaring the relevant capability must pass. Link sign-in covers Cursor, Grok Build 2.x and 1.x, and an app that doesn't know it, which shows the command. |
| L4 Extended | Client end to end for an existing chat: Claude authentication-required then restored, one managed runtime missing then restored, and one supporting ACP harness disabled then enabled; another harness remains usable throughout, and an unrelated-harness management change leaves the open chat untouched. Repeat one unavailable-to-usable transition from a second surface and one reconnect against a different bridge identity. Busy conflict with force confirmation and cancellation, authentication start/join/cancel plus shutdown cleanup, a pasted-code submission whose response is lost then resubmitted, peer harness login rows disabled throughout a retained authentication operation, an owning row reopening a dismissed or `cancellingUncertain` challenge, idle suspension elapsing then returning on demand, harnesses blocked by missing runtime or authentication, a terminally failed harness leaving others usable, a bridge with no usable harness, an externally managed configuration, two harnesses active at once, second mobile platform. Copilot live coverage includes an unexpected owned-process exit followed by demand reconnect and a deliberate clean shutdown that is not reported as a crash. Grok live coverage includes the same failure isolation and demand reconnect with a supported user-installed release. Live plugin where a real backend must start or be interrupted, client end to end where card state is claimed. Automated client service ordering coverage separately exercises reversed command completion, bridge mismatch after an intervening GET, and disconnect/reconnect, replacement, unsupported management or disposal during reconciliation; old responses stay fenced and uncertain results stay uncertain despite active/idle metadata. Cubit/widget automation also covers same-harness duplicates, global-timeout exclusion, retained auth/install exclusion, both completion orders, reset/retry fencing, and two safe conflicts with explicit Review and stale dialog callbacks. |
| L5 Full | Every registered production harness through inspect, enable, disable, restart, refresh, and idle behavior on a supported platform, plus forward-compatible presentation of an unknown harness or capability and the reported state of a session interrupted by a forced disable. Compatibility pairs prove an older client treats `copilot` and `grok` as unknown raw-id/generic-icon harnesses without decode failure, while an older bridge simply supplies no corresponding entry to a newer client. Live plugin and client end to end as each entry requires. Every routable harness also starts a session in "No project" from its project id, keeps it there through a refresh import and a bridge restart, and deletes it with its scratch folder. |

OpenCode probe and descriptor automation additionally covers v1 JSON, v2 info
behind HTML (including an oversized web UI page), HTML-only endpoints, a booting
503, the 64 KiB boundary, streamed overflow cancellation, and a stalled body.
Descriptor fixtures cover version bounds, owned versus attached cleanup, cancellation
while protocol detection is in flight, and production factory selection against a
loopback v2 server. These checks do not prove native process teardown.
Shared-service automation covers the registration path, decoding and URL rules, the
pid, health and version gates, and routing:
- attach without spawn or signal;
- `service start` when none is registered, then attach without owning it;
- a private server when the start fails, OpenCode 1 is selected, OpenCode's
  `disabled` setting is `true` or unreadable, or the started service is still not
  discoverable; an aborted bridge start aborts instead of falling back;
- the opt-out flag and an explicit binary, which run no CLI command;
- failure after the debounce when the service stops answering after discovery,
  and the reporter's fail outcome (a lasting disconnect fails, a reconnect inside
  the debounce does not) while attach and private servers still degrade;
- orphan reclaim before attach.

The live-plugin check runs an isolated `opencode serve --service` with its own
`HOME` and XDG directories, and a source-run bridge pointed at the same state
directory. It confirms that the bridge selects the shared server, and that events, a
prompt and Stop work through it. With no service registered, the same isolated bridge
runs `opencode service start` with the PATH CLI, attaches to the started service, a
prompt answers through it, and the service keeps running after the bridge stops. With
OpenCode's `disabled` setting `true`, or with the service port held by another
process, the bridge starts a private server instead. After `opencode service stop`
and a port change, the plugin fails after the debounce, and the next request starts
the service again on the new port, re-attaches and answers a prompt, with no bridge
restart. OpenCode 2 on macOS is live.
Starting the service from the bundled runtime, and Linux and Windows path resolution,
are automated only.

The OpenCode v2 transport also has fixture coverage for authenticated
REST requests, typed data envelopes and request bodies, location scoping,
session/message cursor paging, active-session maps, and malformed response causes.
Both `/global/event` and `/api/event` SSE paths are exercised against a loopback
server, including authentication, heartbeat comments and multiline data. V2 event
envelopes preserve frame identity/location; unknown or malformed events are logged
and dropped without terminating later decoding. These tests do not claim authenticated
native-session parity.

V2 catalog mapping covers sanitized native 2.0.16 catalog/session responses,
display-ready agent names with plugin-local native-ID lookup, plugin-neutral session
JSON, model/variant defaults and form field ordering. The form examples are
source-derived; this coverage does not prove native turn or form execution.

V2 transcript coverage retains ordinal text/reasoning IDs, native tool IDs,
stable retry IDs, agent-switch notices and display-ready attribution. It verifies
terminal tool/compaction/shell states, shell-only command projection, preserved error
text, Unicode-scalar output truncation, inline-image byte limits and combined inline/remote
candidate limits. Budget overflow logs once per collection. File and credentialed URLs
remain metadata-only. These cases are source-derived, not native turns.

V2 repository coverage composes the API and mappers: project-scoped root
paging across worktrees, canonical identity versus opened directory, session-derived
activity, directory-specific agent names, global active IDs and retained native form
constraints. It checks stale-selection refusal, native defaults, typed write bodies,
permission decisions and unchanged propagation of history failures. Fake-API and
HTTP-boundary tests do not prove native write, turn or reconnect behavior.

V2 live-event projection keeps REST/stream part identities aligned, including
retry and agent-switch notices. Typed interruption reasons distinguish shutdown
from a settled run. Enqueue does not invent a delivered user message. Targeted
message reads hydrate missing tool context and native compaction identity; tool
and assistant-header updates do not replay unrelated text ahead of later deltas.
Source checks cover the minimum 2.0.11 message-query and interruption shapes;
mapper/parser fixtures are not evidence of a native event sequence.

V2 activity/service coverage seeds global session metadata and active IDs,
with pending inputs read once per directory OpenCode currently has loaded
(`GET /api/debug/location`). OpenCode keeps pending permissions and forms only in
memory per loaded location, and every directory-scoped read loads that folder and
keeps it resident, so the baseline must not fan out over every session folder; an
empty loaded list (a fresh server) makes no pending-input reads. Root/direct-child summaries
include input-only work and retain canonical project identity across worktrees.
Failed refreshes preserve useful state but report unknown work state until a complete
baseline succeeds. A loaded directory that no longer exists on disk (OpenCode answers
a 404 to either pending-input read) is logged and read as holding no pending input, so
the refresh still succeeds and live events keep flowing for every other session; the
plugin's loopback-server coverage proves this. Other pending-input failures still fail
the refresh. Deletion uses retained metadata without reading a deleted row.
Metadata/snapshot failures remain logged and do not suppress native status/input
signals or later events. Native creation retains a project-activity refresh signal
when its full session metadata cannot be read; it does not fabricate a session row.
This is fake-repository coverage, not live reconnect proof.

V2 write tests cover pre-mutation child-creation refusal, standalone creation
and first-prompt acceptance, explicit/stale selections, inherited defaults, commands,
private compaction guidance and scoped stop without premature settlement. Form fixtures
cover ordered label/value conversion, numeric bounds, native-only conditions and retaining
requests after failed replies. Native write execution and provider parity are not
claimed by these fake-repository and HTTP-boundary tests.

V2 facade/loopback coverage exercises authenticated production composition, shared
initialization, first-listener buffering, cold-start failure recovery, serialized
reconnect refresh/enrichment, malformed-frame recovery, and disposal during a read.
Native-shaped prompt echoes and history retain bridge prompt IDs without a mutable
correlation cache; named compaction settles only on a terminal snapshot. A late ACK
never restores busy after native settlement. Successful input replies update pending
work, failed replies retain constraints, and managed interruption awaits native idle.
Connection failures surface as cause-preserving upstream errors, not generic internal
500s. Local logs retain native HTTP/transport diagnostics while remote errors omit
response bodies and transport details. Decode failures still omit response payloads.
This is transport-boundary automation, not a real-provider turn or reconnect claim.

## Exploration Guidance

Vary which harness runs first and which stays disabled, and the configuration: default
managed, explicit binary path, externally managed backend. Vary the trigger between app
and management API, whether a session is idle or working, and fresh versus reused data
directories. For Hermes, vary missing and pre-ACP installs, a release below `0.21.4`, an
unconfigured model/provider, a pending self-update, PATH discovery, and `--hermes-bin`. Restore eligibility,
timeouts, and sessions afterwards. For Antigravity, vary missing, mismatched and
valid official pairs, PATH versus authoritative explicit selection,
authenticated versus authentication-required isolated profiles, and current
versus unsupported older clients. Do not use real Google OAuth for synthetic
setup checks. For Copilot, vary missing, malformed, too-old,
compatible PATH, managed, and explicit runtimes; authenticated and unauthenticated
normal configuration; owned-process exit; and bridge restart. For Grok, vary
missing, malformed, too-old, current PATH, and authoritative explicit binaries;
headless and interactive-only authentication; catalog refresh; enable/disable;
owned-process exit; and restart.

## Failure Signals

- A harness's first startup hydration lists a scratch session folder as a project, or a missing scratch root fails
  bridge startup.
- A pending harness disables peer switches, a peer completion erases another harness's
  error, a duplicate/conflicting request escapes its target slot, or Review sends force
  without confirmation. Stacked/queued force sheets or an old callback authorizing a retry.

- A chat uses the default or another harness's state, unknown evidence enables
  input, a disconnect bypasses a known block, reconnect reuses stale positive
  evidence, an initial request failure is mistaken for unsupported management,
  or a retained refresh error changes the last established decision.
- Detail navigation recreating operation state, duplicate force/auth sheets,
  pushed Back skipping Settings, modal X losing the New Session page or draft, incorrect
  Back/X header controls, or a missing ID displaying another harness.
- A setup-blocked switch falsely shown off, unknown preference represented as disabled,
  degraded grouped as healthy, or controls overflowing at phone width with larger text.
- DeepSeek scoped STOP crashes the bridge or native runtime, prevents a later
  turn on the retained runtime, or mistakes surviving root-owned background
  shell jobs for failed descendant-agent cancellation.

- An isolated child receiving ambient variables, an inert JSON child selection creating
  directories, repeated child scopes losing concurrent updates, consumed ACP output appearing
  in diagnostics, or interception preventing idle-process shutdown.
- Setup inspection installing, logging in, starting a backend, or leaking secrets or raw
  output; resolution mutating runtime files; a disabled harness probed or started.
- An HTML 200 passes OpenCode health, probe responses buffer beyond 64 KiB,
  v2 startup reaches the v1 adapter after successful protocol detection, a refusal
  recommends downgrading a migrated database, an owned v2 runtime survives refusal,
  an attached runtime is signalled, or cancellation becomes an ordinary refusal.
- With OpenCode's shared service running and healthy, the bridge spawns a second
  server. Or the bridge signals, restarts or interrupts the shared service, logs or
  reports its password, or fails to start instead of spawning when the registration
  is unusable.
- With sharing on and no service, the bridge spawns a private server instead of
  running `opencode service start` on OpenCode 2 whose `disabled` setting reads
  `false`, starts a service while OpenCode's
  `disabled` setting is `true` or the selected runtime is OpenCode 1, times out
  `service start` while OpenCode's own 120-second start wait is still running,
  hangs well past it, or stops the service it started when the bridge stops.
- A stalled first handshake holds bridge startup past the cold-start budget, a
  budget-exceeded harness reports connected instead of degraded, or its late
  cold-start failure surfaces as an unhandled error rather than a log line.
- A slow descriptor's provisioning or start keeps a ready descriptor's generation
  stream open, a descriptor-local failure takes down another descriptor, or a second
  bridge that started later makes a harness start wait or fail.
- An eligible harness dropped from listings, a drifting or unselectable default, or
  snapshot tokens that miss real changes.
- A harness card showing raw version-probe output, a rejected runtime's version, or a version
  different from the executable selected by setup inspection and runtime resolution.
- A control offered for an undeclared capability, a supported control missing, a busy
  harness accepting a safe command, or idle suspension on a resident or busy harness.
- The Claude idle reap or a safe stop kills a resident process while a background
  sub-agent it reported is still running.
- Codex reports idle, permits lifecycle suspension, or disappears from active
  work while a tracked child turn still runs, or retains child busy state after
  disconnect or deletion.
- Opening a session blocks screen loading on warm-up, starts the wrong plugin, or fails
  silently; a stored `warmUpPluginsOnSessionOpen: false` turns warm-up off; a v1.16 app
  shows the warm-up row as needing a bridge update or gets an error flipping it; or
  warm-up bypasses normal plugin eligibility and lifecycle ownership.
- A missing authentication state from an older bridge decoding as anything but idle, a
  future state or conflict reason failing open, challenge data entering snapshots/SSE, or
  a failed progress payload without its required sanitized message.
- A malformed or non-HTTPS verification or sign-in URL reaching the launcher, a mismatched/non-loopback callback reaching the
  bridge, duplicate redirect or code submission, a code failing the neutral rule reaching the bridge, a pasted code in
  logs, errors, snapshots, or SSE, a browser opening without explicit user intent, response loss reported as
  definite failure, a fast terminal
  event being lost, or stale challenge state surviving reconnect or bridge replacement.
- Login shown without both capability and authentication-required setup, terminal-only
  guidance shown despite client login support, concurrent harness login rows remaining
  actionable, a dismissed or uncertain-cancellation challenge becoming impossible to
  reopen, sheet dismissal cancelling upstream or enabling peer login rows, a product shell
  diverging from the shared management view, or a
  browser/copy failure removing the challenge before the user can retry.
- One failing harness taking down the rest of the bridge, or an empty picker
  instead of the explicit no-harness state when none is usable.
- Direct API disposal bypassing lifecycle shutdown, or a deliberate owned-runtime exit
  being logged, failed, or restarted as an unexpected crash.
- Antigravity inspection creates profile state, reads token contents, inherits ambient credentials, initializes ACP,
  opens a browser, falls through from explicit or non-absence PATH evidence, or downloads automatically. Offering
  managed install with an override, changing the OpenCode default, or adding a shared `Harness` enum case
  is also a regression.
- A DeepSeek setup probe creates a session or mutates runtime state, accepts an
  old/malformed adapter version, selects managed runtime ahead of a supported
  PATH release, offers install with an explicit path or on an unsupported
  platform, or keeps using a dead stdio child after an unexpected exit. A DeepSeek
  adapter loads an unrelated profile, hot-applies profile changes to active sessions,
  lets profile rows replace mandatory runtime constraints, lets plugin stdout corrupt
  ACP framing, or fails startup instead of using its pinned fallback after a profile
  composition or plugin-boot error.
- Copilot setup accepts unbranded version output, falls back from a provisioned
  runtime during start, mutates the user's configuration, offers in-app login,
  or leaves another harness unavailable after Copilot exits.
- Grok setup accepts an unrelated or malformed version line, falls through from
  an explicit path to PATH, performs login or ACP work during inspection, offers
  managed installation, launches with leader/auto-update attachment enabled, or
  leaves another harness unavailable after Grok exits.
- A recognized Grok entry renders the raw ID or generic icon, swaps its supplied
  light/dark marks, or an unknown plugin ID stops using the generic fallback.

## Known Limitations

- The harness set comes from the current registry; unregistered in-development harnesses are out of scope.
  Antigravity managed installation is implemented. Native Linux/Windows correctness and real OAuth evidence remain
  unverified; current native managed-pipeline evidence is macOS arm64 only.
- DeepSeek is registered and enabled by default. Its official theme-independent
  brand-blue artwork, local provider setup guidance, and managed install controls
  follow the same backend-neutral registry and client surfaces as every other harness.
- Management reports bounded setup evidence, not continuous provider entitlement.
  Credentials can expire after a ready inspection and the admitted turn can fail
  before the next authoritative refresh; client gating does not parse backend text.
- Backend authentication and credential persistence happen on the bridge machine. A forced
  disable leaves work interrupted. Grok installation, updates, interactive login,
  API-key, enterprise, and custom-model configuration remain local and out of
  band; readiness proves only the CLI version, not service entitlement. Copilot
  exposes local recovery guidance only;
  Sesori neither implements its terminal-auth flow nor reads its credential store.
  Copilot CLI is an upstream public preview and still requires eligible GitHub
  Copilot access; entitlement and service availability are not install success.
- On Windows, Oh My Pi and Hermes start outside the job object and are not recorded, so one that is
  mid-turn when the bridge is killed can keep running after a restart.
- Hermes model/provider configuration is intentionally unavailable through Sesori and must
  be completed with the Hermes CLI before setup can become ready.
- A bridge older than v2.0.0 that has session-open warm-up stored off keeps it
  off with a current app, which has no switch for it, until the bridge updates.
- Idle windows are minutes-order, so observing a real elapse belongs at L4 or above.
- Untested Hermes gap (remove this entry once verified): the targeted L4 idle
  respawn was never exercised for Hermes, because it needs a controlled
  idle-timeout window rather than an interactive session.
- Untested Hermes gap (remove this entry once verified): older-client
  unknown-id fallback and older-bridge presentation were never exercised end to
  end against a second build pair; only the automated fallback and branding
  checks passed.

## Sources

- [Antigravity operator guidance](../ANTIGRAVITY.md),
  [official runtime activation](antigravity-descriptor-and-setup.md),
  [isolated profile](antigravity-isolated-profiles.md), and
  [personal authentication](antigravity-personal-authentication.md) contracts.
- [Claude Code authentication](claude-code-authentication.md) for the pasted-code login it drives;
  `bridge/app/lib/src/routing/plugin_authentication_handlers.dart` and
  `bridge/app/test/bridge/routing/plugin_authentication_handlers_test.dart` for the code route.
- Shared host/process boundary coverage: `bridge_host_json_store_test.dart`,
  `bridge_host_process_service_test.dart`, `host_process_acp_factory_test.dart`,
  `acp_output_interceptor_test.dart`, and `acp_stdio_client_test.dart` cover atomic
  scopes, explicit inheritance, byte preservation, pre-log consumption, and cleanup.
- `bridge/sesori_plugin_interface/lib/src/lifecycle/`; registered production plugin
  descriptors; plugin routing handlers
- `bridge/app/lib/src/runtime/plugin_generation_factory.dart` and
  `bridge/app/test/bridge/runtime/plugin_generation_factory_test.dart` cover concurrent
  provisioning/start, per-descriptor stream settlement and the bridge-ownership check.
- `bridge/app/lib/src/services/plugin_lifecycle_service.dart`,
  `bridge/app/lib/src/services/plugin_warmup_service.dart`,
  `bridge/app/lib/src/listeners/viewed_session_plugin_warmup_listener.dart`,
  `bridge/app/lib/src/runtime/plugin_registry.dart`
- `bridge/sesori_plugin_hermes/lib/src/runtime/hermes_plugin_descriptor.dart` and its tests
- `bridge/sesori_plugin_deepseek/lib/src/runtime/deepseek_plugin_descriptor.dart` and its tests
- `bridge/sesori_plugin_copilot/lib/src/runtime/copilot_plugin_descriptor.dart` and its tests
- `bridge/sesori_plugin_grok/lib/src/runtime/grok_plugin_descriptor.dart` and its tests
- `bridge/sesori_plugin_muse/lib/src/runtime/muse_plugin_descriptor.dart` and its tests
- `bridge/sesori_plugin_grok/lib/src/grok_plugin_impl.dart` and `grok_plugin_test.dart`
- `bridge/sesori_plugin_codex/lib/src/codex_plugin_impl.dart` and `codex_plugin_write_path_test.dart`
- Client availability gate: `client/module_core/lib/src/services/plugin_management_service.dart`,
  `session_interaction_calculator.dart`, session-detail cubit composition and
  their focused tests
- Shared management presentation: `PregoBrandLogo`, the Grok marks,
  `client/module_prego/BRAND_ASSETS.md`, and the harness settings screen
- Tests: `plugin_lifecycle_service_test.dart`, per-plugin setup and client suites;
  `client/module_core/test/services/plugin_management_service_test.dart` proves client
  acknowledgment/publication ordering and identity fencing through fake repository and
  connection streams; `client/module_core/test/repositories/plugin_repository_test.dart`
  proves timeout, response-loss, 503 and malformed-response uncertainty mapping.
