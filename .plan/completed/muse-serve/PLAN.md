# Muse Code on `muse serve`: Sesori tools without workspace trust

## Status and scope

- Date: 2026-12-12. Planning base: `origin/main` at `8c29b872d0`.
- Source: the owner chose to move the Muse Code plugin (`bridge/sesori_plugin_muse`) from `muse acp` to Muse's own
  `muse serve` protocol (MSP), so Muse sessions get Sesori's MCP tools (`sesori_bridge`). This follows
  `competitor-ideas` step 7, which had to turn Sesori tools off for Muse (#3268).
- Phase 1 is detailed below and is this plan's PR series. Later phases are rough bullets only.
- Only this monorepo changes. No relay, auth server, client or wire change.
- Reviewed by an architecture review pass (2026-12-12); its findings are folded into D3 to D3c, the steps and the matrix.

## Findings (live, Muse 1.4.28, isolated HOME, model pinned to the local 9router test proxy)

- **ACP can't admit any MCP server.** `muse acp` withholds every MCP server in an untrusted workspace, the one Sesori
  passes on `session/new` included. `_meta` spellings of the admission flag on `session/new` are ignored too.
  `--trust-workspace` admits them, but it also runs the checkout's own `.muse/hooks.json` hooks unsandboxed, so it stays
  banned (#3268).
- **MSP admits exactly the session's own roster.** Four things are needed together:
  - the `muse serve` process runs with `MUSE_EXPERIMENTAL_SESSION_MCP_ADMISSION=on` in its environment;
  - `initialize` sends `capabilities.experimentalApi: true` and `requestedCapabilities: ["sessionMcp"]`, and
    `clientInfo.name` must match `^[a-z0-9_]+$`;
  - `session/start` and `session/resume` send `config.admitSessionMcpServers: true` with
    `config.mcpServers: {"sesori_bridge": {"transport": "streamableHttp", "url": ..., "headers": {...}}}`;
  - the result echoes `admittedSessionMcpServers: ["sesori_bridge"]`.
  The workspace stays untrusted: a planted `.muse/hooks.json` (SessionStart, UserPromptSubmit and PreToolUse hooks that
  touch marker files) never ran, while the same files under `--trust-workspace` ran all three. A planted `.mcp.json` and
  `.muse/settings.json` `mcp_servers` server never started, trusted or not. The model's tool list held only the `muse`
  and `mcp__sesori_bridge` namespaces.
- **Why the model "called bare names".** Muse sends tools to the model as OpenAI Responses `namespace` tools
  (`{"type": "namespace", "name": "mcp__sesori_bridge", "tools": [{"name": "list_tasks", ...}]}`). The model answered
  correctly, with `{"namespace": "mcp__sesori_bridge", "name": "list_tasks"}`. Muse 1.4.28 ignores the `namespace` field
  of a returned call, resolves `list_tasks` in its default `muse` namespace and rejects it as "unknown tool". Muse's own
  replayed history writes calls as one qualified name (`"name": "muse.list_tasks"`), so its parser expects the qualified
  form. Nothing Sesori injects names the tools. When the test proxy joins the two fields into `mcp__sesori_bridge.list_tasks`,
  Muse runs the MCP call and the model gets the result. Built-in tools work either way, because an unqualified name
  falls back to `muse`.
  - So the failure sits between Muse and OpenAI-format endpoints. Meta's own endpoint can't be checked without an
    account. Muse writes qualified names to its endpoint, which suggests Meta's endpoint answers in the same form.
- **Parity data is all on MSP.** `session/list` lists sessions per workspace. `session/resume` with `history: "inline"`
  returns the items (user and agent messages, reasoning, tool calls with output) and re-admits the roster.
  `model/list` returns models with their reasoning-effort `variants`, which ACP never sent, so effort becomes selectable.
  `session/setModel` and `session/setReasoningEffort` change them. `turn/start` takes inline `image` parts.
  `turn/interrupt` cancels. Approvals arrive as the `approval/request` server request and are answered with
  `approval/decide`.

## Phase 1 decisions

- **D1: keep the shared ACP plugin; put MSP behind its process seam.** `MusePlugin` stays an `AcpPlugin`. Its
  `AcpProcessFactory` now returns an in-process ACP endpoint (`MuseServeAgent`) that runs `muse serve` and translates the
  ACP methods Sesori sends Muse today into MSP calls, and MSP events back into the ACP updates `AcpEventMapper` already
  handles. Why: queueing, aborts, residency, history replay, approvals and child-session handling stay on the tested
  shared code, so nothing users have today regresses, and the change is two new layers inside one package. A native
  `BridgePlugin` over MSP would rebuild most of `AcpPlugin` (about 3,500 lines) for the same behavior. That is a later
  phase if MSP-only features need it.
- **D2: only Sesori's server is admitted.** The endpoint turns the `mcpServers` list `AcpPlugin` passes (only ever
  Sesori's own server) into the session roster, always with `admitSessionMcpServers: true`. No `--trust-workspace`,
  no `--allow-workspace-trust`, no settings or `-c` MCP entries. If the start echo doesn't name the server, the session
  still runs and the bridge logs a warning (tools missing, same as today).
- **D3: the endpoint translates exactly what it advertises.** Its ACP `initialize` answers `loadSession: true`,
  `sessionCapabilities.list`, `promptCapabilities.image: true`, and no `resume` or `close`, so `AcpPlugin` only sends:
  - `session/new` → `session/start` (`workspaceRoot` = cwd). `session/load` → `session/resume` with
    `history: "inline"`, whose items replay as ACP updates before the answer; a downgraded history mode is logged.
    `session/list` → `session/list` (`cwd` → `workspaceRoot`, cursor passed through).
  - `session/prompt` → `turn/start`; the prompt is answered by the `turn/completed` whose `turnId` the `turn/start` ack
    named, never by session (turns can queue, and autonomous turns complete in between). `completed` → `end_turn`,
    `cancelled` → `cancelled`, `failed` → a JSON-RPC error with Muse's message (`authRequired` maps to the existing
    login hint). `resource_link` parts become a text line naming the file.
  - `session/cancel` → `turn/interrupt` with the acked `turnId`; a cancel that lands before the ack is held until it.
  - `session/set_config_option` → `session/setModel` or `session/setReasoningEffort`, answered with the rebuilt
    `configOptions` (`model`, and `thought_level` from the current model's `variants`, minus any `unknown` value).
  - `approval/request` is acknowledged at once, then becomes `session/request_permission`; the chosen option goes back as
    `approval/decide` with the request's current `requirementId`. An `approval/resolved` that the user didn't answer
    becomes `$/cancel_request`. The `approval/requested` notification is ignored, so the user is asked once.
  - ACP out: `agent_message_chunk`, `agent_thought_chunk`, `user_message_chunk` (replay), `tool_call`,
    `tool_call_update`, `session_info_update` (from `session/nameChanged`), `available_commands_update`, and
    `session/request_permission`. `initialize` sends `userInputDialogs: false`, and any other server request gets a
    JSON-RPC error reply, never silence. Token and context usage are dropped: nothing in `AcpPlugin` reads them.
  - Commands: only `compact`, sent after every `session/new` and `session/load`. A `/compact` prompt maps to
    `session/compact`; MSP sends any other slash text to the model as plain text (checked live). Muse's ACP-only
    `import`, `manage-settings` and `resume-codex` go away; real model and effort options replace `manage-settings`.
- **D3a: reading history never resumes.** A resume takes Muse's writer lease, writes a durable resume record and
  re-admits the roster, so it is kept for when the session really has to attach. Two paths read history:
  - The replay process for a session the live process doesn't hold: `MusePlugin` overrides the replay process factory
    with the endpoint in read-only mode, where `session/load` maps to `session/read`.
  - The live process for a resident session (`replaysResidentHistoryOnLiveProcess` stays true, so `AcpPlugin` sends
    `session/load` on the live client): the endpoint remembers each session it has attached and its roster. A
    `session/load` for an attached session with the same roster maps to `session/read`, which works on the connection
    that holds the writer (checked live after a turn). A changed roster, the tool-token refresh, maps to
    `session/resume`.
- **D3b: the catalog probe runs through the endpoint.** As built in step 3, the shared ACP probe stays and the endpoint
  maps its `session/new` to `session/start` plus `model/list`. The unprompted probe session is listed only by the
  process that started it, which exits after the probe; a later process does not list it (checked live), so it leaves
  no ghost session.
- **D3c: process lifecycle.** The endpoint's `stdin` is a real `IOSink` split into lines; closing it shuts the `muse
  serve` child down. `exitCode` completes with the child's exit, or when the endpoint itself fails. The inner MSP client
  logs the child's stderr itself, so the endpoint's `stderr` stays empty. `kill()` disposes the inner client, which
  closes stdin, then signals the child. The MSP `initialize` runs on the ACP `initialize`, so failures come back as
  JSON-RPC errors under the existing timeouts.
- **D4: typed models both ways.** MSP params, results and notifications are freezed models with `unknown` enum
  fallbacks. The ACP frames the endpoint writes use typed models with `toJson`, reusing the shared ACP DTOs where they
  exist.
- **D5: the tool-name bug is upstream.** Sesori doesn't rewrite Muse's model traffic. The live check's test proxy
  joins `namespace` and `name` (a test fixture, documented in the regression doc), and the bug goes to the report for the
  owner to raise with Meta.

## Phase 1 steps

| Step | Title | Size |
| --- | --- | --- |
| 1/4 | `🌱 [muse-serve] Plan Muse Code on muse serve [step 1/4]` | docs |
| 2/4 | `⚙️ [muse-serve] Add Muse serve protocol models and client [step 2/4]` | ~700 authored + generated |
| 3/4 | `🚧 [muse-serve] Run Muse Code on muse serve with Sesori tools [step 3/4]` | ~1,400 authored |
| 4/4 | `🌱 [muse-serve] Document and verify Muse Code on muse serve [step 4/4]` | docs |

Step 3 carries the live matrix as its own verification, so the protocol switch and the tool flip never merge
unverified. Step 4 records the docs and retires the plan.

### Step 2: MSP models and client

- `lib/src/serve/models/`: freezed models for only what the endpoint reads or sends (D3): `initialize`,
  `session/start`, `session/resume`, `session/read` (with `SessionHistory` and its `Item`), `session/list`,
  `turn/start` (text and image parts), `turn/interrupt`, `session/compact`, `model/list`, `session/setModel`,
  `session/setReasoningEffort`, `approval/request`, `approval/decide`, `approval/resolved`, and the `item/*`,
  `turn/completed` and `session/nameChanged` notifications. Enums (`ItemKind`, `ItemStatus`, `TurnTerminal`,
  `TurnErrorKind`, `ReasoningEffort`, `ApprovalDecision`) get `unknown` fallbacks.
- `lib/src/serve/muse_serve_client.dart`: JSON-RPC over the existing `AcpStdioClient` transport (plain ndjson
  JSON-RPC 2.0), typed request helpers, `commandId` UUIDv7 minting, and the `initialize` handshake from the findings.
- `MuseBinary.serveLaunchSpec`: `muse serve` plus `MUSE_EXPERIMENTAL_SESSION_MCP_ADMISSION=on`.
- Unused by production in this step, so no behavior changes. Tests decode frames recorded in the live spike.

### Step 3: serve-backed endpoint, Sesori tools and live verification

- `lib/src/serve/muse_serve_agent.dart`: the `AcpProcessHandle` that `MusePlugin`'s process factories return. It owns
  one `muse serve` child, through the host-backed factory as today, and implements D3, D3a and D3c. Item mapping:
  `agentMessage` text deltas → message chunks, `reasoning` summary deltas → thought chunks, `toolCall` start, output
  and completion → `tool_call` / `tool_call_update` (title from `displayLabel`, raw input from `args`; output shows on
  completion, not as deltas). Other
  item kinds are dropped, as Muse's own ACP facade dropped them.
- `MusePlugin` and the catalog probe use the serve factory. `MuseBinary.launchSpec` (`muse acp`) and the ACP environment
  switch go away.
- `MusePluginDescriptor.injectsSesoriTools` becomes true.
- Tests: an in-memory MSP peer drives the endpoint through `AcpPlugin` for a text turn, an image prompt, replay after a
  restart (read-only process), reopening a resident session after a turn (`session/read` on the live process, no
  resume), a tool-token refresh (`session/resume`), cancel before and after the ack, a queued turn, model and effort changes, an approval,
  `/compact`, and the admission roster (only
  Sesori's server, flag always set, no trust flag in the launch). The plugin registry tests in `bridge/app` cover the
  descriptor flip.
- Before it merges: the verification matrix below, run live.

### Step 4: docs and retirement

- `bridge/sesori_plugin_muse` notes, root `README.md` Muse notes, `docs/HARNESS_CAPABILITIES.md` (Sesori tools on,
  scoped admission, effort now offered, commands now `compact` only), and the Muse rows in `docs/regression/*`,
  including the tool-name test proxy and the live-check steps.
- `competitor-ideas` tracker: point step 7's Sesori-tools note at this plan.
- Record step 3's matrix in `TRACKER.md`, then move this plan to `.plan/completed/muse-serve/`.

## Verification matrix (step 3, required before it merges)

Headless sandboxed bridge on macOS arm64. Setup: `l3-sandbox.sh init` and `check` all PASS, `env -i` with an isolated
HOME, Muse `settings.json` pinned to the 9router test model through the tool-name test proxy, `META_API_KEY` set to the
proxy key. Never `muse login`; the real `~/.muse`, `~/.local/share/muse`, keychain and harness configs are untouched.

| Row | Expectation |
| --- | --- |
| Text turn | Streams and completes on the pinned model. |
| Image | An image prompt reaches Muse and the reply describes it. |
| History after restart | After a bridge restart the session's messages replay, and a later turn works. |
| Cancel | Aborting a running turn stops it and the session stays usable. |
| Model and effort | The options list the pinned model and its effort levels; changing effort is accepted. |
| Sesori tool | A real Sesori tool call (`list_tasks`) succeeds and its result reaches the reply. |
| No project config | Planted `.muse/hooks.json` hooks and `.mcp.json` server never run (marker files absent). |
| Old session | A session created under `muse acp` still loads its history and takes a turn. |
| No stray processes | No `muse` process outlives the bridge, a catalog probe or a history replay. |

Feature or regression docs affected: `docs/regression/*` Muse rows, `docs/HARNESS_CAPABILITIES.md`, root `README.md`.
Not covered (unchanged from `competitor-ideas` step 7): iOS simulator rows, managed install, outside-session import. They ran later; see step 4/4 in `TRACKER.md`.

## Complexity budget

- New mutable state, all inside `MuseServeAgent` and gone with its process:
  - the pending ACP `session/prompt` per acked `turnId`, plus a cancel held until the ack;
  - the MSP `approvalId` and choices per pending permission request;
  - the current model and its effort variants per session, to rebuild `thought_level` after a model change.
- Deliberately not added: a native MSP `BridgePlugin`, view cursors or `view/page` paging (inline history is enough),
  steering, subagent and workflow items, side chats, goals, skills activation, attach sockets, the multi-client daemon.

## Cleanup assessment

- Step 3 removes the `muse acp` launch spec, `MUSE_EXPERIMENTAL_ACP`, the ACP catalog probe, the
  `manage-settings` selection command, and the ACP-only Muse fixtures it replaces.
- `MuseBinary.mapSessionNewFailure` maps the ACP `auth_required` refusal of `session/new`. Logged out, MSP starts the
  session and fails the turn with `error.kind: "authRequired"` (checked live), so step 3 maps that instead.

## Risks

- **Experimental switch.** Admission sits behind `MUSE_EXPERIMENTAL_SESSION_MCP_ADMISSION` and an experimental field in
  1.4.28. A later Muse may rename it. The weekly Muse version duty runs the live matrix on each new version.
- **Meta endpoint unverified.** The tool-name bug may also hit Meta's endpoint. If it does, Sesori tools look available
  but every call fails with "unknown tool", which is worse than tools being off, since Sesori features that expect them
  would try and fail. It can't be checked without an account. What argues against it: Muse sends every MCP tool,
  including a user's own trusted servers, in this namespace form, so Muse's MCP support would be broken for all its
  users if Meta's endpoint answered the way OpenAI's does. The weekly Muse duty re-checks on every version.
- **Translation gaps.** MSP sends more item kinds than ACP had (subagents, workflows, notices). They're dropped, as
  Muse's own ACP facade dropped them.

## Later phases (rough)

- A native MSP plugin if MSP-only features are wanted: steering (`turn/steer`), queued prompts, subagent sessions,
  `session/rename`, compaction with instructions.
- Drop the test proxy's name join once Muse honours the Responses `namespace` field.
