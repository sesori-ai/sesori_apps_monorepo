# Harness Capability Matrix

Sesori strives for feature parity across harnesses. This matrix records the
capabilities of the Sesori integration that not every harness has, so a gap is
a deliberate, visible state rather than an accident. Update it whenever a
capability lands for some harnesses but not others, or a harness limitation is
verified or lifted.

Capability tables include registered plugins where the relevant integration behavior has been verified. Antigravity is
included below, including the bounded authenticated sub-agent assessment completed on 2026-09-12. Its sub-agent cells
describe what Sesori can expose through the official ACP seam, not whether the native runtime delegates internally.

## Legend

| Mark | Meaning |
|---|---|
| ✅ | Implemented: Sesori exposes the capability for this harness. |
| ⬜ | Not implemented: the harness and the seam Sesori drives can provide it, Sesori does not yet. |
| 🚫 | Not supported: the harness or the protocol seam Sesori drives cannot provide it. The footnote names the verified version. |

## Automation transcript attribution

| Harness | Native evidence | Sesori availability |
|---|---|---|
| Pi | Visible `custom` messages / `custom_message` entries | ✅ Automation attribution live and after history load. |
| Claude Code | User-role frames, transcript records and `queued_command` attachments with `origin.kind: peer` | ✅ Automation attribution live and after history load, including `isMeta` peer records and peers queued mid-turn. |
| Claude Code (task notifications) | User-role `<task-notification>` turns with `origin.kind: task-notification`, `queued_command` attachments in `task-notification` mode, or a whole envelope on CLIs without origin | ✅ A notification no known Agent/Bash task absorbs renders as an Automation step live and after history load, including one queued mid-turn. |
| OpenCode (task notifications) | 2.3.0: a synthetic parent message with `metadata.source: subagent`, delivered through the inbox, whose text wraps the child's answer in a `<subagent …>` envelope (probed live 2026-11-16); 2.4.0 renames the envelope `<background-result kind="subagent" …>` with the same metadata (source, 2026-11-23) | ✅ Renders as an Automation row holding one finished sub-agent step live and after history load. |
| Codex (task notifications) | None | Not applicable: no background-task completion arrives as a user turn. |

Claude attribution uses host provenance, not plugin names or text matching. It
covers any sender using that peer/socket path, but `origin.from: unknown` does
not identify which plugin sent it. Missing/unmodelled origins and channels that
may forward human input are not promoted to automation. Existing task-outcome,
tool-result, compaction and hidden-metadata behavior remains separate.

Claude task notifications fold into the launching Agent/Bash tile when the
tracker knows the envelope's tool-use id. Otherwise (a SendMessage-resumed
agent, an unknown id or no tool-use id) the turn becomes one completed
Automation step labelled by the envelope's summary, with its result as output
and the summary as error on failure; note, usage and output-file are dropped.
An envelope that does not parse still renders as Automation text, never as a
user bubble. Only a text block that is a whole envelope counts as one without
provenance, so a prompt quoting the protocol stays user input.

An OpenCode sub-agent report becomes one sub-agent step labelled by its agent
and description that opens the child session (`metadata.childID`). Its status
comes from `metadata.state` (`completed`, `error`, `cancelled`; anything else
shows as finished and is logged at debug), and its output is the envelope's
body, or the error on failure. An envelope that does not parse keeps the whole
text as output. A report missing its agent or description, and any other
synthetic message, stays a plain Automation text row showing its description
when present, otherwise its full text.

Verified on **2026-09-25** with native Claude Code **2.1.281**, an isolated MCP
socket sender and a loopback model fixture: idle wake-up, live stdout provenance
and persisted records. Native captured frames/history also pass through the
production Claude parsers/mappers. Shared client fixture tests cover the existing
Automation surface; authenticated-provider and full client/relay journeys were
not exercised for this change.

A command Claude queues while a turn runs (a follow-up, a peer message or a
task outcome) is persisted as a `queued_command` attachment instead of a user
record. History maps it like its live replay frame: the attachment's
`source_uuid` (the record's own `uuid` on CLIs that omit it) as the id, the same
sender and parts, at the point the model received it. Verified on
**2026-09-26** with native Claude Code **2.1.281** captures and live rows the
bridge stored from CLIs 2.1.237 to 2.1.281.

## Harness-generated user frames

Some harnesses talk to the model through the `user` role themselves. Codex
writes a picked skill's body to its rollout this way (see the table). Claude Code
does it most: loading a skill injects the whole `SKILL.md` body plus
its `<ARGUMENTS>` blob as a separate `user` frame, and the CLI uses the same
shape for image captions, "your response was cut off" nudges, sub-agent plumbing
and automation preambles. Sesori drops those frames so the transcript shows only
the compact `Skill / <name>` step row (see "Ordinary tool titles").

The CLI flags them `isSynthetic` on the `stream-json` socket and `isMeta` in its
transcript records; both mean "the CLI wrote this", are normalized at the parse
boundary, and are decided by one predicate the live dispatcher and the history
mapper share. Sesori's own peer injections carry the same flag, so
`origin.kind: peer` keeps them visible as Automation (see "Automation transcript
attribution"). Frames already stored by an earlier bridge keep their bubble; the
residue is cosmetic and is not migrated.

| Harness | Native evidence | Sesori availability |
|---|---|---|
| Claude Code | `user` frames/records flagged `isSynthetic` (stream) or `isMeta` (transcript), including the injected skill body | ✅ Dropped live and on replay; peer injections, tool results, task-notification outcomes and the post-compaction summary still render. |
| OpenCode | Skills exposed as `PluginCommandSource.skill` commands, no injected body record (OpenCode 2 attaches the skill to the prompt and keeps its body out of the user message) | Not applicable: no harness-authored user turn to hide. |
| Codex | A picked skill's `SKILL.md` body is written to the rollout as a user `response_item` wrapped in `<skill>…</skill>`, after the `$name` prompt; it is never sent live | ✅ Hidden on replay by its `<skill>` envelope, like `<environment_context>`. Verified live on 2026-11-12 with Codex 0.167.2. |
| Pi | Skills exposed as `PluginCommandSource.skill` commands. `/skill:name args` is stored as one user message holding a `<skill>` block followed by the arguments, and a prompt template as its expanded text (verified live on 2026-11-12 with Pi 1.5.2) | The expanded message is the user's own turn, shown as `/name args` (see "Command and skill bubbles"). |
| Oh My Pi | Skills advertised over ACP as `skill:<name>` commands. A user's skill run is stored as a `skill-prompt` custom message holding the injected `SKILL.md` prompt (`User invoked the "<name>" skill…`, then `User: <args>`). The ACP replay drops it when it is plain text, the shape of a Sesori or text-only run, and replays its text and images when the run carried images (an OMP TUI run) | ✅ Listed as skills. A replayed skill prompt shows as `/skill:name args`, named as the skill, never as the injected body. A text-only skill run has no replayed row: the bridge's store keeps the card Sesori sent in its place (see "Command and skill run names"), and a run with no stored card isn't shown. Verified on 2026-11-13 with OMP 18.19.0 (image run from a fixture session). |
| Oh My Pi (harness notices) | OMP stores its own nudges to the model (the leftover background-process reminder, todo and plan-mode reminders, retry injections) as developer-role messages, each one whole `<system-…>` block. They never stream live, but the ACP replay sends every developer message as a plain `user_message_chunk` with no role or `_meta` marker | ✅ Dropped on replay when every text part of the turn is one whole block of OMP's harness tags (`irc`, `system-*`, and the `tangent-notice` that 19.2.1 and earlier wrote, from its `session/harness-tags.ts`); text with anything outside such a block stays. A notice OMP writes without a harness tag (for example its auto-continue prompt) still replays as a user turn. Verified with an offline `session/load` probe on 2026-11-26 with OMP 19.2.1; 19.3.0 dropped `tangent-notice` from that set and records a finished side agent as a `system-notice`. 19.4.0 adds a `system-notice` for MCP instructions that change mid-conversation, which the same rule drops (from the source), and no longer writes the leftover background-process reminder in ACP mode (probed offline on 2026-11-30). The tag set is unchanged in the 19.4.10 source. From 19.4.10 the replay also sends developer and custom messages stored as a plain string (before, only part arrays replayed); a background-job result is one whole `system-notice` block, so the same rule drops it (from the source, not probed). From 19.8.10 OMP replays its background-command notices without the block ("Background job sleep-1 finished after 1m15s: …"), so these are dropped by their first words; seen live on 2026-12-31 on 19.9.1. |
| Grok, Antigravity, Copilot, Cursor, Hermes, DeepSeek, Muse | None | Not applicable: the ACP seam has no skill concept and no harness-authored user turn. |

## Command and skill bubbles

Where a run is not shown as a card (an older app, or a turn the bridge didn't
name; see "Command and skill run names"), a command or skill run from the
command picker should leave the user's bubble showing what they typed,
`/name args`, live and after history load, while the harness receives its own
invocation.

| Harness | Native evidence | Sesori availability |
|---|---|---|
| OpenCode 2 skill | The prompt's user message keeps only the typed text and lists the skill under `skills` without a `mention` | ✅ `/skill args`, live and after history load. Verified live on 2026-11-12 with OpenCode 2.2.6. |
| OpenCode 2 native command | `POST /api/session/{id}/command` takes no id or metadata, and the stored user message holds only the expanded template | ⬜ Not supported: the bubble shows the expanded template, live and after history load, because nothing in the message names the command. Verified live on 2026-11-12 with OpenCode 2.2.6 and 2.2.7. |
| Codex skill | Invoked as `$name args` text plus a structured `skill` input (name and `SKILL.md` path); the live `userMessage` item and the rollout's `UserMessage` item keep that `skill` entry. The text input is unchanged and the model still gets one injected `<skill>` record | ✅ `/name args`, live and after history load, rewritten only when the item names the skill. When the catalog no longer lists the skill for the session's directory, or the `skills/list` lookup fails, the turn is sent as text only and keeps `$name args`. Verified live on 2026-11-12 with Codex 0.167.2. |
| Pi | `/name args` reaches Pi's `prompt` RPC, which stores only the expanded text as the user message: a prompt template's body with the arguments substituted, or a `<skill name=… location=…>` block followed by the arguments | ✅ `/name args` live for both: Sesori pairs Pi's expanded user message with the pending command. ✅ `/skill:name args` after history load, decoded from the `<skill>` block. After history load a prompt template still shows the expanded template, because nothing in the stored message names it. Native shapes verified live on 2026-11-12 with Pi 1.5.2. |
| Claude Code | Commands and skills both run as `/name args` | ✅ `/name args`, live and after a bridge restart. Verified live on 2026-11-12 with Claude Code 2.1.323. |
| DeepSeek, Hermes | Built-in commands only; no user commands or skills over ACP | ✅ `/name args`, live and after a bridge restart. A built-in that runs its arguments as a turn (DeepSeek `/plan <text>`, Hermes `/queue <text>`) adds that turn as its own turn. A newer app shows only the run's card for it, live and after a reload, as the bridge folds that turn into the card (see "Command and skill run names"); an older app shows it as a bubble. Verified live on 2026-11-12 with the DeepSeek adapter 0.2.2 and Hermes 0.21.5. |
| Oh My Pi | `/name args` reaches OMP's prompt, which stores a prompt template as its expanded text and a skill as a `skill-prompt` custom message (see "Harness-generated user frames"). OMP lists and replays only its own sessions, never Pi's | ✅ `/name args` live. After a reload a skill prompt OMP replays (a TUI run with an image) shows as `/skill:name args`. ⬜ With an empty bridge store a prompt template shows its expanded text and a text-only OMP skill run has no row, as OMP records neither run's name. Verified live on 2026-11-13 with OMP 18.19.0. |
| Grok, Cursor, Copilot, Antigravity | Not checked | Unverified: on 2026-11-12 Grok needed `grok login`, the Cursor CLI was older than the supported minimum, and the Copilot and Antigravity runtimes were not installed on the test machine. |

## Command and skill run names

A newer app shows a command, skill or MCP prompt run as an event card named on
the user turn (`MessageUser.invocation`), from "Sending…" through reopening
the session and restarting the bridge. The bridge names the commands it sent
when the harness echoes the send's prompt id, and keeps the name in its history
store across reloads. A plugin may also name a run from the harness's own
record. A harness that doesn't declare `namesCommandInvocations` keeps the
`/name args` bubble on every app.

| Harness | Native evidence | Sesori availability |
|---|---|---|
| OpenCode 2 native command | `POST /api/session/{id}/command` takes no id and answers 204; the command's callback admits its user message to the session inbox (`session.inbox.enqueued`) before the request returns. History keeps only the expanded template | ✅ Named live: the plugin gives the first inbox message without a Sesori prompt id, admitted while the command request is outstanding, the command's prompt id. A message typed in the TUI in that same moment would take the name instead. A command whose echo never arrives, such as one lost in an event-stream gap or one that timed out and never ran, leaves its expectation open, so the session's next message without a Sesori prompt id takes its name. After a reload or bridge restart the name comes from the bridge's history store, by the stable message id. Verified live on 2026-11-12 with OpenCode 2.2.7. |
| OpenCode 2 skill | The user message lists the skill under `skills` without a `mention` | ✅ Named live and from OpenCode's own history: a message with exactly one unmentioned skill names it, with the message text as its arguments. Verified live on 2026-11-12 with OpenCode 2.2.7. |
| OpenCode 1 | Commands and compaction take the message id Sesori names | ✅ Named live from the prompt id; after a reload the name comes from the bridge's history store, as OpenCode 1 message ids are stable. History doesn't name the command. Not verified live: no OpenCode 1 runtime on the test machine. |
| Codex skill | The live `userMessage` item echoes the prompt id as `clientId` and lists the picked skill as a `skill` input; the rollout's `UserMessage` item keeps both | ✅ Named live and from the rollout: a message whose text starts with `$name` of a listed `skill` input names it, with the rest of the text as its arguments. A skill picked in the Codex CLI is named too. Verified live on 2026-11-12 with Codex 0.167.2, including after a bridge restart with an empty history store. |
| Codex `/compact` | Compaction adds no user turn, only a `ContextCompaction` item | Nothing to name: no user turn. Codex has no other commands. |
| Claude Code | Every command and skill runs as `/name args`. The CLI echoes it, and records it, as a `<command-name>/name</command-name>` + `<command-args>args</command-args>` envelope under the uuid of the stdin frame that sent it. The CLI's handshake lists the commands and skills it discovers for its working directory, without saying which is which | ✅ The plugin lists every discovered entry per project, with `/fast` filtered out (the session's fast-mode selection owns it): its probe runs in a temporary mirror holding only copies of the project's command files (`.claude/commands/**/*.md`) and skill files (`.claude/skills/<skill>/SKILL.md`), so it needs no symbolic-link privilege on Windows, with hooks and MCP servers off, so Claude lists those entries by its own rules while loading none of the project's settings, `.mcp.json` or `CLAUDE.md`, and nothing the project controls runs. The list holds the project's entries plus the user's and Claude's own, and no other project's. Not listed: commands from plugins enabled only in a project's settings, and entries in a parent folder's `.claude`. `skillOverrides` in the project's own settings is not applied; the user's is. An entry is a skill when its name matches a skill's `SKILL.md` frontmatter `name`, else its folder name, in the project's `.claude/skills` or the user's `<config dir>/skills`, else a command; skills from installed plugins are labelled commands. Named live: the plugin shows the run at dispatch under the stdin uuid, with its prompt id, so the bridge stamps it. History names the envelope as the same row, with the kind from the session project's list, else unknown ("Custom"), and above the compaction it ran into, which Claude records first. A command run in the Claude CLI, including local ones such as `/model`, is named after a reload too. Verified live on 2026-11-13 with Claude Code 2.1.323: live, reload, bridge restart and a command queued mid-turn; per-project listing, skill kinds (also for runs started in the Claude CLI) and a probe that runs no project hook, MCP server or settings helper such as `apiKeyHelper`, through a bridge restart. |
| ACP family (Cursor, Copilot, Grok, Antigravity) | The live echo carries the prompt id. A harness that replays the turn as the `/name args` text Sesori sent records the run that way | ✅ Named live from the prompt id, and from the replay: the shared ACP layer names a replayed user turn whose only text is `/name args` for an advertised command, with the kind from the catalog, else unknown ("Custom"). Not verified live: Cursor and Grok need real accounts that can't use the test proxy, and the Copilot and Antigravity runtimes aren't installed on the test machine. |
| Hermes `/queue` | Hermes records neither the `/queue` line nor its "Queued for the next turn" reply; the replay shows the queued text as its own user turn | ✅ Named live from the prompt id. After a reload or bridge restart the bridge's store folds that replayed argument turn into the card, so the card is the only row for it. The plugin does not show the live-only "Queued for the next turn" reply, since the card already shows the run, so each turn appears once after a re-import. Verified live on 2026-11-13 with Hermes 0.21.5, and rechecked the same day with Hermes 0.23.1: live, forced re-import, bridge restart, and a `/queue` sent behind a running turn and cancelled from the bridge queue before it ran. |
| DeepSeek `/plan` | The adapter records no command line; the replay shows the command's "Plan mode on" reply, then the text as its own user turn | ✅ Named live from the prompt id; after a reload or bridge restart the argument turn folds into the card, as for Hermes. The bridge keeps a card it named in front of the row that followed it live, so the card stays above "Plan mode on" after a reload. Verified live on 2026-11-13 with the DeepSeek adapter 0.2.2. |
| Oh My Pi | The live echo carries the prompt id. The replay has no timestamps and fresh ids on every load, keeps a prompt template only as its expanded text, and drops a text-only skill run (see "Harness-generated user frames") | ✅ Named live from the prompt id. After a reload, a bridge restart or a later re-import the card stays one row in its place: the bridge's store gives the card to the replayed turn between the same neighbors (a template's expanded text), and keeps a card the replay doesn't hold (a skill) where it was. A replayed skill prompt is named `skill:name` by the plugin. ⬜ With an empty bridge store a template run isn't named and a text-only skill run has no row. Verified live on 2026-11-13 with OMP 18.19.0: live, reload, forced re-import, bridge restart and an empty store. |
| Pi prompt template | Pi expands `/name args` before echoing the user turn, and stores only the expanded body | ✅ Named live: the plugin gives the expanded echo the oldest pending command's prompt id. After a reload or bridge restart the name comes from the bridge's history store: the plugin maps each Pi message to the same id live and on replay (`pi:<session>:user:<timestamp>:<ordinal>`, from Pi's message timestamp and order, not its entry id), so the stored row keeps its stamp. A template run outside Sesori isn't named, as Pi's record doesn't name it. Verified live on 2026-11-12 with Pi 1.5.2, and rechecked on 2026-11-13 (live, forced re-import, bridge restart). Pi refuses a command while its session is busy, so a Pi command never waits in the bridge queue. |
| Pi skill | Pi stores `/skill:name args` as a `<skill name=… location=…>` envelope followed by the arguments | ✅ Named live from the prompt id, and from Pi's own history: an envelope names `skill:name`, with the text after it as the arguments. Verified live on 2026-11-12 with Pi 1.5.2, and rechecked on 2026-11-13 (live, forced re-import, bridge restart, and on a headless iOS simulator as cards, pinned card and Prompts rows). |

## Bridge worktree note

A dedicated-worktree session's first prompt or command arguments open with a
note the bridge writes for the agent. The bridge strips it from every text part
it receives, live and from history, when the note opens the text, optionally
after one command token such as `/review`.

| Harness | Sesori availability |
|---|---|
| Claude Code, Codex, Pi, ACP family | ✅ Hidden from prompts and commands, live and after history load. |
| OpenCode | ✅ Hidden from prompts. ⬜ Still visible after a native command whose template puts `$ARGUMENTS` after other text: the server expands the note into the middle of the message. Checked in code on 2026-10-26. |

## Sesori agent instructions

Claude Code and Codex sessions get `sesoriAgentInstructions` from
`sesori_bridge_foundation` through the harness's own system-prompt or
developer-instructions input, never through a prompt or the user's instruction
files; the other harnesses do not get it yet. Today it says how the app
resolves relative file paths.

| Harness | Sesori availability |
|---|---|
| Claude Code | ✅ `--append-system-prompt` on every launch. The CLI records a conversation's system prompt on its first request and keeps it until compaction, so a session created before this keeps its old prompt until then. Verified live on 2.1.318, 2026-11-07. |
| Codex | ✅ `developerInstructions` on `thread/start` and `thread/resume`, after the user's own `developer_instructions` from `config/read`, which the field would otherwise replace. Codex records them as developer messages, which the transcript drops. A resume reads the config from the thread's rollout directory. A failing `config/read` fails the start or resume. Verified live on 0.166.0, 2026-11-07; both fields exist since 0.139.0. |
| Pi, OMP | ⬜ `--append-system-prompt`, but a CLI value replaces the user's discovered `APPEND_SYSTEM.md`, so it must be passed along. Checked on Pi 1.5.0 and OMP 18.16.0, 2026-11-07. |
| Grok | ⬜ `session/new` `_meta.rules`, which needs an ACP activation hook. Checked on 1.0.30, 2026-11-07. |
| DeepSeek | ⬜ Needs the Sesori adapter to register a system-prompt section. |
| OpenCode | ⬜ v1 `system` on each prompt; v2 only an experimental instruction-entry route. Checked on 2.2.5, 2026-11-07. |
| GitHub Copilot | ⬜ `COPILOT_CUSTOM_INSTRUCTIONS_DIRS`, unverified whether it adds to the user's instructions. Checked on 1.0.80, 2026-11-07. |
| Cursor, Hermes, Antigravity | 🚫 No system-prompt input on the ACP seam Sesori drives. Checked on Cursor 2026.07.23 and Hermes 0.21.5, 2026-11-07; Antigravity in plugin code only. |

## Sesori-written prompts marked as not user input

The bridge tells a plugin when Sesori wrote or relayed a prompt: a notice, a
wake-up, a PR Monitor report, a scheduled run, a quota continuation or a
send-to-session message. A harness that can tell the model such text is not
the user's gets it marked that way; the app still shows it as Sesori Automation.

| Harness | Sesori availability |
|---|---|
| Claude Code | ✅ Sent with `isSynthetic: true` beside the stdin `message`. The CLI then echoes the text only when a running turn absorbs it, so the plugin shows it at dispatch. The transcript stores it as metadata with `origin.kind: unclassified`, `turnOrigin: host_synthetic` and a `[MESSAGE FROM NON-USER SOURCE - NOT USER INPUT]` prefix, which history removes. Verified live on 2.1.332, 2026-11-26. |
| Other harnesses | ⬜ Not checked: they get the prompt as ordinary user text. |

## Sesori agent tools

Sessions Sesori starts can get Sesori's own MCP server, `sesori_bridge`, with
tool groups for scheduled tasks, question pages, wake-ups and the PR monitor (see
[Sesori MCP regression coverage](regression/sesori-mcp.md) and
[the PR monitor's](regression/pull-request-monitor.md)). Each plugin hands
it to its harness through a per-session launch seam (OpenCode: a per-folder
socket, below), never through user configuration, and declares
`injectsSesoriTools` once it does.

ACP plugins send it in the `mcpServers` list of `session/new`, `session/load`
and `session/resume` as a streamable-HTTP entry whose token rides in an
`Authorization` header, never in argv, a URL or the agent's environment. Each
session keeps one token for the bridge's lifetime, and every later load of that
session re-sends the same entry. Probes and the short-lived history process
send an empty list.

| Harness | Sesori availability |
|---|---|
| Claude Code | ✅ `--mcp-config <file>` on every launch, resume and respawn, without `--strict-mcp-config`, so the user's servers still load. The token is only in that file, inside a 0700 folder under the plugin's state directory, which the plugin deletes once the stdin handshake ends. Claude reads the file only at startup, so tools and reconnects keep working. The token is never in argv or the child's environment, so the agent's Bash cannot read it with `env`. `--allowedTools mcp__sesori_bridge` skips Claude's own prompt, since the bridge asks for each proposal. The server lists with source `dynamic` and shows without controls. A plain `claude --resume` loads no Sesori server and the user config stays unchanged. Claude keeps a `mcp-logs-sesori-bridge` folder in its cache. A user server of the same name is replaced for the session. Verified live on 2.1.325, 2026-11-17. |
| Codex | ✅ Per-thread `config` on `thread/start`, `thread/resume` and `thread/fork`, as dotted `mcp_servers.sesori_bridge.*` keys so the user's own servers still load: the URL, an `Authorization` header and `default_tools_approval_mode = "approve"`, so Codex asks nothing before a tool runs (the bridge asks before any change applies). Never `-c`, which would reach every thread on the app-server. Each start, resume and fork gets its own token, bound to the thread id; it travels only in that request, never in the app-server's environment, so the shell tool cannot read it (`env` inside a thread shows no token). A side-question sample gets none. The thread-scoped MCP inventory lists it without sign-in or actions. Codex stores neither the token nor the URL: a resume outside Sesori lists only the user's servers and leaves `config.toml` unchanged. Verified live on 0.169.0, 2026-11-17. |
| Pi | ✅ Sesori's startup extension lists the server's tools and registers each with `pi.registerTool` as `mcp__sesori_bridge__<tool>`, forwarding calls over loopback HTTP. `pi.registerMcpServer` is avoided because pi-mcp-adapter makes it fail. Only the resident session process gets the URL and token, through its environment; the extension reads them at load and removes them, so the agent's shell commands do not inherit the token. Nothing reaches Pi's configuration, so the user's `mcp.json` servers still load and a session resumed in `pi` has no Sesori tools. Pi has no tool approval, so the bridge's approval is the only prompt. Verified live on 1.5.2, 2026-11-17; the 0.99.0 floor is unverified. The tools are registered with `exposure: "deferred"` (Pi 0.99.0 and later), and the extension activates Pi's built-in `tool_search`, so they cost no context until the agent loads one. The server's `initialize` instructions go into the system prompt as a `sesori` section through `before_agent_start`, with a line saying to load the tools through `tool_search`. Verified live on 1.6.0, 2026-11-25: the first request declared only Pi's own tools and `tool_search`; on "watch this PR" the agent read the skill, ran `tool_search` and called `watch_pr`. |
| OpenCode | ✅ From 2.2.0 (older servers and OpenCode 1 get neither the tools nor a scheduled run's tool note), through OpenCode's experimental client-MCP WebSocket instead of a launch-time config, because one OpenCode server is shared with the user's own OpenCode apps. The plugin opens one socket per folder in use and relays its JSON-RPC to the bridge, so every OpenCode session in that folder gets the tools, including sessions started in OpenCode's own apps. Each `tools/call` carries the calling session's id in `_meta`, and each root session gets its own token on its first call. A subagent's calls carry its child session's id; the plugin walks `parentID` up to the root and uses the root's token, so a subagent acts as its root, as on harnesses that hand subagents the parent's MCP config. No token or URL reaches OpenCode, its config, the agent's environment or disk. OpenCode gives a WebSocket-attached server no MCP `instructions`, so the rules agents must follow unprompted (the keep-awake rule, calling `get_brief` after a compaction) are also in tool descriptions, and 2.4.1 reaches the tools through its code-mode `execute` tool. A socket keeps its folder loaded in OpenCode, so a folder idle for an hour lets its socket go; the first step of a turn started from OpenCode's own app in such a folder can miss the tools. After an OpenCode restart the sockets reconnect once the event stream does, though with the shared service the plugin reconnects only on the next Sesori request after a restart longer than 5 seconds. Two concurrent runs each got their own task. Verified live on 2.4.1, 2026-11-25. |
| Oh My Pi | ✅ No native prompt before a Sesori tool. One OMP process serves every session, and two concurrent runs each got their own task. ACP mode skips OMP's on-disk MCP discovery on purpose; its opt-in is `mcp.acpServers` (19.4.3). The live `omp acp` process gets a `--config` overlay in the plugin's state directory that names every server in the default profile's `~/.omp/agent/mcp.json`, so those servers load next to Sesori's and OMP resolves each entry itself. If the user's `~/.omp/agent/config.yml` sets `mcp.acpServers` at all (even `[]`), no overlay is written and their selection stands. When the bridge's environment selects a named profile or another config dir (`OMP_PROFILE`, `PI_PROFILE`, `PI_CODING_AGENT_DIR`, `PI_CONFIG_DIR`), no overlay is written and that profile's own `mcp.acpServers` stands; the other profile's files are never resolved. Project `.omp/` config and other tools' configs are not read. Catalog, cleanup and history-replay processes get no overlay. A config that cannot be read logs its error type and OMP starts without the overlay. Verified live on 19.4.11, 2026-12-12. OMP's config is unchanged and its session files hold only the transcript. Verified live on 18.21.0, 2026-11-17. |
| Grok | ✅ Grok asks its own permission before every MCP tool. The plugin answers allow-once for a `use_tool` call named `sesori_bridge__<tool>` in a session it gave the server, so only the bridge asks, once per proposal. Two concurrent runs each got their own task. Sesori's server replaces a user server of the same name for the session. Grok's `events.jsonl` keeps the server URL but not the header, and its config is unchanged. Verified live on 1.0.30, 2026-11-17. Since 2026-12-10 the allow-once also needs Sesori's endpoint to have answered `initialize` for the session's current launch (reset on each load or resume), so a failed load asks instead; covered by tests, not re-run live on Grok. |
| GitHub Copilot | ✅ Read tools run without a prompt. Copilot asks its own permission before each proposing tool and then the bridge asks too, so an unattended run waits for the user twice: Copilot's permission request names only the bare tool and its arguments, with no server, so the plugin cannot tell Sesori's tool from another server's. Two concurrent runs each got their own task. A user server of the same name wins over Sesori's. With an OpenAI-compatible test provider, `update_task` now raises the Sesori approval, and Allow changed the prompt the next run sent. That model still fills every field: empty strings read as left out, but it also guessed a schedule and a model (the bridge now refuses a model the harness does not offer), and the errors it got named the field (`model must be provider/model`, `schedule.at must be in the future`). Unverified with a GitHub-hosted model. Verified live on 1.0.113, 2026-11-17. |
| Antigravity | ✅ Every runtime the bridge accepts is the pinned 1.5.29, which takes the `mcpServers` entry and still honours `eagerMcpServers`, so there is no version gate. `session/new`, `session/load` and `session/resume` also send `_meta.antigravity.eagerMcpServers: ["sesori_bridge"]`, so Antigravity connects the server with the session instead of first reading an MCP config file, which would ask one more permission; a name missing from `mcpServers` (agent tools off) is skipped. Antigravity asks its own permission before every MCP tool and the bridge answers it for Sesori's tools, so the user sees no prompt for them. Verified live on 1.5.2, 2026-12-10, with no Google sign-in: the runtime reached a test model through its `gateway` auth (`auth.type: gateway` plus `AGY_LLM_GATEWAY_*`, set only by the test wrapper; the plugin itself still signs in with Google). Sesori setup on Antigravity started the orchestrator, which called `get_brief`, `list_harnesses` (listing Antigravity as startable) and `create_agent` on Antigravity; the new agent's own Antigravity session called `get_brief` and `pause_self`. All 11 tool permissions were answered by the bridge. Not re-run live on 1.5.29. |
| Hermes | ✅ From 1.0.8. ⚠️ From 0.22.3 to 1.0.7 only when the active Hermes profile has no MCP servers of its own. On 1.0.7 and older a session that gets any `mcpServers` entry breaks the profile's own servers: their tools stay listed, but calls fail ([hermes-agent#143502](https://github.com/NousResearch/hermes-agent/issues/143502), fixed in 1.0.8 by [#172734](https://github.com/NousResearch/hermes-agent/pull/172734)). Verified live on 1.0.0, 2026-12-10, for `config.yaml` `mcp_servers` and for an enabled Agent Plugin's `mcp.json` server. Forwarding the user's servers in `mcpServers` does not help (0.23.4): Hermes adds a working copy under an `editor_` name and the original stays broken. So on those releases the plugin reads the active profile read-only (`HERMES_HOME`, `active_profile`, `profiles/<name>`) and counts its enabled `config.yaml` `mcp_servers`, with the managed overlay (`HERMES_MANAGED_DIR` or `/etc/hermes`) merged on top as Hermes does (`enabled: false` or `disabled: true` do not count), plus the `mcp.json` servers of Agent Plugins listed in `plugins.enabled` and not in `plugins.disabled`. With any such server, a config it cannot read, or project plugins turned on (`HERMES_ENABLE_PROJECT_PLUGINS` in the bridge's environment or the profile's or managed `.env`, since those plugins come from each session's folder), Hermes is not offered for Sesori setup, `list_harnesses` or `create_agent`, its sessions get no Sesori server, an existing Sesori profile on Hermes does not start, and its scheduled runs get no tool note. It logs counts and error types only. The check runs again at each setup, listing, agent creation and new session, so a server added later takes Hermes out from the next one on; a session already running keeps Sesori's server until it is loaded again, and that load sends no Sesori server. Since 0.22.1 each ACP session's MCP servers are scoped to it, and since 0.22.3 a load with a changed entry rebinds it; on 0.23.4 two concurrent sessions each reached Sesori with their own token, a reload after a bridge restart used the new token, and neither token nor URL was stored under the Hermes home. Verified live on 1.0.0 through a real bridge, 2026-12-10: with no servers of its own, Sesori set up on Hermes called `get_brief`, `list_harnesses` and `create_agent`, and the Hermes agent it created called `get_brief`, `add_work_item` and `message_sesori`; after a `config.yaml` server was added, Hermes left the eligible list, setup answered "this harness cannot run Sesori", `create_agent` refused it, and a new Hermes session got no Sesori server, while the running orchestrator kept its own. From `HermesPluginDescriptor.sessionMcpKeepsProfileServersVersion` (1.0.8) on, the check is skipped: every session gets Sesori's server. Verified live over ACP, 2026-12-22, with a `config.yaml` stdio server, an enabled Agent Plugin's `mcp.json` server and an HTTP session server with a bearer token shaped like Sesori's: on 1.0.8 one session called a tool on all three, also after `session/close` and `session/load`; on 1.0.6 the same session got "not connected" from both profile servers. Not run through a bridge on 1.0.8. |
| Cursor | ✅ Verified live on 2026-12-10 on `2026.12.04-3564be9` and on the `2026.09.23-86fc751` floor, signed in through an isolated HOME (Cursor needs its own account; it has no custom OpenAI-compatible endpoint). Sesori set up on Cursor, created a Cursor agent and the two exchanged messages; a normal session called `list_tasks`. Cursor asks its own permission before every MCP tool and names the tool only in the title `<server>-<tool>: <tool>`. The plugin names Sesori's server per launch (`sesori_bridge_<12 random hex>`) and answers allow-once only for a title with the session's own name, once Sesori's endpoint answered `initialize` for that launch, so only the bridge asks (a proposing `create_task` showed just Sesori's approval). A user or project `mcp.json` server can't carry that name, so its calls always ask. The transcript mark accepts `sesori_bridge` and any launch name, so a configured server of that shape would be marked too; that is cosmetic and grants nothing. The token is not in the agent shell's environment. |
| DeepSeek | ✅ From adapter 0.3.0 (older adapters get neither the tools nor a scheduled run's tool note), as a streamable-HTTP `mcpServers` entry on `session/new` and every load. The adapter mounts it per session, and each sub-agent gets its own connection that closes when the sub-agent ends. The token travels only in that request's `Authorization` header; the adapter keeps it in memory, and DeepSeek's stored transcript and the bridge's cache hold neither token nor URL. Calls appear as `mcp__sesori_bridge__<tool>` and are marked as Sesori tools. Verified live on adapter 0.3.0 with a test model, 2026-12-10: `list_wakeups` ran and the agent answered from its result. |
| Muse Code | ✅ On (`injectsSesoriTools` true). Sesori runs `muse serve` (live, replay, catalog probe) with `MUSE_EXPERIMENTAL_SESSION_MCP_ADMISSION=on` and starts or resumes each session with `admitSessionMcpServers` and only `sesori_bridge`. The workspace is never trusted, so a checkout's own `.mcp.json`, `.muse/settings.json` servers and `.muse/hooks.json` stay off (checked live). Muse 1.4.28 offers MCP tools as Responses `namespace` tools and ignores the namespace on the call that comes back, so tool calls rely on the model endpoint returning joined names (`mcp__sesori_bridge.list_tasks`), which Meta's endpoint is assumed to do. Proven live through a name-joining proxy; a signed-in Meta run has not checked it. Flip-back: `injectsSesoriTools => false` in `muse_plugin_descriptor.dart`. |
| Other harnesses | ⬜ Not injected yet. |

Once the user answers a request, the bridge sends the session a notice with the
outcome, using each plugin's `busyPromptHandling`. Harnesses that steer (Claude
Code, Codex, Pi, Oh My Pi, OpenCode) take it into a running turn. On Grok,
GitHub Copilot, Cursor, Hermes, Antigravity, DeepSeek and Muse Code, a prompt
would stop the turn, so the notice waits until the session is quiet. A scheduled run's
session waits for the turn on every harness, so the run's final reply stays its
own. Verified live on
2026-11-18 with Claude Code (mid-turn, at the next tool boundary) and Grok
(after the turn ended). Grok fails a turn whose reply has no visible text
(`empty response from model (no_visible_content)`, shown as "ACP prompt failed"
after several minutes), so the notice asks the agent for a one-line reply
rather than none.

Question pages: every harness that gets the server can call `send_page`, with
no harness-specific code; the answer arrives with the same notice timing, so a
steering harness hears it in its running turn and the others after the turn.
Hermes gets the server only without MCP servers of its own, and OpenCode,
Antigravity and DeepSeek are unverified. Verified live on 2026-11-18
through a test model: Claude Code 2.1.325, Codex 0.169.0, Pi 1.5.2, Oh My Pi
18.21.0, Grok 1.0.30 and GitHub Copilot 1.0.113 all accepted a large nested page,
including options whose empty image fields the model filled in, and each heard
the answer. Claude Code, Codex and Oh My Pi heard it mid-turn, Pi at the next
tool boundary, and Grok and Copilot in a new turn. Codex reaches the tool through
a namespace with `strict: false`, Grok through `search_tool` and `use_tool`, and
Oh My Pi through an `xd://` virtual file it reads and then writes. These versions
sit slightly below the current pins but above the minimums. No harness
showed its own permission prompt for `send_page`. Dismissal was checked on
Claude Code only.

Wake-ups: in sessions outside a Sesori profile, every harness that gets the
server can call `schedule_wakeup`, `list_wakeups` and `cancel_wakeup`, with no
harness-specific code; Sesori's own sessions use one-off duties instead. A wake-up,
one-shot or repeating, uses the outcome notice's timing: Claude Code, Codex,
Pi, Oh My Pi and OpenCode take it into a running turn, while Antigravity,
GitHub Copilot, Cursor, DeepSeek, Grok and Hermes hear it once the turn ends,
because a prompt there would stop the turn; a scheduled run's session always
hears it after the turn. A duty's notice, a one-off reminder included, uses
the same timing. GitHub Copilot asks its own permission before
`schedule_wakeup` and `cancel_wakeup`, as for the other non-read-only tools.
A wake-up's or task's `command` runs on the bridge through the login shell, not
through the harness, so it behaves the same on every harness and never meets
the harness's own permission check; only Sesori's Allow guards it. Windows
`cmd.exe` quoting and `taskkill /T` are untested.
Verified live on 2026-11-24 through a test model: Claude Code 2.1.330, Codex
0.171.0, Pi 1.6.0, Oh My Pi 19.1.1, Grok 1.0.30 and GitHub Copilot 1.0.114 each
took a one-shot and answered its notice, and ran `every 2` twice before
`cancel_wakeup` stopped it. A wake-up due mid-turn waited for the turn on
Claude Code and Grok; that was before wake-ups steered, and the steer into a
running Claude Code turn is not yet checked live. Oh My Pi reaches the tools through its `xd://` file and
Grok through tool search, as for pages.

PR monitor: every harness that gets the server can use the `pr_monitor`
tools with no harness-specific code; only the guide's delivery differs (below).
A report uses the outcome notice's timing: Claude Code, Codex, Pi, Oh My Pi and
OpenCode take it into a running turn, Grok, GitHub Copilot and Antigravity hear
it once the turn ends, and a scheduled run's session always hears it after the turn. Idle
reminders wait for the turn on every harness. GitHub Copilot asks its own
permission before each PR monitor tool that is not read-only (`watch_pr`,
`unwatch_pr`, `reply_on_pr`, `mark_pr_ready`, `unmark_pr_ready`,
`set_pr_auto_merge`, `configure_pr_monitor`), so an unattended Copilot session
waits for the user there, and for an auto-merge Allow it waits twice;
`pr_watch_status`, `get_pr_report`, `get_pr_feedback` and `get_guide` run
without a prompt. The Grok plugin answers Grok's own prompt for these tools.
Verified live on 2026-11-25: on every harness with a skill seam the agent
loaded the guide and called `watch_pr` (table below). Report delivery verified
live on 2026-11-26 through the local test proxy, on a scratch repository:
Claude Code 2.1.331, Codex 0.172.0, Pi 1.6.0, Oh My Pi 19.1.1, Grok 1.0.30,
GitHub Copilot 1.0.114 and OpenCode 2.4.1 each called `watch_pr`. A comment
reached every watching session in the same poll, 2.5 to 3 minutes after it was
posted (the 2-minute quiet window, then the next poll), and each agent acted
on it: it read the feedback with `get_pr_feedback` and answered with
`reply_on_pr`, or tried to make the requested change. Oh My Pi called
`watch_pr` through its bash tool. Two OpenCode sessions in one folder each got
their own report. A report due during a long Claude Code text turn joined that
turn and was answered as soon as the text ended, without a new turn. On Grok
it waited about 50 seconds for the turn to end. Hermes is not verified,
because it does not get the server yet (above). Antigravity's `watch_pr` and
report delivery are not verified live.

Agent messages: the orchestrator and its agents talk through `message_agent`
and `message_sesori`, with no harness-specific code. A message arrives as a
notice with the outcome notice's timing, so it reaches a busy recipient
mid-turn only where the harness steers. Not yet verified live; the timing
comes from each plugin's declared `busyPromptHandling`. The `workChanged`
notice an agent gets when the orchestrator changes its work list, and the
`pagesAnswered` notice the orchestrator gets when the user answers question
pages or settles To-dos, have the same timing, so the table below covers them
too.

| Harness | Message reaches a busy recipient |
|---|---|
| Claude Code, Codex, OpenCode, Pi, Oh My Pi | ✅ Steered into the running turn. |
| Grok, GitHub Copilot, Antigravity, Cursor, DeepSeek | ⬜ After the turn ends, because a prompt there would stop the turn. |
| Hermes, Muse Code | ⬜ After the turn ends, as for Grok. Not verified live. |

Tool-group guides: a group with a long how-to (today the PR monitor) gives
agents two ways to read it. Every harness that gets the server can call
`get_guide`. Harnesses that can load extra skills per process also get the
guide as a skill, which the bridge writes to `agent-skills/` in its data
directory while the group is on.

| Harness | Sesori skill |
|---|---|
| Claude Code | ✅ `--plugin-dir` on session launches and on catalog probes, so the skill `sesori:pr-monitor` loads in sessions and is in the app's command list. Verified live on 2.1.331, 2026-11-25: on "watch this PR", the agent invoked the skill and then called `watch_pr`. |
| Codex | ✅ `skills/extraRoots/set` before each thread start, resume and fork. It applies to the whole app-server, so the app's command list also shows `sesori-pr-monitor`. Verified live on 0.172.0, 2026-11-25: on "watch this PR", the agent read the skill's `SKILL.md`, then also called `get_guide` (which it did not need) and then `watch_pr`. |
| Pi | ✅ The startup extension returns `skillsRoot` from `resources_discover` (Pi 0.50.8 and later), for session processes and catalog probes. The command list shows `skill:sesori-pr-monitor`. Verified live on 1.6.0, 2026-11-25: on "watch this PR", the agent read the skill's `SKILL.md`, then called `watch_pr`. |
| Oh My Pi | ✅ `--plugin-dir <pluginRoot>` on every `omp acp` spawn, read at spawn time, so a toggle applies when the process restarts. The catalog lease gets it too, so the command list shows `skill:pr-monitor` (OMP drops the plugin prefix). Verified live on 19.1.1, 2026-11-25: on "watch this PR", the agent read `skill://pr-monitor` from the bundle, then called `watch_pr`. |
| Grok | ✅ `_meta.pluginDirs` on `session/new`, `session/load` and `session/resume`, which loads the plugin for that session only. `agent --plugin-dir` is not used: a Grok without it would refuse to start, while it ignores an unknown `_meta` field. The command list, filled from a live session's commands, shows `pr-monitor`. The short-lived history process's `session/load` gets the same `_meta`, because the commands it advertises replace that list; without it, opening a session's history dropped `pr-monitor` until the next session started (verified live on 1.0.30, 2026-11-26: 11 commands with `pr-monitor` before and after a history load, 8 without it before the fix). Verified live on 1.0.30, 2026-11-25: on "watch this PR", the agent read the skill's `SKILL.md`, found `watch_pr` through tool search and called it. |
| GitHub Copilot | ✅ `--plugin-dir <pluginRoot>` on every spawn, read at spawn time, including the catalog probe, so the command list shows `sesori:pr-monitor`. Verified live on 1.0.115, 2026-11-25: on "watch this PR", the agent invoked the skill and then called `watch_pr`. |
| OpenCode | 🚫 No seam: one OpenCode server is shared with the user's own OpenCode apps and Sesori adds nothing to its configuration, so it cannot add a skill for its sessions. `get_guide` is the only guide path, and its own description says when to read it, since OpenCode also gives the socket-attached server no `instructions`. Checked on 2.4.1, 2026-11-25. |
| Hermes | ⬜ No skill seam is wired, so `get_guide` is its only guide path when it gets the server (above). |
| Antigravity | ⬜ No skill seam is wired, so `get_guide` is its only guide path. Not checked live. |
| Cursor | ⬜ No skill seam is wired; `get_guide` is its only guide path. |
| DeepSeek | 🚫 No skill seam: the adapter takes no plugin or skill directory, so `get_guide` is the only guide path. |
| Muse Code | ⬜ No skill seam is wired (Muse 1.4.28 shows no skills flag), so `get_guide` is its only guide path. Not checked live. |

Sesori tool calls in transcripts: the bridge marks a tool part that calls one
of Sesori's own tools with the tool's bare name (`sesoriTool`, such as
`send_page`), live and after history load, so a client can fold or label it.
Each plugin reads its harness's own naming. Older bridges send no mark. The
naming comes from the live runs recorded above (Claude Code 2.1.325, Codex
0.169.0 and a 0.174 rollout, Pi 1.5.2, Grok 1.0.30, Oh My Pi 18.21.0 and
19.1.1) or from harness source where marked; the marking itself is checked by
mapper tests, and live only on Antigravity 1.5.2 (row below). Where a harness
puts one underscore between server and tool (OpenCode, Oh My Pi, Antigravity),
a user server whose name starts with `sesori_bridge_` would also read as
Sesori's. Antigravity, whose tool call names no server, narrows this by
marking only a title whose rest is exactly one of Sesori's tool names
(`sesoriToolNames`); a user or repository server named `sesori_bridge`, or one
whose name and tool join into such a title, still reads as Sesori's. The mark only changes
how a client shows the call; it grants nothing, since approvals go by session.

| Harness | Sesori availability |
|---|---|
| Claude Code | ✅ `mcp__sesori_bridge__<tool>`. |
| Codex | ✅ Live, an app-server `mcpToolCall` whose `server` is `sesori_bridge`. In the rollout, a `function_call` with `namespace: "mcp__sesori_bridge"` (0.174) or the older flat name `mcp__sesori_bridge__<tool>`. |
| Pi | ✅ `mcp__sesori_bridge__<tool>`, the name the startup extension registers. |
| OpenCode | ✅ A direct `sesori_bridge_<tool>` call, or a code-mode `execute` whose recorded `metadata.toolCalls` are all the same `sesori_bridge.<tool>`. An `execute` that mixes tools, or is still streaming its input, stays unmarked. Read from the 2.4.5 source; not checked live. |
| Oh My Pi | ✅ A direct `mcp__sesori_bridge_<tool>` call (one underscore before the tool, from OMP's `mintMCPToolName`), a `bash` command whose first word is that name (19.1 and later; `--help` alone is not a call), or a `write` to `xd://mcp__sesori_bridge_<tool>` (18.21.0 and 19.1.1 live). The direct name is read from the 19.4.8 source. |
| Grok | ✅ A `use_tool` call whose `rawInput.tool_name` is `sesori_bridge__<tool>`. |
| Cursor | ✅ A tool update whose `rawInput.providerIdentifier` is `sesori_bridge` or a launch's own `sesori_bridge_<12 hex>`, named by its `toolName` (live on `2026.12.04-3564be9`). Cursor's first `tool_call` has an empty `rawInput`, so the mark arrives with the next update. |
| GitHub Copilot | ⬜ Copilot's ACP tool calls name only the bare tool, with no server, so another server's tool of the same name cannot be told apart. Needs a live capture of what its tool calls carry. |
| Hermes | ✅ A tool call titled `mcp__editor_sesori_bridge_<8 hex>__<tool>` (alone or before `: <preview>`), the per-session name Hermes gives the session's editor MCP server, where `<tool>` is exactly one of Sesori's tool names; or a `tool_call` (Hermes's bridge to tools found through `tool_search`) whose `rawInput` calls exactly one such tool, as `{"name": "<registry name>", "arguments": {...}}` or `{"calls": [{"name": "<registry name>", "arguments": {...}}]}`, with `arguments` that Hermes accepts (an object, a JSON string of one, a blank string, or none). A batch of several calls stays unmarked, as do `tool_search` and `tool_describe`, which call nothing. The completing update has no title and keeps the mark. Naming seen live on 1.0.0; the `tool_call` input is read from the source; the marking itself is checked by mapper tests. |
| Antigravity | ✅ A tool call titled `sesori_bridge_<tool>` (one underscore before the tool), where `<tool>` is exactly one of Sesori's tool names; its completing update has no title and keeps the mark. Seen live on 1.5.2, 2026-12-10; the replayed title is unchecked. |
| DeepSeek | ✅ `mcp__sesori_bridge__<tool>`, the title the adapter gives an MCP call. |

A marked `message_agent`, `share_skill`, `watch_pr`, `file_question_page` or
`create_duty` part can also carry `sesoriDetail` (the agent and message, the
shared skill, the PR number, the page title or the duty name), read from the first line of the
tool's result as the plugin reports it. It carries one only when that output
still starts with a valid detail line: an OpenCode `execute` wraps the result,
and a harness that reports no output or changes it leaves the call without
detail, shown as the plain tool. Checked by mapper tests, not yet in a live
run.

## Transcript turn boundaries

The client groups a transcript into turns from its messages alone, so a
follow-up sent while a turn runs stays inside that turn only where the harness
delivers it into the running turn. The bridge's prompt index
(`POST /session/prompts`) kinds every stored prompt with the same shared rule
(`splitPromptTurns` in `sesori_shared`) over normalized history, so every
harness gets the index. The client applies the same rule to the range it has
loaded, so a prompt at the start of a partial range can lack the earlier
context the full-history index sees. See `docs/regression/transcript-turn-navigation.md`.

| Harness | Follow-up sent while a turn runs | Stays in the running turn |
|---|---|---|
| Claude Code | Taken at the next tool boundary; history replays it where the model received it | ✅ |
| Codex | `turn/start` steers the active turn | ✅ |
| Pi | Sent with the `steer` streaming behavior | ✅ |
| OpenCode | Sent at once into the running turn | ✅ |
| Oh My Pi | Steered through OMP's `_session/steering` extension when the process advertises `_meta.steering.supported` (18.12.6 does, and 19.4.8 did in a 2026-12-07 initialize probe) | ✅ The running turn takes it at its next tool-batch or model-call boundary. Slash commands, a follow-up that changes the model, effort or agent, one queued behind another waiting prompt, or a failed steering request use stop-and-send instead. Input OMP does not admit (the turn was ending or stopping) is sent as the next turn without a cancel. From 18.20.1 a prompt that starts a background job (or, per the source, live sub-agents) stays open until the job ends plus a short follow-up turn, with no updates in between. Steering then answers `promptRequired`, so the follow-up returns to Queued and is sent after the job ends. Stop ends the prompt at once but not the job, whose result OMP keeps for the next prompt; that prompt stays open until the old job finishes. A history read in that window falls back to the bridge's stored history. Verified live on 18.21.0, 2026-11-16. Before 18.20.1 OMP ends the prompt and starts a turn of its own when the job finishes; it refuses steering and rejects `session/prompt` with `-32003`, and the bridge resends the prompt every second until OMP takes it, for up to 30 minutes. |
| ACP family: Antigravity, Copilot, Cursor, DeepSeek, Grok, Hermes | Stop-and-send: the bridge cancels the turn, then sends | 🚫 Opens a new turn: ACP v1 has no steering operation, and none of these plugins implements the shared steering hook (checked in code on 2026-11-05). |

## Quota-reset auto continuation

Claude/Pi also implement named-session readiness for idle, retry, queued work
and pending input, including known persisted sessions without a resident process.
Other harnesses return unavailable readiness. The bridge implements durable,
session-level opt-in through `PATCH /session/auto-continuation`, scheduled sending,
and the authoritative setting/outcome in session responses and updates. Phone
and desktop chat share opt-in, a persistent menu toggle and outcome notices.
Sesori's orchestrator and agent sessions instead follow one switch for the
whole computer in Settings › Check-ins, on by default.

Audit date: **2026-09-24**. Internal terminal quota reporting is implemented for
the Claude Code and Pi cases below. Scheduled continuation is implemented through
the headless API for those reporting formats; live post-reset provider recovery
remains unverified. The
[plan](../.plan/completed/quota-auto-continuation/PLAN.md) was retired on
2026-11-02 with live-provider recovery and macOS desktop QA accepted as unexecuted.
The [evidence record](../.plan/completed/quota-auto-continuation/EVIDENCE.md)
distinguishes observed local errors from upstream contracts and open checks.

Eligibility depends on a terminal quota interruption **and** a usable reset
time for the selected provider/account/model. Native transient retries are a
different capability. “Not implemented; unverified” means the control is
unavailable and protocol support has not yet been established. It is not a claim that
the harness cannot support this feature; do not mark it 🚫 without verification.

| Harness | Reset evidence | Sesori availability |
|---|---|---|
| Claude Code | Tagged session- or weekly-limit error with IANA zone | ✅ Conditional; root terminal error only. |
| Pi | Recognized `openai-codex` error text | ✅ Conditional; final RPC settlement verified on 0.85.1 / 0.84.1. |
| Codex | `usageLimitExceeded` on the failed turn; local and documented reset timestamps | Used-up allowance reported with an unknown reset, so nothing is scheduled; failed-turn bucket binding unverified. |
| OpenCode | Raw error data reaches mapper | Not implemented; reset payload/provider attribution unverified. |
| GitHub Copilot | ACP payload needs inspection | Not implemented; reset reporting unverified. |
| Cursor | ACP payload needs inspection | Not implemented; reset reporting unverified. |
| Hermes Agent | ACP payload needs inspection | Not implemented; reset reporting unverified. |
| Oh My Pi | ACP seam differs from Pi RPC | Not implemented; reset reporting unverified. |
| DeepSeek | ACP payload needs inspection | Not implemented; reset reporting unverified. |
| Grok Build | ACP payload needs inspection | Not implemented; reset reporting unverified. |
| Antigravity | Official ACP payload needs inspection | Not implemented; reset reporting unverified. |

- Claude recognizes tagged `rate_limit` assistant errors beginning “You've
  hit your <name> limit” (`5-hour`, `session`, `weekly`, `Opus`, …), with the
  reset joined by `·` or `•`. The time yields a UTC reset when it identifies one
  future time: a bare time (`6pm`) is its next occurrence, today or tomorrow in
  that zone; a dated time (`Nov 19 at 6pm`, `Dec 16, 6pm`, `Jan 2, 2027 at 6pm`)
  uses its own date, and an omitted year is the observed local year, or the next
  year when that date has already passed. A missing `(zone)` means this
  computer's zone. Formats verified against Claude Code 2.1.347 transcripts on
  2026-12-15. Text after the reset, from ` · ` or `. ` on (`· out of usage
  credits`, `. /model to switch models`), is left out. A limit named
  after a model family of the catalog (`Opus`, `Sonnet`, `Fable`, `Haiku`) leaves
  other models working, and the name is reported with the interruption. Invalid dates, past dated times, unknown zones,
  and ambiguous/nonexistent DST times remain unknown. Root errors report only
  after an unsuccessful, non-aborted result;
  forwarded subagent traffic cannot arm or replace the root candidate.
  Process-wide SDK rate-limit frames remain ignored because their rejected
  window has no verified message attribution.
- Pi's local `openai-codex` assistant errors sometimes report a relative retry
  duration; others give no reset. Other providers/formats remain unverified.
  A positive duration is anchored to the original assistant timestamp. Unknown
  or malformed resets remain unknown. Synthetic-provider RPC probes on the
  then-current managed target (0.85.1) and PATH floor (0.84.1) confirmed that
  `agent_settled` follows final retry resolution; they have not been re-run on
  the current target (1.10.0) or floor (0.99.0). Those probes did not exhaust a real account;
  provider-format evidence comes from local errors and pinned upstream source.
  This evidence does not establish support for Oh My Pi's ACP seam.
- Codex local rollouts and documented app-server account limits contain reset
  timestamps; terminal usage-limit errors are already rendered. Bind the failed
  turn to its applicable exhausted buckets; an account snapshot cannot schedule.
- OpenCode raw backend errors reach the mapper before presentation flattening.
  Generic 429 responses and native retries do not establish quota exhaustion.
- Generic ACP has no universal reset field. Inspect each adapter's actual error
  data/extensions; provider behavior can differ. Billing/credit exhaustion with
  no reset is unschedulable. Native application UI or displayed text alone does
  not establish a usable timestamp through Sesori's driven protocol.

Existing error messages remain visible, including errors with unknown resets.
Other descriptors report quota support as unavailable until their provider and
terminal-turn binding are verified. There is no shared model-name allowlist.
Enabling an unavailable harness returns 501; disabling an existing preference
remains available. Known resets use a two-minute buffer and one ordinary
`Continue.` attempt. Non-idle readiness pauses checks for five minutes; unknown
resets never schedule. Manual send, Stop, archive and newer native activity cancel
the current wait while retaining the preference for later quota interruptions.

## Individual queued-prompt cancellation

| Harness / boundary | Status |
|---|---|
| Pi and Claude, still bridge-pending | ✅ Implemented before dispatch; successful cancellation prevents backend submission. |
| Pi and Claude, already dispatched and awaiting user echo | 🚫 Individual cancellation is not supported through the driven seam; retained rows show Sending without trash. Immediate steering remains enabled. |
| ACP adapters, including OMP, before prompt-frame writing | ✅ Implemented; a cancelled pending entry never writes its prompt. Once writing starts, cancellation is refused and the row reports Sending until the user-message projection arrives. An OMP follow-up being steered reports Sending the same way; one OMP does not admit returns to Queued and can be cancelled again. |
| OpenCode and Codex | No retained queue entries through this API; this does not claim a native per-item cancellation capability. |

Pi's installed 0.85.1 RPC `clear_queue` clears **all** steering/follow-up work,
including extension-owned input, and carries no Sesori prompt IDs. It cannot
safely implement deletion of one row; Sesori does not clear/replay that native
queue. This limit is verified from installed 0.85.1 native source and has not
been re-checked on the current target (1.10.0) or floor (0.99.0). Dispatch-state and
cancellation evidence is synthetic plugin/bridge/core/widget coverage, not a new
live authenticated run. Older public bridge payloads without dispatch ownership
remain explicitly unknown and retain best-effort cancellation. Only a reported
dispatched state suppresses trash. A late cancellation refusal is not success:
the client reports it without hiding still-live input; existing queue events and
reconnect snapshots keep the displayed state authoritative.

## Side questions

A side question answers from what the session already knows, runs no tools,
leaves a running turn alone and is never written to the main transcript.

| Harness | Native seam | Sesori availability |
|---|---|---|
| Claude Code | `side_question` control request in `-p` stream-json, with `history` (verified 2.1.322) | ✅ Native, mid-turn, no tools, no transcript write. CLIs without the handler get "update Claude Code" |
| Codex | Experimental `thread/sample` (since 0.164.0; mid-turn with `allowInProgressTurn` from 0.169.0) | ✅ Native, mid-turn, no tools, no rollout write. History goes in the prompt: whole from 0.172.0, which removed the 4,000-byte cap; 0.164 to 0.171 enforce the cap, so there, and when the app-server names no version, the oldest text is trimmed first. PATH Codex before 0.164 always gets "update Codex"; 0.164 to 0.168 answer only between turns |
| OpenCode | `/btw` only on its dev branch; session fork exists | ⬜ Phase-2 fork fallback |
| Pi | No side question; RPC `fork`/`clone` | ⬜ Phase-2 fork fallback |
| Oh My Pi | RPC-only `btw`, not over ACP; ACP `session/fork` | ⬜ Phase-2 fork fallback |
| Hermes, Grok Build, Cursor, GitHub Copilot, Antigravity, DeepSeek | TUI-only; whole-session fork via the vendor or the ACP draft | ⬜ Phase-2 fork fallback where the fork plan provides a fork. Otherwise 🚫, with the verified version |

Merging a side chat into its session (Merge into chat) is available wherever
side questions are, so on Claude Code and Codex. The summary is one more side
question, and a refusal or failure falls back to the raw exchanges. The merged notice
joins a running turn on a harness that steers and otherwise arrives after the
turn ends.

Claude Code (live probe against 2.1.322 with haiku, 2026-11-15):

- An ask during a streaming main turn answered in about 3 s; the main turn kept
  streaming and finished normally. Every message frame seen meanwhile belonged
  to the main turn: the side question emits only the control frames
  `control_request_progress` and its `control_response` on stdout.
- An ask on an idle resident process, and as the first frame after a cold
  `--resume`, answered from the conversation.
- Follow-ups pass earlier exchanges as `history`; the answer used them.
- The session `.jsonl` never contained the question or answer. A cold-resume
  ask appends only a `cost-state` accounting record.
- An unknown subtype fails with `Unsupported control request subtype: <name>`,
  which Sesori maps to "update Claude Code". The first CLI release with the
  handler is unknown. The plan's research found it in 2.1.321 to 2.1.325;
  2.1.322 and 2.1.325 were probed live.
- `control_cancel_request` ends the ask with "Side question cancelled". Sesori
  sends it when its own 3-minute wait ends, below the CLI's 11-minute deadline.
- A mid-turn ask sends the model the running turn's prompt as well as the
  question. With a non-Claude model behind a proxy (2026-11-16), some mid-turn
  asks got an answer to that prompt instead of the question, on 2.1.322,
  2.1.323 and 2.1.325 alike. That answer took as long as the main reply, so it
  looked as if the ask had waited for the turn. The request is built inside
  the CLI, so Sesori can't shape it.

Claude Code (live probe against 2.1.325 with haiku, 2026-11-16):

- Mid-turn asks with a real Claude model also fail occasionally: 1 of 5 asks,
  the one sent earliest in the stream, came back only after the main turn's
  `result`, holding the main turn's whole reply with `synthetic: false`.
  Later asks answered in 2 to 4 s. Through a proxied model it happened more
  often. Filed upstream as
  [anthropics/claude-code#110490](https://github.com/anthropics/claude-code/issues/110490).
- Sesori catches only this exact echo: an answer equal, after trimming, to
  the final reply of a turn that ended while the ask was out is refused as
  `repeatedRunningReply`, and the app says it couldn't answer while Claude
  Code was busy, with Retry. A real answer that happens to equal such a reply
  is refused too, which costs only a re-ask. An answer to the running turn's
  prompt in other words (the proxy case above) is not caught.

Codex (live probe against 0.169.0 with a local test provider, 2026-11-15):

- A mid-turn ask answered in about 1.3 s while the turn kept running and then
  completed normally. The rollout never contained the side question.
- An idle ask and a follow-up with history in the prompt both answered from
  the conversation. The rollout stayed byte-identical and no rollout file was
  added.
- An over-budget history was trimmed to exactly 4,000 bytes and still answered
  from the newest exchange.
- On 0.172.0 (2026-11-24, same isolated setup), the app-server's
  `initialize` version lifted the cap: a 12,655-byte prompt carrying all 12
  earlier exchanges was answered, and the request held every exchange.
- A stale turn id fails with "sample source turn must be the latest turn",
  which shows as a failed ask with Retry.

## Edit and fork

Editing rewinds the conversation in place: the edited message and everything
after it leave the session, then the edited message is sent. Files are never
touched. An edit of a session's first message has no native point before it,
so the bridge swaps in a new harness session instead, on every harness. Edits run only
on a message that opens a turn; a follow-up sent while the agent was working is
refused with a reason (⬜ for Claude Code, which can cut at a single message;
🚫 for Codex, which cuts only between turns).

| Harness | Edit and resend (rewind in place) | Fork from a message |
|---|---|---|
| Claude Code | ✅ Respawn with `--resume=<id> --resume-session-at=<parent of the edited prompt>`, then the ordinary send. Verified live on 2026-11-15 with Claude Code 2.1.221 and 2.1.322. Idle sessions only. A prompt before the latest compaction (🚫: the CLI resumes only from the latest compaction on) and a CLI without `--resume-session-at` are refused with a reason before the transcript changes | ✅ Sesori writes the kept active branch, through the kept turn's last record, to `<new id>.jsonl` under the fork's id; the first prompt then runs `--resume=<new id>`. Verified live on 2026-11-15 with Claude Code 2.1.322. The origin is only read, so it may be running. A point before a compaction forks from the full turns before it, leaving the compaction behind; a message off the active branch and an origin without a transcript are refused with a reason. Sub-agent transcripts stay with the origin |
| Codex | ✅ `thread/revert {beforeTurnId}` then `turn/start`. Verified live on 2026-11-15 with Codex 0.167.2. Older PATH runtimes without `thread/revert` (0.139.0 answers "unknown variant"), legacy non-paginated threads and ephemeral threads are refused with a reason before anything changes. A session 0.139.0 wrote has no `UserMessage` items, so its edit is refused as `legacySession` before the runtime is asked. A follow-up steered into a turn is 🚫: Codex reverts only whole turns | ✅ `thread/fork {lastTurnId}` into a new persisted thread in the same directory; the source is not loaded, so it can run a later turn or be archived. Verified live on 2026-11-15 with Codex 0.169.0. Runtimes before 0.143.0 predate `lastTurnId`; by their source they ignore the unknown field and would copy the whole thread (not run live), so they are refused with that reason first, even for a message their rollout can't place, before anything is created, as are an unknown message, a missing rollout and a turn still running. A reply that a steered follow-up continued in the same native turn is 🚫: Codex forks only whole turns. Deleting a source keeps the rollouts a fork builds on and `thread/archive`s them, which Codex allows and forks keep reading |
| Every other harness | ⬜ Not implemented yet for in-place rewinds; the bridge accepts a first-message swap, but the app shows no Edit because the harness does not declare `rewind` | ⬜ Not implemented yet |

Claude Code (live probes against 2.1.221 and 2.1.322 in a scratch config
directory, 2026-11-15):

- The new prompt's `parentUuid` is the entry Sesori resumes at, and a later
  plain `--resume` continues from the edited branch. A respawn at the cut
  without a prompt appends only a `cost-state` record, so the transcript is not
  changed until the edited prompt is sent.
- The first message has no entry before it. The bridge edits it by swapping in
  a new session, and the plugin refuses it if asked to rewind there.
- 2.1.322 resumes only from the latest compaction on: an entry before it fails
  with `No message found with message.uuid of: …`. Sesori refuses such a prompt
  before stopping the session.
- An unknown entry fails the same way on both versions, and the CLI exits
  before answering `initialize`. A CLI that does not know the flag exits with
  `error: unknown option`, which Sesori reports as "This Claude Code version
  can't edit messages from Sesori."
- On 2.1.322, `--resume=<id> --fork-session --session-id=<new> --resume-session-at=<entry>`
  writes nothing until the first prompt, then copies the kept chain with the
  same `uuid`s, rewrites only `sessionId`, and drops metadata records such as
  `last-prompt`. It does not copy `<id>/subagents/`. Sesori therefore writes
  that copy itself when the fork is created, so the fork has history before its
  first prompt and needs no fork flags. A plain `--resume=<new>` of the written
  file reports the new id and parents the next prompt to the kept turn's last
  record.
- A fork written from before a compaction holds no compaction, and a
  `--resume=<new>` of it sends the full turns before the compaction
  (checked live on 2.1.322 on 2026-11-16). Only an edit must stay after the
  latest compaction, because it resumes the original transcript.

## Explicit shell-command presentation

Ordinary tools retain name, bounded title, status and attachments; only
adapter-verified shell commands retain command/output/error. Subtask outcome/error
summaries are separate and remain available. All retained tool text is
rune-bounded at live/history wire projection. Live events keep the released
title alias for older clients; transcript pages omit a shell tool's title when
it equals its `shellCommand`. A page request that asks for `onExpand` tool
output gets each finished tool that has output or error as a summary, and the
bridge serves that detail through `POST /session/tool-output`, which the app
fetches when the tool's row is expanded. The bridge applies
this after the plugin boundary, so it covers every harness below that retains
output; it adds no gap beyond the command sources listed here.

| Harness | Status and established command source |
|---|---|
| Claude | Implemented: exact `Bash` input command, retained through tool-result correlation and transcript replay. |
| OpenCode | Implemented: exact `bash` tool input command (v2's `shell` tool, which aliases `bash`, included) in generated SSE/REST tool parts. |
| Codex | Implemented: `commandExecution.command`, `exec_command` arguments, literal single-invocation code-mode commands, and correlated command-execution evidence. Normalized `shell` names and arbitrary JavaScript/title text are not authority. |
| Pi | Implemented: `bash` tool-call arguments and typed `bashExecution.command`, live and replay. |
| Grok | Implemented: exact `_meta["x.ai/tool"].name == "run_terminal_command"` plus typed `rawInput.command`. Evidence is the owning repository fixture, not a fresh upstream capture. |
| Antigravity | Implemented: canonical native command normalized from `CommandLine`, `command_line`, `commandLine`, `command`, or native output command aliases. Evidence is owning generated DTOs corroborated against pinned `AntigravityProtocol.ts` and synthetic fixtures; no new upstream/runtime verification. |
| Muse Code | Implemented: `rawInput.command` of Muse's own `bash` tool, live and replay, also for a refused command. The output is taken out of the JSON result Muse ends a command with; a result that can't be read is shown as it came. Verified live on 2026-12-31 on `1.5.1` and `1.5.5` with a scripted model. |
| Hermes | Implemented: the command Hermes puts after `$ ` in a call titled `terminal: …`, live and replay. The output is taken out of Hermes's `terminal result` frame; one it doesn't know is shown as it came. Hermes itself cuts long output to about 500 characters. Verified live on 2026-12-31 on `1.0.8` and `1.1.2` with a scripted model. |
| OMP | Implemented: `rawInput.command` of a call titled `$ …`, live and replay. The output comes from `rawOutput`, because OMP's content repeats the command and the output. Verified live on 2026-12-31 on `19.9.1`, `19.8.6` and `17.2.13` with a scripted model. |
| Cursor | Implemented: `rawInput.command`, which only its shell tool sends, live and replay. The output comes from `rawOutput`. Cursor reports every call as completed, so a nonzero exit code, or no `rawOutput` at all (a refused command), is mapped to failed. Verified live on 2026-12-31 on `2026.12.15`. |
| DeepSeek | Implemented: the title of an `execute` call, which is the whole command, live and replay. A refusal's reason is shown without the Markdown fence DeepSeek puts around it. The adapter doesn't pass on a command's exit code, so one that ran and failed shows as finished, with its output. Verified live on 2026-12-31 on adapter `0.3.1` with a scripted model. |
| Copilot | Implemented: `rawInput.command` of its `execute` calls, live and replay. Copilot reports a finished command as completed whatever its exit code and ends the output with `<shellId: N completed with exit code N>`; the bridge drops that line and maps a nonzero code to failed. A command moved to the background shows only that it started. Verified live on 2026-12-31 on `1.0.129`, offline with a scripted model. |

Generic ACP does not infer commands from titles, execute kinds, arbitrary content,
or command-shaped inputs. Adapter command evidence merges through the same live
and replay hook; status/output-only updates retain the last verified command.
Codex code-mode extraction accepts JSON argument objects or a literal first `cmd`
property in one real `tools.exec_command` invocation (single/double quotes and
whitespace accepted). Expressions, multiple commands and other JavaScript forms
need trustworthy correlated command-execution evidence; raw scripts never become
commands. No general JavaScript parser or runtime execution is involved.

## Ordinary tool titles

Non-shell tool cards show a bounded title naming what the tool touched (file
path, search pattern, skill, URL) instead of only the tool name; output and
errors stay stripped. Skills load through a file read of their `SKILL.md` on
harnesses without a dedicated skill tool, so the read path is the skill signal.

| Harness | Status and title source |
|---|---|
| Claude | ✅ Tool input `skill`, `file_path`, `notebook_path`, `pattern`, `path`, `url`, or `query`, first present; live tracker and transcript replay. |
| Pi | ✅ Tool-call arguments `pattern`, then `path`; live from `toolcall_end`/`message_end` and replay. `toolcall_start` carries no arguments, so the title first appears with the running or terminal update. |
| OpenCode | ✅ Native tool part `title`. |
| Codex | ✅ Argument-derived title (`cmd`, `command`, `path`, `filePath`, `query`, else bounded raw arguments). |
| Grok, Antigravity, Copilot, Cursor, OMP, Hermes, DeepSeek | ✅ Agent-supplied ACP `tool_call` title, when the agent sends one; Sesori does not derive titles from ACP inputs. A call without `kind` uses its title as the tool name and drops the title, so the card does not say it twice. OMP's own tool name, sent as a top-level `name` outside the ACP schema (from `18.18.8`), names its cards before `kind`, so task, wait and ask no longer read "Other"; the other ACP harnesses keep `kind`. |

## Live timers

"Working…" ticks the time since the running turn's latest user message was
sent: a message sent mid-turn, else the prompt that opened the turn, from that
message's `time.created`. Each mid-turn message restarts it; automation does
not. A prompt the bridge held before delivery counts from the bridge's
acceptance instead, on a screen that saw it held. Without either time it reads
plain "Working…"; the client never starts its own clock.

| Harness | Prompt sent time |
|---|---|
| OpenCode, Codex, Pi, DeepSeek | ✅ Live and after reload. |
| Claude | ✅ Live from the `--replay-user-messages` echo's `timestamp` (verified 2026-09-26 on CLI 2.1.281), and after reload from the transcript record. A slash command's synthetic bubble is stamped at dispatch. A message sent mid-turn is stamped when the CLI picks it up at its next tool step, so the restart waits for that step. |
| Grok, Antigravity, Copilot, Cursor, Hermes, OMP | ✅ For prompts Sesori sent: ACP carries no message time, so the bridge stamps the instant it dispatched the prompt (or created the session for a first prompt). A prompt read back from the harness's own history (`session/load`) stays undated, so a turn it opens shows plain "Working…". |

The Prompts screen shows each prompt's time and groups the prompts under day
headers from the same prompt time. Where it is missing the row leaves its time
empty and sits in a "No date" group; a session with no timed prompt shows no
times and no day headers.

| Harness | Prompts screen times |
|---|---|
| OpenCode, Codex, Pi, DeepSeek, Claude | ✅ Live and after reload. |
| Grok, Antigravity, Copilot, Cursor, Hermes, OMP | ✅ For prompts Sesori sent, from the bridge's dispatch stamp. A prompt read back from the harness's own history has no time and sits in "No date". |

Prompt numbers on the Prompts screen come from the bridge's own message
history, so every harness numbers its prompts. An older bridge sends no count,
and the rows show no numbers.

While only sub-agents run (the bridge reports the main agent's turn over, and
it streams nothing and runs no step of its own), the transcript shows "N sub-agents running in the background · time"
and "You can keep chatting meanwhile." The time counts from the earliest
running sub-agent's start. On every harness that is when the bridge saw it go
busy after seeing it not busy (live or in a status read), so a resumed sub-agent
counts from its resume. Otherwise (an older bridge, or a sub-agent first seen
already busy, as after a bridge restart) it falls back to the `time.created` of
the message holding its sub-agent step, else the child session's own
`time.created`, as the table lists. With
none, the row shows no timer. The second line claims that a prompt sent now reaches the
main agent at once; no harness where the row shows queues it behind the
sub-agents. A main agent blocked on a foreground sub-agent is still mid-turn
(`mainAgentRunning`), so the row stays hidden and the running sub-agent step
shows instead: a prompt sent then waits for the sub-agent to return. Claude
and the ACP harnesses republish the activity summary when the main turn ends
with sub-agents still running; a bridge released before this does not, so the
flag stays set there and "Working…" shows in place of the row until the
sub-agents finish.

| Harness | Fallback start (no bridge busy time) | Prompt while sub-agents run |
|---|---|---|
| Claude | ✅ The sub-agent step's message time. | ✅ For background `Agent` calls (`run_in_background`): the turn ends at launch, and a prompt is written to the CLI at once and starts a turn. A foreground `Agent` call keeps the turn running, so the row does not show; verified live 2026-09-26 on the Claude CLI (stream-json): a prompt sent 8 s into a foreground call was taken up only when the call returned 11 s later. |
| Codex | ✅ The sub-agent step's message time. | ✅ `turn/start` at once. Verified live 2026-09-26 on codex-cli 0.156.1 (app-server): the parent's turn ended with its sub-agent still running `sleep 90`, and a new prompt started a parent turn answered in 2 s. |
| OpenCode | ✅ The child session's `time.created`. | ✅ For background children the parent is idle and `prompt_async` starts a turn. On releases before 2.3.0 a foreground Task is the parent's own running step, so the row does not show. From 2.3.0 there are no foreground sub-agents: every `subagent` call returns at launch (probed live on 2.3.0, 2026-11-16). |
| DeepSeek | ✅ The sub-agent step's message time. | ✅ By code, not probed live (the adapter is not installed on the probe machine): the parent idles while a background child runs, and the shared ACP path sends `session/prompt` at once. A foreground child keeps the parent's turn running, so the row does not show. A prompt that meets DeepSeek's own follow-up turn after a child settles is unconfirmed. |
| Grok | ✅ The child session's `time.created`: a saved child's `created_at`, else its `updated_at`, else the instant the bridge first stored the child. | ✅ `session/prompt` at once while the root is idle. A prompt sent during the wake turn that follows a finished sub-agent cancels that turn and is then answered. |
| Cursor | Not applicable: the root turn stays open while any sub-agent runs, so the row never shows. | Not applicable: a follow-up prompt is stop-and-send, and the root cancel stops every sub-agent, background ones included. |
| OMP | Not applicable: no running sub-agent lifecycle reaches the client, so the row never shows. | Not applicable: from 18.20.1 the parent's prompt stays open while sub-agents or background jobs can resume it (verified live for a background job on 18.21.0, 2026-11-16), so the parent stays busy and a follow-up queues. |
| Antigravity, Copilot, Hermes, Pi | Not applicable: no running sub-agent lifecycle reaches the client, so the row never shows. | Not applicable. |

## OpenCode v2 adapter

Startup selects the v2 adapter for 2.0.11 or newer; the generated surface and managed downloads target 2.7.0.
V1 PATH behavior is unchanged (minimum 1.14.0). Managed v1 upgrades migrate the native database one-way.

| Capability | Status |
|---|---|
| Explicit parent-linked creation | Not implemented. The native create API accepts `parentID` since 2.0.23, but no Sesori flow creates parent-linked sessions and the 2.0.11 floor lacks it, so the request is refused before mutation. Native forks remain standalone roots, never children of their source. |
| Conditional/external form rendering | Not implemented; native-only. Visible replies preserve native keys/types and numeric bounds; native validation remains authoritative. |
| Native archival | Not implemented: OpenCode `2.1.0`+ archives natively (`PATCH /api/session/{id}` with `archived`), but the `2.0.11` minimum cannot; archival stays in the bridge database. |
| Prompt/compaction correlation | Implemented with caller-supplied native IDs and stateless projection. |
| Skills | Implemented. `GET /api/skill` (2.0.11+) lists built-in, project and user skills; Sesori lists each as a `PluginCommandSource.skill` command named by its id, after the native commands, and hides a skill whose id matches a native command name or `compact`, since those names run the command. Running one sends a prompt with the arguments as text and the skill as a `skills` attachment, the same way OpenCode's own clients invoke it; the server adds the skill's instructions to that turn. The user message shows only the arguments, so a skill run with no arguments leaves no user bubble. Verified live on 2.2.7. |
| Custom-command correlation | Not supported by the native command route: no caller ID or result ID is exposed. Command dispatch still waits for native acceptance. |
| Option catalog change events | Implemented for `agent.updated`, `command.updated`, `provider.updated` and `model.updated` (empty payloads in 2.2.7): each rereads the options of every project the bridge already holds a catalog for, so the next picker open shows the change. 2.2.7 sends them when a cold location finishes loading and after it notices an edited `opencode.json`, agent or command file; credential changes announce `provider.updated` per its source, which was not probed live. The bridge opens a project and new sessions by the project's real path, because 2.2.7 watches only that path and misses file edits in a location opened through a symlink (for example macOS `/tmp`); the project keeps the path the user opened, and a path that no longer exists is sent unchanged. A session or loaded location keeps the directory OpenCode reports, so a session created through the symlink earlier still reads that location's options until OpenCode reloads it. `skill.updated` refreshes the same way, so an added or edited skill shows up too (verified live on 2.2.7 by adding a project skill). |
| Shared background server | Implemented. When OpenCode's own `opencode serve --service` is registered, healthy and 2.0.11 or newer, the bridge uses it instead of spawning a private server. When none is running in managed mode without an explicit `--opencode-bin`, the bridge runs `opencode service start` with the selected runtime and uses that service, which keeps running after the bridge stops, as one started by the TUI does. The phone, TUI and desktop then share one server's turns, events, permissions, forms and Stop. When the service stops or moves, the plugin fails after a 5-second debounce and the next request re-attaches, starting the service again if needed. Turn it off with `--opencode-no-shared-service`, an explicit `--opencode-bin`, or OpenCode's `opencode service set disabled true`. When the selected runtime is older than the 2.0.11 floor (including OpenCode 1), or the start fails or times out, the bridge spawns its own server, and a service started later on the same database can resume that server's in-flight turns a second time. OpenCode-specific: no other harness has a shared server, and OpenCode 1 has no service. |

## Background commands

A shell an agent leaves running after its turn ends (Claude's `Bash` with `run_in_background`, for example) is
listed in the active-session summary as a background command, so the session reads as waiting on that command
rather than working, and **Stop** on its row ends just that command. On every harness that lists them, the session is idle
meanwhile: the reply is done, so the composer shows Send. Verified 2026-12-08 on Claude Code
2.1.335.

| Harness | Listed while running | Stop one |
| --- | --- | --- |
| Claude | ✅ From `task_started` (`local_bash`) still running after the turn's result, with the first line of the `Bash` or `Monitor` command and the time the bridge saw it start. The session goes idle, and the process stays resident until the shell ends, whose completion wakes the agent into a new turn. A follow-up with a different effort restarts the process, which stops the shell. A shell mid-turn stays the main agent's work, since the CLI announces foreground shells with the same frame. | ✅ `stop_task`; the shell ends `stopped`, which opens no wake-up turn. |
| Codex | ⬜ A unified-exec command can outlive `turn/completed`, and the plugin already parses its `commandExecution` start and end; the session goes idle meanwhile. Listing needs the still-open item after the turn and a received-time start. | ⬜ `thread/backgroundTerminals/terminate` (experimental) exists; not wired or verified. |
| OpenCode v2 | ⬜ Background `shell` runs report `shell.created`, `shell.exited` and `GET /api/shell` with command and start time; none is in the generated surface yet. The session goes idle meanwhile. | ⬜ `DELETE /api/shell/:id`; not wired. |
| Grok | ⬜ A backgrounded `run_terminal_command` reports no end the plugin parses; `x.ai/task_backgrounded` and a `background_tasks` snapshot are not checked live. | ⬜ `x.ai/task/kill` is not checked live. |
| DeepSeek | ⬜ Background `bash` jobs exist, but the adapter forwards only sub-agent jobs; it would need to report shells. | ⬜ Needs an adapter method over its `jobs.kill`. |
| Oh My Pi, Cursor, Copilot | 🚫 Background shells exist, but no start or end reaches ACP. OMP keeps the prompt open until the job's follow-up turn ends. | 🚫 No client request. |
| Hermes, Antigravity | 🚫 No background command lifecycle over ACP. | 🚫 |
| OpenCode v1, Pi | 🚫 No background shell mode found. | 🚫 |

After a restart, the notice to Sesori and its agents names the background commands the stop ended:

| Harness | Named in the restart notice |
| --- | --- |
| Claude, Codex | ✅ Read from the harness just before the stop. |
| OpenCode v2 | Not needed on the shared server: its commands run on. ⬜ On a private server they end and aren't named. |
| Grok, DeepSeek | ⬜ Needs the listing above first. |
| Oh My Pi, Cursor, Copilot, Hermes, Antigravity | 🚫 No background command reaches the bridge. |
| OpenCode v1, Pi | No background shell mode found, so none to name. |

## Processes a harness leaves running

When the bridge stops a harness process it started to end with it (bridge shutdown, plugin restart), it signals that
process and everything descending from it at that moment, detached processes included, for every harness, except
that it skips a helper the harness shares with processes Sesori does not own (OMP's daemon below). Windows
does this with `taskkill /T`, except for a harness with such helpers, which it kills process by process from one
`Win32_Process` snapshot; POSIX reads one `ps` snapshot just before each signal. A process that already left the
tree (its parent exited earlier) or started after the snapshot is not reached, and when the `ps` snapshot fails
only the process itself is signalled. After `kill -9` of the bridge on macOS or Linux, the next bridge start with the
same data folder ends every harness process the dead bridge left, with what descends from it and except those shared
helpers, before any plugin starts. A command whose harness process already exited on its own by then is not found.
When one can't be ended, Claude Code and Pi refuse prompts to sessions in its folder until it is gone; for the
others only the bridge log says so.
Windows ends them through the job object at the kill itself; Oh My Pi and Hermes start outside it and are not covered.

| Harness | Detail |
| --- | --- |
| Oh My Pi | 🚫 OMP keeps named services past its own exit by design: in ACP mode it forces `launch.persist` on, so a `bash` call with a `name` runs as a service under OMP's shared helper, which OMP spawns detached on first use and which exits on its own once nothing is connected and no persistent unit runs. From 19.0.0 that helper is one per-user daemon (`__omp_worker_daemon`, under `~/.omp/run/daemon` or `OMP_DAEMON_DIR`) that also hosts language servers, PTYs and model workers for every `omp` process of the user; before 19.0.0 it is a per-project broker (`__omp_worker_daemon_broker`), next to machine-wide tiny title (`__omp_worker_tiny_inference`) and mnemopi embedding (`__omp_worker_mnemopi_embed_server`) workers that the bridge spares the same way. 18.x's MLX tiny title worker is a staged Python script without a stable argument, so stopping Sesori's `omp` still ends it when that process spawned it (from the source, not probed). 19.0.0 does not adopt brokers or services an older version started. From 19.1.0 the daemon also hosts the MCP servers of terminal sessions (`mcp.shared`, idle stop after `mcp.idleStopMinutes`); ACP sessions do not use it, because OMP runs them with `enableMCP: false` and keeps client-declared servers such as Sesori's own in the `omp acp` process, which ends them on stop (probed on 19.1.0, macOS, 2026-11-21, and again on 19.1.1, 2026-11-23, 19.2.0, 2026-11-25, 19.2.1, 2026-11-26, 19.3.0, 2026-11-29, 19.4.0, 2026-11-30, and 19.4.2, 2026-12-03: every request to the server came from `omp acp`, no daemon started, nothing remained after SIGTERM). ✅ On macOS and Linux the bridge leaves that helper and everything under it running, whichever `omp` process spawned it: stopping Sesori's `omp` ends that process and the ordinary tool commands it runs, while terminal sessions keep their daemon and services. Services Sesori's process started keep running until stopped with `omp ps stop <name>`, and the helper exits once its last service stops. From 19.2.1 the agent can also adopt a process its bash call left running (`cmd &`, `nohup`) as a named service with `o2ctl services add <name> <pid>`; from 19.4.10 `o2ctl services` is available only to interactive hosts, so an ACP agent can no longer adopt one (named `bash` launches still work; from the source, not probed). The daemon supervises it where it already is, so while it is still a descendant of Sesori's `omp`, a stop ends it like any tool command (from the source, not probed). Verified live on OMP 19.0.0 and 18.22.2, macOS, 2026-11-19, with Sesori's process spawning the helper and stopped mid tool call. ✅ Windows does the same: Sesori starts `omp` outside its kill-on-close job object, so the helper `omp` spawns does not join it (from 19.3.0 the helper also breaks away from any job object that allows it, upstream #20722, from the source), and a stop reads the process table (CIM `Win32_Process`) and force-kills `omp` and each descendant on its own instead of using `taskkill /T`, skipping the helper and everything under it. Because `omp` is outside the job, a bridge crash does not end it; an idle `omp acp` exits on its own when its stdin closes, but on 19.3.0 and 19.4.0 one waiting on the model mid-turn was still running 20 s after its stdin closed (probed on macOS, 2026-11-30). Verified on the Bridge CI Windows runner with stand-in processes, not with OMP itself. |

## Managed runtime

| Capability | Claude | OpenCode | Antigravity | Codex | Copilot | Cursor | Hermes | Pi | OMP | DeepSeek | Grok | Muse |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Installed on request | ✅ Through Anthropic's own installer | ✅ | ✅ | ✅ | ✅ | ✅ | 🚫 | ✅ | ✅ | ✅ | 🚫 | ✅ |
| Superseded managed runtime upgraded automatically on bridge start | 🚫 | ✅ | ✅ | ✅ | ✅ | ✅ | 🚫 | ✅ | ✅ | ✅ | 🚫 | ✅ |

Antigravity can explicitly download Google's proprietary official CLI `1.5.29` directly from Google's
`storage.googleapis.com/antigravity-public` bucket. Before choosing Install, review
[Google's terms](https://antigravity.google/terms) and
[Antigravity documentation](https://antigravity.google/docs/). Sesori pins and verifies six assets: macOS
x64/arm64 and Linux x64/arm64 as `.tar.gz` archives holding only the `antigravity` binary, and Windows x64/arm64 as a
bare `.exe`. Archive listing/extraction commands use a conservative two-minute bound, and the binary must pass the
isolated initialize-only identity check before placement at `<stateDir>/antigravity/1.5.29/`. A configured
`--antigravity-bin` remains authoritative and removes Install; otherwise only the managed binary is used, never PATH.
Linux needs no extra extractor. Native runs of the managed installation on each target have not been recorded for
`1.5.29`. The [Antigravity operator guide](ANTIGRAVITY.md) covers the exact version, manual setup, pasted-code login and
retained-history behavior. Implemented marks here do not claim completed authenticated end-to-end verification.

Muse Code is installed as one of six pinned raw executables from Meta's `muse-stable` channel at
`lookaside.facebook.com`, each verified against its pinned sha256; `1.4.28` is the minimum.
Verified live on macOS arm64 in an isolated HOME (1.4.28 on 2026-12-11, the pinned 1.5.1 on 2026-12-21); other native
targets have not been run.
Sesori drives Muse through `muse serve` (Muse's own JSON-RPC protocol) behind an in-process ACP adapter. Image prompts,
history (`session/resume` or `session/read`), `session/list` import and `/compact` (as `session/compact`) were checked
live on 1.4.28 and 1.5.1 with a custom endpoint and no Meta account; a signed-in run has not checked them yet.

Claude, Hermes, and Grok have no Sesori-managed runtime at all: they resolve a
user-installed CLI from PATH or an explicit binary option. For Claude, Install
runs Anthropic's official installer and the bridge also looks in `~/.local/bin`,
where that puts it; Claude Code updates itself. Separately, standard descriptors
can identify an outdated default PATH runtime; updating it stays with the user
for every harness, because the bridge never runs a harness updater.

The managed startup upgrade only replaces a runtime Sesori already manages. A machine with no
managed version directory keeps the explicit Install action; it never downloads
a runtime the user has not asked for.

### Harness settings contract limitations (verified 2026-09-07)

These gaps apply to every registered harness through the current management wire seam
(`shared/sesori_shared/lib/src/models/sesori/plugin_management.dart` and install-progress SSE).
They do not claim that a harness's native CLI could never implement an equivalent feature.

| Capability through the current management seam | Status |
|---|---|
| Client-controlled automatic-update preference | 🚫 Not supported: no preference or command; existing bridge-start managed upgrades are unchanged. |
| Pause/stop/cancel a managed installation | 🚫 Not supported: no command or stopped outcome; these UI controls remain hidden. |
| Distinct update-required setup status | ✅ `runtimeOutdated` with optional sanitized version; no update action yet. |
| Newer version than the user's own usable copy | ✅ `newerRuntimeVersion`, from the plugin's own target and never a network check: Claude Code, Codex, OpenCode 2.x, GitHub Copilot, Cursor, Pi, Oh My Pi, Grok Build 2.x, Hermes Agent, Muse Code and DeepSeek. 🚫 Not for OpenCode 1.x and Grok Build 1.x (release lines of their own) or Antigravity (exact version only). ⚠️ A Codex that lives inside its own desktop app counts as the user's own copy; only an update of that app brings it forward. |
| Enabled preference when runtime is unknown | 🚫 Not supported: unknown does not prove disabled; clients omit the switch. |
| Overall installation percentage or active-session count | 🚫 Not supported: only optional download percentage and idle/busy/unknown work state are reported. |
| Replay a failed installation observed by this client within the connection | ✅ Implemented for every harness advertising installation; memory only, not cross-device history. |

## Reopening a session whose model is gone

Only OMP and Codex are assessed here. Other harnesses are not assessed.

| Harness | Status |
|---|---|
| OMP | 🚫 Not supported from `18.6.3` (probed live on `18.6.3`; unchanged in the `18.12.6` and `18.19.0` sources, not probed live there): OMP's ACP `session/load` and `session/resume` refuse a stored session whose saved model can no longer be used ("Could not restore model"), by upstream design. A prompt on such a session fails with an inline error that names the model. Opening its history while the bridge store is stale serves the history the bridge already stores, with a persistent banner saying the session can't be continued. A session the bridge holds no record of still fails to open. Its persisted cleanup is retried at bridge startup. Upstream: https://github.com/can1357/oh-my-pi/issues/14806. |
| Codex | ✅ From codex-cli `0.168.0` a thread whose model provider is still defined in the config resumes on that provider even after the default provider changes (upstream #59503; probed live on `0.169.0` with an isolated `CODEX_HOME`, 2026-11-15: `thread/resume` returned the thread's provider and the next turn completed). 🚫 Not supported when the thread's provider is no longer defined, or a managed policy requires another provider, by upstream design: `thread/resume` answers JSON-RPC `-32600` with `data` `{"type": "modelProviderNotConfigured", "modelProvider": <thread's>}` (probed live on `0.169.0`) or `modelProviderPolicyConflict`. PATH installs from `0.166.0` to `0.167.x` also refuse a thread whose provider merely differs from the default (probed live on `0.167.1`, 2026-11-12): `data` `{"type": "modelProviderMismatch", "modelProvider": <thread's>, "currentModelProvider": <configured>}`; per the schema, `modelProviderNotConfigured` carries only the thread's provider and `modelProviderPolicyConflict` adds `requiredModelProvider`. The send fails with a 409: a mismatch names both providers and how to switch back, not-configured names the thread's provider and says to add it back to the config, and a policy conflict names both providers and says the session can't be continued. The app shows that message as a second line under "Couldn't send", with Retry and Remove. |

## Failure reasons shown to the user

A refused send shows a second line under "Couldn't send", and a harness that failed to start shows one under "Failed"
in the harness list, as a row on its detail page, in the new-session harness picker and in the desktop tray popover,
only when the plugin wrote a sentence for the user (`PluginRefusalException`, `PluginStartException.userFacing`).
Every other failure keeps the generic wording; raw backend errors are never shown as these reasons. Harnesses not
listed have no plugin-written reason for either failure today (⬜). "Managed process" covers the shared server start
used by Codex and OpenCode: the configured port in use, no port it could start on, not ready in time, and the
harness exiting while starting.

| Harness | Refused send | Failed start |
|---|---|---|
| Codex | ✅ Model provider mismatch, not configured, or policy conflict | ✅ No runnable `codex` binary; managed process |
| OpenCode | ⬜ | ✅ `--opencode-no-password` with OpenCode 2; version below the v2 minimum; managed process |
| GitHub Copilot | ⬜ | ✅ No supported Copilot CLI |
| Antigravity | ⬜ | ✅ Runtime missing, rejected, unsupported, unreadable, or failing its startup check |

## External session activity

Every pull-to-refresh imports from each routable harness. The import moves an
existing session's time forward to the time the harness reports, so work done
in the harness's own terminal or desktop app reorders the list after the next
pull. The bridge keeps its monotonic timestamp merge and local title overrides.
Apart from a manual refresh, the only import is the automatic hydration import
each harness runs when it becomes ready, until its completion marker for the
current catalog version is recorded; after that, outside activity reaches the
list at the next pull. Opening a session also catches outside turns in that one
session without an import (see "Opening a session").

| Harness | Status |
|---|---|
| Claude Code | ✅ The newest timestamped record in the transcript's last 64 KiB, re-read on every scan; the modification time only when that window has none. The transcript's modification time alone is not activity: the CLI appends untimestamped metadata such as `cost-state` when its process exits (observed in real CLI `2.1.319` transcripts on 2026-11-09) (#2462). |
| Codex | ✅ Newest of rollout modification time, session-index activity and creation time, so terminal and desktop work counts even when the session index is stale or absent. Verified live on `0.167.0` (2026-11-09): a `codex exec resume` turn moved its session to the top after one pull. |
| OpenCode | ✅ The session's `time_updated`, from the read-only database snapshot or the running server. |
| Pi | ✅ Session file modification time, re-read on every scan. |
| OMP | ✅ ACP `session/list` `updatedAt`. Verified live on `18.18.5` (2026-11-09): Sesori's long-running ACP process reports a turn made by a separate `omp -c -p` process, and one pull moved the session to the top. |
| Grok | ✅ Root sessions: ACP `session/list` `updatedAt`, verified live on `1.0.30` (2026-11-09) against a long-running ACP process after a separate `grok -c -p` turn. Sub-agent sessions use `summary.json` `updated_at`, not verified live. |
| Hermes | ✅ Sessions created through ACP, whose `updatedAt` Hermes re-reads from its database on every `session/list`. 🚫 Sessions started in the Hermes CLI or desktop app: Hermes's ACP `session/list` returns only sessions whose source is `acp` (read in the v0.21.5 source, not verified live). |
| DeepSeek | 🚫 Sesori starts DeepSeek with a bridge-owned `--state-dir`, so sessions a DeepSeek CLI keeps in its own state are not in the store Sesori lists. |
| Cursor, Copilot, Antigravity | Not verified: the time is the ACP `session/list` `updatedAt` each harness reports. |

### Opening a session

Opening a session the store already holds asks its harness for that one
session's activity time without starting the harness. When the time is newer
than what the store caught up to, the open shows the stored transcript at once
and the bridge re-reads the session in the background. The turns run in the
harness's own terminal are then appended without a pull. Otherwise the store is
served with the harness untouched. Only apps that send `backgroundRefresh` get
the check; older apps wait for the re-read as before. Store-only reads and
older pages skip the check.

| Harness | Status |
|---|---|
| Claude Code | ✅ Root sessions: the same tail-record time the catalog scan reads, from the one transcript named for the session. Sub-agent sessions are not checked. Verified live on `2.1.323` (2026-11-12): a `claude -p -c` turn made while the bridge was stopped appeared on the first open after restart, with no pull. |
| Codex | ✅ Rollout modification time, found under the day its UUIDv7 id encodes. A session-index-only change, such as a rename in another client, is not noticed. Verified live on `0.167.2` (2026-11-12) the same way, with a `codex exec resume` turn. |
| OpenCode | ✅ The session's `time_updated` row, from `session_v2` once OpenCode 2.x migrated the database, else `session`. Verified live on `2.2.7` (2026-11-12) the same way, with an `opencode run -c` turn. 🚫 Attach mode (`--no-auto-start`): the attached server need not use the database the bridge would resolve. |
| Pi | ✅ Session file modification time, from the session directory configured for the session's folder. Verified live on `1.5.2` (2026-11-12): a `pi -c -p` turn made while the bridge was stopped appeared on the first open after restart, with no pull. Not supported: a terminal turn in a session that Sesori's own Pi process still holds stays hidden, because the re-read replays that process's history and Pi does not support two writers on one session file. |
| OMP, Grok, Hermes, DeepSeek, Cursor, Copilot, Antigravity | 🚫 ACP reports activity only through `session/list` on a running agent process; there is no bounded read without starting it. Outside turns appear after the next pull. Hermes, whose clients share one gateway, is better off while it runs: a turn another client sends to a session Sesori has loaded streams in, and reopening the chat shows it in full without a pull. |

## Workspace trust

From `2026.12.14`, Cursor refuses `session/new`, `session/load` and
`session/resume` in a folder it does not trust ("Workspace Trust Required"),
and its ACP has no per-session trust option. The user decided on 2026-12-15
that choosing a project in Sesori trusts it in Cursor, with no extra prompt.
Before Sesori creates, resumes or reads a Cursor session in a folder, and
before options discovery for a selected project, it runs a short-lived
`cursor-agent acp --trust` by absolute path, started in the resolved folder,
once per folder per bridge run. That writes Cursor's own trust marker
(`~/.cursor/projects/<slug>/.workspace-trusted`) before it answers
`initialize`, so every Cursor process accepts the folder and its subfolders. A
trusted folder also lets Cursor load that folder's own `.cursor` project
configuration. The filesystem root, the home folder and folders above home are
never trusted.
Verified live on `2026.12.14-b001b4d` (2026-12-15) and `2026.12.15-99da7c2` (2026-12-16) in an isolated HOME.

## Pending requests on archive

Whatever the harness reports, an archived session never counts as running or
awaiting input in the bridge's activity summary, which every archive refreshes
at once, and the bridge lists none of its pending requests.

| Harness | Archiving cancels the session's own pending requests |
|---|---|
| Claude Code, Codex, Pi, every ACP harness | ✅ Nothing else could answer them once the session is read-only. |
| OpenCode | ⬜ Not implemented: they stay pending in OpenCode's server, which OpenCode's own clients can share, until something answers them there. |

## Commands the harness runs without asking

A session that asks for approval shows every request the harness sends. A
harness can still decide some commands itself, under its own built-in rules or
with its own reviewer, without sending one, so there is nothing for Sesori to
show.

| Harness | Status |
|---|---|
| Codex | From `0.180.0`, with an OpenAI provider, the workspace-write sandbox and no `approvals_reviewer` in the user's config, Codex's own reviewer (`auto_review`) decides what it used to ask the user, and sends no request. Sesori keeps that default; `approvals_reviewer = "user"` in the Codex config brings the cards back, and older versions ask unless the config says otherwise. A resumed or forked thread keeps the reviewer it started with. YOLO cannot overrule a refusal, since no request reaches the bridge. A refused command's row is a failed one whose output is Codex's refusal with the reviewer's reason. After several refusals in a turn Codex ends it, see [Stopped turns](#stopped-turns); for the command that ended it, Codex stores only "aborted by user after ...". Checked on 2026-12-31 against the real `0.179.0` and `0.180.0` app-servers with a scripted model: the default each starts a thread with, the refused command, the ended turn and the next prompt completing. |
| Grok | Its fixed list of read-only shell commands, plus bare `mkdir` and `touch`, runs without a request in every permission mode, also outside the project (Grok's bundled permissions guide). Verified live on 2026-12-22 on `1.0.116`: over raw ACP `touch` and `mkdir` sent no `session/request_permission`, while `cp`, `echo x > file` and `curl` did; through the bridge, in a session that asks, `curl` and `python3` were shown and their rejection held. An `ask` rule in the user's Grok config makes Grok ask for these too (from the guide, not run). |
| Muse Code | A new session starts in Muse's Auto-review: a reviewer model decides what Muse would ask, and only what it passes on becomes a request. Verified live on 2026-12-31 through a sandbox bridge with a scripted reviewer: on `1.5.5` an approved command ran and a refused one did not, both without a request, and Muse gave the reviewer's reason to the model; on `1.5.1` and `1.5.5` a passed-on command was shown, allowing once ran it and rejecting held. When the reviewer gives no verdict, `1.5.1` asked, while `1.5.5` refuses the command without a request and tells the model to try later; the turn goes on. A refused command's row in Sesori is a failed `bash` step with the command and Muse's reason. |
| Hermes | In its default `approvals.mode: smart`, a model reviews each command Hermes flags as dangerous, and one it approves runs without a request. Verified live on 2026-12-22 on `1.0.8` through a sandbox bridge: in the default mode, two `rm -rf` commands on a test folder ran without a request, and Hermes logged a model approval check for each; with `approvals.mode: manual` in the Hermes config, the same command was shown both times, allowing once ran it and rejecting held. From the source, not run: the model can also deny a command or pass it on to the user, and `1.0.6` has the same default and the same review code. |

## Requests the harness withdrew

A harness can stop waiting for an approval or question without Sesori
answering it: another client answered it, or an interrupted turn abandoned it.
Where the harness says so, Sesori retires the card the same way as an answered
one and sends nothing back. Every ACP harness also retires what a session still
has pending when the agent answers that session's prompt, since an ended turn
cannot be waiting on the user; this covers requests abandoned silently.

| Harness | Status |
|---|---|
| Codex | ✅ `serverRequest/resolved {threadId, requestId}` retires the request with that exact JSON-RPC id. Verified live on `0.167.2` (2026-11-12): interrupting a turn with a pending command approval sends it with the approval's id, and on `0.167.1` the app's approval sheet closed in the same run. |
| Pi | ✅ For a select, confirm or input dialog with a timeout, Pi resolves the dialog itself when it expires; the plugin runs the same timer and retires the card without answering. Editor dialogs have no Pi timeout: the plugin's own timer answers Pi `cancelled`, which is a cancellation, not a withdrawal. |
| Copilot | 🚫 `1.0.109` sends no withdrawal for a pending ACP permission request when its turn is cancelled. Verified live (2026-11-12): after `session/cancel` the prompt ends `cancelled` and the open `session/request_permission` gets no `$/cancel_request` or other notice. Its runtime has no `$/cancel_request` string. Sesori's own stop already retires the card; one abandoned any other way closes when its turn ends (shared ACP turn-end rule), or on stop, close, delete, archive or connection disposal. Other ways a Copilot turn can end were not probed. |
| OMP | ✅ ACP `$/cancel_request {requestId}` retires the request with that exact JSON-RPC id; the handling is shared by every ACP harness. Verified live on `18.19.0` (2026-11-12): steering into a turn with a pending approval sends it for the approval's id, then OMP fails the tool call and finishes the turn. `session/cancel` sends nothing, and OMP has no approval timeout; Sesori's own Stop already retires the card. |
| Claude Code | ✅ `control_cancel_request {request_id}` retires the `can_use_tool` ask (or elicitation) with that request id. Source only, not run live (`2.1.322` bundle): the CLI sends it when the ask's abort signal fires, that is a turn interrupt, a `PermissionRequest` hook in the user's settings deciding first, a Remote Control answer, or a permission recheck behind a server-side flag. It has no ask timeout for stdio hosts. |
| OpenCode v2 | ✅ An answer from any client arrives as `permission.replied` and retires the card. An interrupt drops pending permissions with no reply event, so `session.execution.interrupted` (reason user, superseded or inactivity) retires every pending permission of that session, which also covers Sesori's own Stop. Verified live on `2.2.7` (2026-11-12): after the interrupt a late reply gets `404`. OpenCode has no permission timeout. |
| OpenCode v1 | Not verified: it announces each reply through its own events, whichever client answered. What an interrupt does to a pending permission was not probed. |
| DeepSeek | ✅ Already handled: the adapter's `deepseek/input/cancel {sessionId}` retires every pending request of the session when a turn is cancelled, a session stops or a sub-agent is interrupted. It never withdraws a single `session/request_permission` and has no timeout. Source only, not run live (`0.2.2`). |
| Hermes | ✅ Hermes sends no `$/cancel_request`. When its own approval timeout fires (`approvals.timeout`, default 300 s) it only fails the command's step with "BLOCKED: Command timed out without user response"; the bridge takes back the one open approval of that session for that command, and the step reads "Not run: nobody answered in time". Two open approvals for the same command cannot be told apart, so both stay. When another Hermes viewer answers, Hermes closes the approval's own tool call (`perm-check-N`, `edit-approval-N`), which takes the card back (source of `1.0.8` and `1.1.2`, not run live). A file edit that times out reports the same text as a refused one ("Edit approval denied by ACP client", sent before the file tool runs), so its card goes too and the step reads "Not run: refused or not answered in time". A step refused in Sesori reads "You didn't allow this step", also after a restart: Hermes's history keeps a refused command's own text, and for a refused file edit the bridge keeps its stored words over that shared text. A late answer says how the approval ended. 🚫 `execute_code` has a text of its own; its card stays until the turn ends, which retires them through the shared ACP turn-end rule, or until Stop, delete, archive or disposal. Verified live on `1.0.8` and `1.1.2` (2026-12-31) with an 8 s timeout: the unanswered card went at once while the next command's card stayed and could be answered. Sesori's own Stop retires the card on `0.23.1` (2026-11-12). |
| Grok | 🚫 `1.0.77` sends no `$/cancel_request`. Verified live (2026-11-12): `session/cancel` sends its own `interaction_resolved` for the tool call and the prompt ends `cancelled`; Sesori's own Stop already retires the card. Its 600 s client-permission backstop did not fire on Sesori's `--no-leader stdio` launch in 660 s. |
| Cursor | 🚫 Not checked live: no request withdrawal or permission timeout is known, and a cancelled prompt is expected to leave the request open. Sesori's own Stop retires the card, and any card still pending closes when the turn ends (shared ACP turn-end rule). |
| Antigravity | 🚫 `1.5.2` has no request withdrawal or permission timeout. Source only, not run live: a cancelled turn drops its pending request without a message (`1.5.2` source says ACP withdraws a request only by cancelling the turn; not re-checked on 1.5.29). Sesori's own Stop retires the card, and any card still pending closes when the turn ends (shared ACP turn-end rule). |

## Session deletion

How deletion works for every ACP harness is in
[session archiving and deletion](regression/session-archiving-and-deletion.md). Known limits:

| Harness | Limit |
|---|---|
| Hermes | A turn runs in a gateway process shared by every Hermes client; on a normal Mac launchd owns it, so ending Sesori's Hermes process does not end the turn. See [the shared gateway](#the-shared-hermes-gateway). A deleted session's own background command keeps running after the delete, as in Hermes itself (verified live on `1.0.8`). |

### The shared Hermes gateway

When `session/close` does not show that a deleted session's turn ended, Sesori stops exactly that turn through
`hermes gateway attach` (Hermes `0.23.1` or newer): it reads the session's turn number and interrupts only that turn, so
other sessions keep running. It does so only for sessions Sesori created, which it records in one empty file each that
survives a bridge restart.

Verified live on 2026-12-22 on `1.0.8` on macOS, with Hermes alone and no bridge, on a gateway started by Hermes and on
one launchd owned: the turn stopped, its queued message did not run, another session's turn finished, and the stop also
reached a turn whose Hermes process was already gone. It still found the session after `/compress`.

Also verified on `1.0.8` with Sesori's own Hermes plugin outside the bridge: deleting a session with an open permission
request ended its turn within two seconds and the command never ran, both in the process that asked and in a new one
after the first was killed. Another client's turn on the same gateway ran to its end each time.

The turn runs on, and Sesori logs why, when the delete can't stop it:

- The session was created before this version of Sesori, or elsewhere, so there is no record that Sesori started it.
- Hermes `0.22.1` and `0.22.3` to `0.23.0` run turns in the gateway but have no `gateway attach`. Other versions before
  `0.23.1` run turns in Sesori's own Hermes process, where they end with it (both read from the source, not run).
- The gateway answers for another session id, or with a state or refusal Sesori does not know.

A turn that runs on can also write its removed worktree folder back, for example with `mkdir -p <folder>/build`
(verified live); Sesori does not remove it a second time.

Sesori never ends the gateway itself, whoever started it, because the user's own turns run there too. Every other
process its Hermes process started still ends with it; a gateway nobody uses exits on its own after ten minutes. What
happens to a turn Sesori started:

- An orderly bridge stop or restart cancels it first, on every platform: the turn ends, its running command is
  interrupted and an open permission request is refused (verified live).
- After a crash, a kill or a cancel that gets no answer in time, it runs on to its end. It already did where launchd
  owned the gateway; now also on Linux and Windows. When Sesori's Hermes process starts again, it asks the gateway once
  which sessions run a turn and follows those Sesori started, each over its own connection until the turn ends. Such a
  session is busy, a message sent to it waits and goes out once after the turn, Stop interrupts exactly that turn, and
  the history is read again at its end, so the answer appears in an open chat too (verified live on `1.0.8` through the
  full bridge and the phone app). When the gateway does not confirm the stop, the app says so and nothing is dropped.
  Sesori does not show such a turn's output while it runs. Sesori pings that connection every 60 seconds, so a
  gateway that froze is noticed within two minutes and dialled again. A working gateway answered within 1.1 s, and within
  9.1 s with 11 busy sessions on a loaded computer. If the gateway stops answering for a few minutes while the turn runs,
  Sesori takes the turn for over. A Hermes without `gateway attach` shows the session as interrupted, as before.
- A permission request such a turn has open, or opens later, is refused after Hermes's own timeout, 300 seconds by
  default, and the command does not run. Sesori shows the session as busy and does not show the request; Stop ends the
  turn sooner. A Hermes set to approve commands automatically runs them without asking.

Limits:

- Windows was not run live. Linux was, once, in a container on `1.0.8` with the plugin outside the bridge: after a kill,
  the gateway, Sesori's turn and another client's turn ran on, and deleting the session from a new process stopped only
  Sesori's turn.
- On Windows, Hermes starts outside the bridge's job object, as Oh My Pi does, so after a bridge crash Windows no
  longer ends its processes (read from the source).
- When Hermes's files are replaced while the gateway runs, the gateway keeps the old version loaded until it exits
  (read from the source).

## Stop on archive

Archiving a running root session first runs the bridge's Stop with `stop` (the turn and its running sub-agents),
waits up to five seconds, then archives whatever the outcome; a failed, refused or slow stop is logged and the
backend may finish cancelling after the archive. The app's own follow-up stop of busy descendants is not
repeated, so the reach is each harness's own Stop, per [Sub-agents](#sub-agents). A worktree cleanup the
archive would refuse is refused before the stop, leaving the session running.

| Harness | Archiving a running session stops it |
|---|---|
| Claude Code | ✅ `interrupt` stops background sub-agents with the turn. |
| OpenCode v2 | ✅ The root and its working sub-agents at any depth. |
| OpenCode v1 | ✅ The root and its running direct children; a background grandchild keeps running under the archived root. |
| Codex | ✅ The root and its known running descendants, one `turn/interrupt` each. |
| Cursor | ✅ One root `session/cancel`, which cascades; its 20-second settle wait outlasts the archive's 5. |
| Grok | ✅ The root and a snapshot of its running descendants. |
| DeepSeek | ✅ Native subtree stop. |
| Pi, and Antigravity, Copilot, Hermes, OMP (no sub-agents exposed) | ✅ The turn. |

## Stopped turns

A user Stop ends the turn with a quiet grey "Stopped" line instead of a red error row. The plugin that sees the
harness's own stop record marks its error row `kind: stopped`; the line never shows the harness's wording. An older
app ignores `kind` and shows the row's text in red.

| Harness | Live | After reload |
|---|---|---|
| Pi | ✅ `stopReason: aborted`. | ✅ The same record. |
| OpenCode v1 | ✅ `MessageAbortedError`. | ✅ The same record. |
| OpenCode v2 | ✅ Error type `aborted`. | ✅ The same record. |
| OMP | ✅ The shared ACP plugin's line, as below. | ✅ OMP's "Interrupted by user", which it records only for a stopped reply that produced nothing, folds into the live line. For a reply that streamed first, the bridge keeps the live line while the replay holds the turn's prompt. |
| Hermes, Cursor, DeepSeek, Grok, Copilot, Antigravity | ✅ The shared ACP plugin marks a turn the user's Stop cancelled, when the harness ends it with `stopReason: cancelled`. | ✅ They record no stop; the bridge keeps the live line while the replay holds the turn's prompt. |
| Claude Code | ✅ The CLI's `[Request interrupted by user]` record (`… for tool use` when a tool was cut off), streamed before the turn's result. | ✅ The same record, by its uuid; the CLI's `<synthetic>` "No response requested." reply after it is hidden. |
| Codex | ✅ `turn/completed` `interrupted` for a turn a Stop interrupted, keyed by the turn id. | ✅ Rollout `turn_aborted` with reason `interrupted`, keyed by its turn id. |

Pi and OpenCode do not tell a user Stop from another abort of the turn, so any abort they record reads Stopped.

A permission the user refuses ends the turn on some harnesses. That turn ends with "Stopped · You didn't allow this
step", never red: the row is `kind: stopped` with `permissionRefused: true`. An older app ignores the field and shows
the plain "Stopped" line. Where the agent goes on after the refusal, nothing is added. A user Stop stays "Stopped" and
an error stays the error, also after an earlier refusal in the same turn.

| Harness | After a refused permission (live on 2026-12-31, scripted model) |
|---|---|
| Grok 2.0.25 | ✅ Ends the turn (`cancelled`); the line. |
| OpenCode v2 2.7.0 | ✅ Ends the turn (`aborted`); the line. Only the tool call's fixed text "The user declined this tool call" tells it from a Stop, so a reworded one reads plain "Stopped". |
| OpenCode v1 1.19.6 | ✅ Ends the turn with no error on the message; the line, from the refused call's fixed text in the turn's last reply. With `continue_loop_on_deny` the agent goes on and there is no line. |
| Antigravity 1.5.29 | ⚠️ Ends the turn (`end_turn`) with nothing after the refused step, seen on the raw protocol only; the line by the shared ACP rule. |
| Copilot 1.0.129 | ✅ Ends the turn after its own text "Info: Operation cancelled by user", which its history does not keep. The bridge drops exactly that text after a refused call, so the line comes by the shared ACP rule. |
| Muse 1.5.1, OMP 19.9.1, Hermes 1.0.8, DeepSeek adapter 0.3.1 | The agent goes on; no line. |
| Cursor | ❓ Not tested; the shared ACP rule decides. |

The shared ACP rule: the user refused a permission, no text, thinking, new step or allowed permission followed, and the
turn ended with `end_turn` or `cancelled` without a Stop. The harness does not record it, so the bridge keeps the live
line like a Stopped one.

Codex (0.169.0) records the interrupt a bridge shutdown sends the same way as a user Stop, so such a turn reads Stopped
after a reload although it showed no Stopped line live. Claude Code (2.1.325) does too when the CLI writes its interrupt
record before the shutdown ends the process, which a shutdown does not wait for. A Claude Code Stop waits up to 2
seconds after the CLI acknowledges the interrupt for the turn's record and result, which arrive within milliseconds,
including for a turn the CLI started on its own, such as a wakeup.

A turn Codex's own approvals reviewer ended after too many refusals also ends `interrupted`, but it is a failure with
Codex's sentence, never "Stopped". Codex says the sentence only live, in a `guardianWarning` just before the turn ends,
and its rollout looks like a user Stop. The bridge's chat history therefore keeps the live row over the replayed one.
A session the bridge did not watch live reads "Stopped". Sesori leaves Codex's `auto_review.circuit_break_action`
alone: a user who sets it to `strict` gets the sentence in the turn's `error` and rollout, which Sesori reads too.

Codex (0.169.0) writes no rollout item for the reply text it was streaming when a Stop interrupted it, so the bridge
snapshots that text live.

The bridge's chat history keeps the live rows that the replay lacks of a turn with a row marked `kind: stopped` (a
user Stop), its streamed reply and its Stopped row alike, for as long as the replay still holds the turn's prompt. A
Stopped line shown live therefore stays after a reload on every harness, including those that record no stop; a
rollback that removes the prompt removes them too. Rows not marked stopped, such as OMP's "Request was aborted"
notices, stay failures and this rule keeps none of them. A session the bridge did not watch live shows only what the
harness recorded.

On the ACP harnesses a shutdown, a plugin restart or a follow-up that replaces the running turn cancels it without a
Stopped line, and so does a Stop that lands before the prompt reached the agent. A turn that already showed a failed-turn
notice (see [Failed-turn notices sent as text](#failed-turn-notices-sent-as-text)) keeps that notice as its one row.

Hermes 0.21.5 keeps a `session/cancel` that reaches an idle session and refuses that session's next prompt with "Stopped
waiting for another Hermes process on this session. Your message was not processed." So the Hermes plugin sends no
cancel while the session has no turn running or queued and no sub-agent work. Verified live on 2026-11-16 on the test
proxy: after a Stop on an idle session, the next prompt is answered. ⚠️ A Stop that reaches Hermes just after its turn
ended can still cost the next prompt, which then needs resending.

### Taking back a prompt stopped before any reply

| Harness | Sesori availability |
|---|---|
| Every harness | ⬜ Not implemented: a Stop that lands before the model writes anything leaves the prompt in the transcript; Sesori does not remove it and put its text back in the composer. |

OpenCode's own clients do this since 2.4.2. Sesori tracks it here and has not planned it.

## Token usage per turn

For a harness marked ✅, the bridge reports one token count per finished turn, whether it completed, failed or was
interrupted. Each plugin splits the harness's own numbers into input, cache read, cache write and output that never
overlap. Usage from before the bridge saw the turn start is never counted, so a gap is an undercount. The event
and its send rules are in [Analytics](regression/analytics.md).

| Harness | Counted | Source and known gaps |
|---|---|---|
| Claude Code | ✅ | Growth of `modelUsage` in the turn's `result`, sub-agents included. Misses the sub-agents of a resumed session's first turn. |
| Codex | ✅ | Growth of the thread's `total` in `thread/tokenUsage/updated`; each sub-agent thread counts on its own. Its input includes cached input, which the plugin takes out. Can miss the first turn of a resumed or forked thread, or of a sub-agent that inherited history. Misses a turn that exceeded the context length. |
| OpenCode v2 | ✅ | Sum of the turn's `session.step.ended` and `session.step.failed` tokens, with reasoning added to output. Misses the calls that write a session title or compact it. |
| Grok | ✅ | Growth of the session's total in `_x.ai/session/usage`, read after each `turn_completed`. It holds foreground and background sub-agents (verified 2.0.25); a background one counts with the next turn that ends after it. Its input includes cached input, which the plugin takes out. Always too low, never too high: misses the calls that write a title or summary or compact the session, a call cut off mid-reply, a turn cut off by a restart, background sub-agents with no turn after them, and, when a read fails, that turn and the next one whose read works. |
| OpenCode v1 | ❌ | Reports usage, but v1 support is ending. |
| Pi, OMP | ❌ | Usage is visible in their messages, but the bridge doesn't read it. |
| Antigravity, DeepSeek | ❌ | The prompt response carries one prompt's `usage`, but the bridge doesn't read it. DeepSeek's leaves out sub-agents. |
| Copilot, Hermes | ❌ | The prompt response carries `usage` as a running session total, but the bridge doesn't read it. Hermes' leaves out sub-agents. |
| Muse Code | ❌ | Documented in `session/tokenUsage`, per model call, but the bridge doesn't read it. |
| Cursor | ❌ | Can't be counted: it reports no usage in the mode the bridge runs. |

A call cut off mid-reply reports nothing on Codex, Grok and OpenCode, and only a partial output count on Claude Code.

## Interrupted turns

The bridge records a running turn for every harness from the session's busy and idle status, with no plugin
involvement but one read. After a restart it resolves each leftover turn from the owning plugin's session status:
still busy is adopted, idle becomes Interrupted (see
[session-history-and-recovery.md](regression/session-history-and-recovery.md)). OpenCode 2 on the shared background
server keeps running a turn after the bridge dies: a turn still busy at restart is adopted and shows no Interrupted
line. One that finished while the bridge was down reads idle, so the plugin asks OpenCode how the session's newest
turn ended (`FinishedTurnPluginApi`): `outcome` `succeeded` with `time.idle` not before `time.busy`. Then it counts as
finished and its answer is read. After the server died mid-turn `time.busy` is the newer one, so that turn stays
Interrupted, as does one that failed or was stopped. OpenCode 1 and the other harnesses don't implement it.

## Pre-start catalog import

| Capability | OpenCode |
|---|---|
| Metadata-only import before harness startup | ✅ |

OpenCode can read a safely identified local SQLite database as a coherent,
read-only snapshot. The reader consumes the OpenCode 1.x project,
project-directory, and session schema (verified on 1.18.19) and safely falls back
to live import when that contract is absent or invalid, or when OpenCode 2.x has
migrated the database. Other harnesses retain their existing
plugin-backed import; no pre-start capability claim is made for them.
All harnesses cold-started only by import fallback or by session options
discovery use the shared five-minute transient idle residency cap.

## Option pickers

| Capability | Claude | OpenCode | Antigravity | Codex | Copilot | Cursor | Hermes | Pi | OMP | DeepSeek | Grok |
|---|---|---|---|---|---|---|---|---|---|---|---|
| Effort variants listed strongest first, default declared separately | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ⬜¹⁷ | ✅ | ✅ | ✅ | ✅ |
| Anthropic and OpenAI models listed strongest first | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | 🚫¹⁸ | ✅ |

The picker shows each plugin's declared order. Every plugin ranks through the
shared `CatalogStrengthOrder`; models of other vendors keep the plugin's own
order after the ranked ones (OpenCode newest release first, others backend
order). Antigravity's account-advertised order remains for its unranked models.
Exact account IDs ending in `-high`, `-medium`, or `-low` become strongest-first
variants only when labels carry the matching suffix. Its pre-chat catalog uses
one retained hidden no-prompt native session because the pinned runtime exposes
models only from new/resume responses and has no deletion capability.

Antigravity uses the official `1.5.29` CLI and a plugin-owned Zed compatibility
identity (`clientInfo.name: zed`, title `Sesori Bridge (Zed compatibility)`) for
live, replay and validation processes. Google's packaged model
selection filters non-Gemini models in `1.2.1`; from `1.3.0` it retains them only for
recognized client identities. Every account-advertised Gemini, Claude or GPT
model is mapped under the existing Antigravity OAuth provider and dispatched
with its exact native ID. Synthetic mixed-provider catalogs and initialize
requests are tested; native authenticated catalog/third-party execution is
unverified. Actual availability still depends on Google's account entitlements.

### Context-size choice

| Harness | Status |
|---|---|
| GitHub Copilot | ⬜ Not implemented. 1.0.116 adds a "Context Size" session option for supported models; its ACP category and values are unverified (they need a signed-in `session/new`). If it reused the `model`, `mode` or `thought_level` category and came first, the shared ACP option parser would read it as that picker. |
| Every other harness | ⬜ Not implemented (not assessed). |

## Fast mode

| Harness | Status |
|---|---|
| Codex | ✅ Implemented. |
| Claude | ✅ Implemented for the Opus models the CLI reports as supporting it; fast turns draw on the account's extra usage. |
| Hermes | ⬜ Not implemented. Hermes 0.23.0+ offers a service-tier `configOptions` entry for models that support fast mode (read in the 0.23.1 source, not verified live). |
| OpenCode, Antigravity, Copilot, Cursor, Pi, OMP, DeepSeek, Grok | ⬜ Not implemented (not assessed). |

Codex advertises fast mode per model as a `model/list` service tier: a model
offering a `serviceTiers` entry with id `"priority"` (Codex's "Fast" tier, e.g.
"2x speed, increased usage") reports `PluginModel.fastMode` as available with
a 30-minute prompt-cache lifetime; Codex has no account-level availability
signal. A selected
session's `fastMode` is sent as `serviceTier` on every `turn/start` —
`"priority"` when on, `"default"` when off, which explicitly returns the
thread to standard speed rather than leaving it on whatever tier a prior turn
set (verified against codex-cli 0.156.1's `generate-json-schema` output: the
sibling `TurnStartParams.serviceTierForTurn` field documents 'Use "default"
for standard speed', and `serviceTier` shares the same tier vocabulary) — and
on `thread/start` when a new session is created with fast mode on, so its
first turn already runs fast.

Claude Code reports fast-mode support per model as `supportsFastMode: true` in
the stream-json `initialize` response (omitted for models without it; in CLI
2.1.281 only some Opus models carry it), which sets `PluginModel.fastMode`. Its
prompt-cache lifetime follows the handshake's `account`: 60 minutes when it
reports a `subscriptionType` (which wins even beside `apiProvider`), 5 minutes
when it reports `apiProvider` without `subscriptionType` (an API key, Bedrock,
or Vertex), and 60 minutes when it reports neither. Account shapes verified
against CLI 2.1.325 on 2026-11-15. Fast mode is not a launch flag: a fresh process
starts with it off, and the plugin sends the `apply_flag_settings`
control request (`{"subtype":"apply_flag_settings","settings":{"fastMode":…}}`, the shape the Agent SDK's `applyFlagSettings` sends) before a turn whenever the session's choice
differs from what the resident process last applied. The CLI acknowledges the
setting even when the model or account cannot use fast mode (for example, extra
usage turned off) and then serves at standard speed. The plugin reads the
handshake's account-level `fast_mode_disabled_reason` and reports those models
as unavailable with a closed reason: extra usage disabled (`extra_usage_disabled`),
not on the plan (`free`), disabled by the organization (`preference`,
`model_not_allowed`), or unknown (`not_first_party`, `disabled_by_env`,
`unknown`, and unmapped values, which are logged). In CLI 2.1.281 the
`sdk_opt_in_required` reason precedes the account checks and masks them, so the
catalog probe opts in with `apply_flag_settings {fastMode: true}` and
sends a second `initialize`, whose reason is the real account state (verified
live: `sdk_opt_in_required` became `extra_usage_disabled`). The flag is
process-scoped (no settings file changes) and the probe is torn down afterwards.
Only the probe feeds the catalog; user-session handshakes are never used for
availability. If the opt-in or re-read fails, the failure is logged and fast
mode stays offered. The transient `network_error` and `pending` reasons also
keep it offered, with a log. Per-turn reasons from result messages are not tracked.

## Model and effort orbits (touch composer)

Every harness shows the model and its effort as one control, `Model · Level`
(a chip on touch, a pill under a pointer), and its model list sets both: the
selected row carries a strip of exactly the levels the harness reports. On the
touch composer (phone and touch iPad) the chip opens the orbits picker when the
catalog fits, and the model list otherwise. The client decides from the catalog
alone, never the harness name: exactly one provider has available models, every
effort it reports (`none` ignored) is an exact level of `off, minimal, low,
medium, high, xhigh, max, ultra, persistent`, and at least one model reports a level. One
other effort name rejects the whole catalog. The pointer layout always opens the
model list.

| Harness | Status |
|---|---|
| Claude | ✅ Always: one provider and the closed level set `low` to `max`. |
| Codex, Grok, Cursor | ✅ Typically: one provider; levels pass through from the backend, so an off-ladder name would make the chip open the model list instead. |
| Antigravity | ✅ When at least one account model has High, Medium and Low variants; one provider. |
| Copilot | ✅ Typically: one provider. A model's levels are known only once it has been the current model, so the others show as rings without levels. |
| DeepSeek | ✅ Only when exactly one upstream provider is in use; it reports one provider per upstream provider. |
| OpenCode | ✅ Rarely: only with exactly one usable connected provider; it reports one provider per connected provider. |
| Pi | ✅ Only when exactly one provider is in use; its `off` (thinking off) is the weakest level. |
| OMP | ⬜ The chip opens the model list, whose strip offers `auto` first. Every model offers `auto`, which has no place on the ladder, and "All N models" (the only way from the orbits to the list) shows only when the catalog has more models than rings. On macOS it also adds an on-device provider. |
| Hermes | ⬜ The chip opens the model list: it reports no effort levels (see Option pickers), so the list says "No effort setting". |

## Agent selection and harness modes

| Capability | Claude | OpenCode | Antigravity | Codex | Copilot | Cursor | Hermes | Pi | OMP | DeepSeek | Grok |
|---|---|---|---|---|---|---|---|---|---|---|---|
| Agent choice offered in the composer | 🚫 | ✅ | 🚫 | 🚫 | 🚫 | 🚫 | 🚫 | 🚫 | 🚫 | 🚫 | 🚫 |
| Harness mode control (for example Plan or Ask) | ⬜ | ✅ | 🚫 | ⬜ | ⬜ | ⬜ | 🚫 | 🚫 | ⬜ | 🚫 | 🚫 |

Only OpenCode has real agents, and its plan agent is how its mode is chosen.
The composer shows the agent entry only when a harness advertises more than
one selectable agent, so it appears for OpenCode alone. Claude, Codex,
Copilot, Cursor and OMP have modes such as Plan and Ask that Sesori used to
list as agents; since 2026-09-21 each advertises only its default mode
(Cursor always its Agent mode) and Sesori offers no mode control. A mode name
that still arrives from a stored session or new-session default, or from an
app older than v1.8.3, is honoured, never run in the default mode. Naming the
advertised default returns a session left in another mode to the default with
its next prompt.

## Read-only run details

Child sessions and archived sessions cannot prompt, so where the composer would
sit they show the agent, model and effort variant the session ran with as
read-only pills. A value Sesori does not know leaves its pill out. The agent
pill follows the composer's rule and appears only for a harness with an agent
choice; every other harness stamps a placeholder agent. What a child session
shows (verified from plugin code on 2026-09-26):

| Harness | Agent | Model | Variant |
|---|---|---|---|
| Claude | ⬜ placeholder | ✅ | ✅ after a history read |
| OpenCode | ✅ | ✅ | ✅ |
| Codex | ⬜ placeholder | ✅ from history | ✅ from history |
| DeepSeek | 🚫 | ✅ live, 🚫 after a restart | 🚫 |
| Grok | ⬜ placeholder | ✅ live, unverified from history | Unverified from history, 🚫 live |
| Cursor | ⬜ placeholder | ✅ live when Cursor announces it, 🚫 after a restart | 🚫 |
| Pi (forks) | 🚫 | ✅ | ✅ |

Antigravity, Copilot, Hermes and OMP produce no child sessions.

- Claude, Codex and Grok record the sub-agent's type natively, but it only
  labels the parent's subtask tile.
- Claude streams no effort, so a child seen only live names no variant until
  the bridge reads its history. A model the catalog does not list shows its raw
  id.
- OpenCode shows only the model when the child ran without a variant. Right
  after a child compacts, its agent reads `compaction` until its next reply.
- Codex takes a child's model and effort from its rollout's `turn_context`. A
  running child whose rollout is not flushed yet is stamped live with the
  `config.toml` default model until its history is read again. A turn that
  recorded no effort shows no variant.
- DeepSeek's protocol records no model or effort for a child. A child seen live
  carries the root's model at spawn, which is the model the adapter runs it on.
  After a bridge restart its history is stamped with the process default, so
  the model pill shows a guess.
- Grok names a child's model at spawn. History values come from the child's
  `session/load` and have not been checked against a live child.
- Pi has no sub-agents. A session forked in Pi records its parent, so it opens
  as a child session.

Archived sessions of every harness show the agent and model of their newest
agent reply. Archiving clears the bridge's stored defaults and a reply records
no variant, so the model shows without a level (⬜). Display names and the
OpenCode agent choice come from the cached option catalog, so opening an
archived session never wakes its harness. Without a cached catalog the model
shows its id and the agent pill is left out.

## ACP multi-select form questions

| Harness | Sesori implementation | Verification boundary |
|---|---|---|
| OMP | ✅ Live ACP `items.anyOf` string-choice arrays render as checkbox questions; a choice and its paired "other" text property render as one question with an "Other" field; the schema default arrives selected; other string, number and integer properties render as separate custom-text questions (numbers parse back to JSON numbers) | Mapper, OMP plugin, shared bridge contract, and widget tests pass; live `18.19.0` built-in `ask` roundtrip on 2026-11-12 through the headless iOS simulator: default accepted, another option, "Other" text and decline each reached OMP as sent |
| GitHub Copilot | ✅ From `1.0.115`, `ask_user` arrives as an ACP form: string `enum`/`oneOf` choices, `items.anyOf` and `items.enum` arrays, booleans, numbers and free text render as question cards. Copilot tells its model every choice also takes a free-form answer, so each choice question offers custom text, sent as that property's own value (an extra array item for a multi-select). Earlier versions do not send `ask_user` over ACP | Mapper and Copilot plugin tests; live `1.0.115` ACP wire probe on 2026-11-24 (fixture model): choices, multi-selects, free text, off-list answers and decline each reached Copilot as sent. No on-device roundtrip yet |

Property keys, order, independent required flags, and option/custom provenance
are retained, including identical submitted text in separate questions.
Optional omission uses the existing per-question decline in multi-question
forms; single-question decline still rejects the request. Catalog/cleanup
scratch connections do not advertise form support. Other plugins keep their
existing question channels and capability policy; this change makes no new
upstream-support claim for them. See [question regression coverage](regression/questions-and-permissions.md)
for the supported array shape and remaining live check.

## Codex question input

**Implemented:** Codex synchronous user-input requests and asynchronous
assistant-message questions use the existing Sesori question UI and reply API.
Both preserve multiple questions and ordered choices. Async answers steer a
running conversation or resume it while idle; the immediate tool acknowledgement
does not answer the question. Async message metadata was verified against Codex
0.153.4. Older runtimes continue to use their synchronous request path.

**Not implemented:** Masked secret-question entry. Codex requests containing an
`isSecret` question receive an explicit unsupported-input error before any
question card is shown; secret prompts are never downgraded to plain text.

## Setup detection

| Capability | Claude | OpenCode | Antigravity | Codex | Copilot | Cursor | Hermes | Pi | OMP | DeepSeek | Grok | Muse |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Logged-out backend reported as `authenticationRequired` | ✅ | 🚫¹² | ✅ | ✅ | ⬜¹³ | ✅ | ✅ | ✅¹¹ | ✅¹⁴ | ⬜¹⁵ | ✅¹⁶ | ✅²⁰ |

`inspectSetup` owns this state. Where a plugin does not probe credentials it
returns `PluginSetupReady` as soon as it resolves a runtime, so a harness that
is installed but logged into nothing is shown as ready and fails at session
start instead. Sesori-managed installs make this visible: installing the
runtime never authenticates it.

A probe belongs here only when it answers "can this harness serve a turn right
now" without starting a backend or initiating authentication. Counting stored
credentials is not equivalent: a harness with bundled free models or an
environment-supplied key is usable with an empty credential store, and blocking
those installs is worse than the stale ready state this capability replaces.

Hermes reads its model and provider from `hermes status`. A self-updating
Hermes checkout with an unfinished source update rebuilds its TUI, web and
desktop products in front of every command except `--version`/`--help`. That
rebuild takes 50 s or more and outlived the 10 s probe timeout, so each probe
killed and restarted the update. The status probe now sets Hermes' documented
install-probe policy `HERMES_DISABLE_LAZY_INSTALLS=1`, which skips that
launch-time completion; `hermes acp` does not, so the agent launch still
finishes the update (verified against the Hermes canary source, 2026-11-15).
The agent launch answers ACP `initialize` only after the rebuild, so Hermes
raises its handshake deadline from the stock 60 s to 10 minutes; a shorter
deadline killed the agent mid-update and the next launch started over.

The marks above cover setup inspection only. A plugin that raises
`PluginAuthenticationRequiredException` while running blocks further starts and
moves the slot to the state its `recovery` selects: `authenticationRequired` for
`login`, `unavailable` for `externalConfiguration`. For `login`, a harness whose
descriptor sets `setupChecksLogin` (Antigravity, Claude, Codex, Cursor, Grok,
Muse, Oh My Pi and Pi) is first checked again, and is blocked only when that
check doesn't find the login fine, or at once when a session is refused again
within 5 minutes of a good check. Copilot, DeepSeek and Hermes check no login at
setup, so they are blocked at once and stay so until the user's Check setup. So
does every harness for `externalConfiguration`. Copilot raises it with
`login` and the `copilot login` hint after a failed ACP `authenticate`. Claude
raises it with `externalConfiguration` when the gateway behind a custom base URL
rejects a turn, so no login is offered. DeepSeek reports a
provider with no models only as an `authenticationRequired` session-options
result, which leaves the slot unchanged. While a slot is blocked this way,
`GET /plugin` keeps listing the harness with `failureBlock`
(`authenticationRequired` or `unavailable`) and the setup's hint, so the new
session picker can offer it with its blocked notice and Check setup; a harness
that inspection alone reports blocked stays out of that list. The listing lasts
from the shutdown the failure starts until a setup check no longer reports the
login or access refused. This applies to every
harness that raises the exception.

## Managed runtime platform coverage

| Capability | Harness | Sesori implementation | Native verification |
|---|---|---|---|
| Windows ARM64 managed installation | OMP | Implemented: official `omp-windows-arm64.exe`, pinned digest and existing direct-binary install path | Not run for `19.4.8`; install/version/ACP/teardown still needs a native ARM64 host |

OMP's eight mappings retain separate Linux glibc/musl binaries and macOS/Windows
architecture selection. This implementation status is not a native verification
claim. See [runtime installation regression coverage](regression/plugin-runtime-installation.md)
for the platform checks and existing PATH/explicit-binary policy.

## Login initiation

Login is separate from detecting a logged-out backend or installing its runtime.
This table records the current **Sesori-initiated harness/provider login action**,
not login to the Sesori account. "Not implemented" means no such Sesori action;
it does not claim an unprobed upstream ACP/RPC login API is supported or unsupported.

| Harness | Login initiated from Sesori | Current local alternative/setup |
|---|---|---|
| Claude | Implemented: claude.ai sign-in through the browser on macOS and Linux bridges, with a pasted code as the way out and on Windows; "Sign in again" while ready | `claude auth login` on the bridge machine remains an alternative. |
| OpenCode | Not implemented | Local `opencode auth login` or provider configuration. |
| Codex | Implemented: ChatGPT sign-in through the browser, with a device code as the way out; "Sign in again" while ready | Local Codex login/configuration remains an alternative. |
| Copilot | Not implemented | `copilot login` on the bridge machine. |
| Cursor | Implemented: a sign-in page opened from mobile and desktop; the approval is not checked live | `cursor-agent login` on the bridge machine, or `CURSOR_API_KEY`. |
| Hermes | Not implemented | Configure the provider/model through `hermes setup` or `hermes model`. |
| Pi | Not implemented | Run `pi` locally and use `/login`, or configure supported provider credentials. |
| OMP | Not implemented | Run `omp` locally and log into/configure a provider. |
| DeepSeek | Not implemented | Local provider setup; adapter `check` verifies readiness. |
| Grok | Implemented: a sign-in page opened from mobile and desktop; the approval is not checked live | `grok login` on the bridge machine. |
| Muse | Not implemented | `muse login` on the bridge machine. |
| Antigravity | Implemented: personal Google sign-in with a pasted code on mobile and desktop | None needed; the login runs on the bridge. |

Claude, Codex, Antigravity, Cursor and Grok implement `InteractivePluginAuthenticationDescriptor.authenticate`.
Claude drives `claude auth login --claudeai` on the bridge, for claude.ai subscription accounts only. When the app passes
the return on, `BROWSER` names a script of the bridge that receives the sign-in address, and the bridge hands the page's
return to the listener Claude Code opens. Otherwise, on Windows, and after "Use a code instead", the user pastes the code
the page shows, and `BROWSER=true` keeps the host browser closed. That is verified on macOS but not on Windows, where the
host may still open a sign-in tab. See
[Claude Code authentication](regression/claude-code-authentication.md).
Codex signs in through the browser when the app passes the return on, and with a device code otherwise: for older apps,
when the browser way can't start, and after "Use a code instead". The bridge asks its app-server for the sign-in page
(`account/login/start` with `chatgpt` and the hosted success page) and hands the page's return to the listener Codex
opens on the computer. Older Codex versions, and some organisation owners, end on Codex's own local page instead; the
bridge then opens that page. Antigravity uses the same pasted-code UI as Claude: the bridge runs
`antigravity acp --login --gemini-dir <profile>`, sends the `accounts.google.com` URL it prints as the challenge, and
writes the code the user pastes to the CLI's stdin; exit 0 completes the login. See
[Antigravity personal authentication](regression/antigravity-personal-authentication.md). It permits personal Google
OAuth only and uses the same isolated profile for login and live sessions. Ambient Google login is not imported. No row is a general API-key
entry form or a claim of support for every provider authentication method.

Cursor and Grok sign in on a page alone: the bridge runs `NO_OPEN_BROWSER=1 cursor-agent login` or
`grok login --device-auth`, sends the link it prints, and the tool notices the approval itself. What they print was seen on
Cursor `2026.12.15`, Grok `2.0.25` and Grok `1.0.122`: Grok 2 links to cursor.com, Grok 1.x to accounts.x.ai with a code
that the page shows too, and Cursor to cursor.com. Grok 1.x also tries to open its page on the bridge machine. See
[Plugin setup and lifecycle](regression/plugin-setup-and-lifecycle.md).

### Added accounts

Besides the computer's login, a harness can keep added accounts. Each Sesori session runs on one of them: an agent or
the orchestrator can be switched from the app, and a plain session stays on the login it started with. Only the login
changes per account; config, skills, MCP servers and history stay shared. See
[harness accounts](regression/harness-accounts.md).

| Harness | Added accounts | How an account's login is used | Computer "Sign in again" while ready |
|---|---|---|---|
| Claude | ✅ macOS and Linux (`claude setup-token`, the same sign-in); 🚫 Windows | `CLAUDE_CODE_OAUTH_TOKEN` per process; the computer's login is untouched | ✅ New processes read the new login; nothing restarts |
| Codex | ✅ macOS and Linux (the same sign-in into the account's own `CODEX_HOME`); 🚫 Windows | One stdio `codex app-server` per account with `CODEX_HOME=<state>/accounts/<id>/home`; `CODEX_SQLITE_HOME` keeps the bridge's value, else the shared home; the home links shared entries such as `sessions/`, skills and config, but not logins, caches, install state or SQLite files | ✅ Restarts once idle; a busy harness switches after it restarts |
| Every other harness | 🚫 No accounts capability | — | 🚫 |

A Claude computer login is still required before Claude accounts can be added. Accounts are not offered on Windows.

### Account email

Where a harness keeps the login's email on the bridge machine, harness settings and the account chooser
show it under each login's name. Nothing is fetched over the network, and no token leaves the plugin.

| Harness | Computer's login | Added accounts |
|---|---|---|
| Codex | ✅ `email` claim of `tokens.id_token` in `$CODEX_HOME/auth.json` | ✅ Same claim in the account's own home |
| Claude | ✅ `oauthAccount.emailAddress` in `.claude.json` (`$CLAUDE_CONFIG_DIR`, else home) | 🚫 `claude setup-token` keeps no email |
| Cursor | 🚫 No accounts capability | 🚫 No accounts capability |

A Codex login kept in the keychain, or signed in with an API key, has no `auth.json` ID token and shows no
email. The emails are read again when accounts change, a harness becomes ready, or a sign-in completes.
See [plugin setup and lifecycle](regression/plugin-setup-and-lifecycle.md).

Claude Code's Always saves the suggested allow rules for the session only, never
to a settings file. On a file edit, whose only suggestion is switching to
accept-edits mode, Always switches the session to accept-edits, as Claude Code's
own terminal does, so later edits in that session run without asking
(implemented). An explicit Plan selection still applies, and the grant lives in
bridge memory, so a bridge restart ends it. The app shows an "Accepting edits ·
Turn off" line above the composer while the bridge reports the grant, and Turn
off makes the next edit ask again (implemented, through the backend-neutral
`SessionEditsAutoAcceptPluginApi`). When the plugin stops after its idle
timeout, the grant ends without an event, so a connected app keeps the line
until its next snapshot (known limitation). Only Claude Code reports this session-wide
grant: other harnesses' Always grants are per-rule, so they never show the line
(not supported). Commands Claude cannot save a rule for get no Always (not
supported), only Once and Reject.

OpenCode v2 offers Always only when the permission request carries `save`
patterns, as OpenCode Desktop does (implemented). A request with nothing to save,
such as a URL with no savable site or one a managed `experimental.permission.save`
policy forbids saving, gets only Once and Reject, because OpenCode would treat
Always as once (not supported by OpenCode). OpenCode v1 still always offers Always.

Antigravity deliberately omits every persistent `allow_always` choice because
Sesori's current permission contract cannot safely represent persistent approval.
Independently, it excludes any choice of any kind carrying a non-null
`agy.security.warning`, because the warning cannot cross the current contract.
Only unambiguous warning-free `allow_once` and optional `reject_once` choices are
shown. Enterprise OAuth, Gemini API key, and Agent Platform authentication are
not implemented; no upstream support limitation is asserted for those methods.

Local login/configuration must apply to the profile/environment used by that
bridge's harness. Provider keys and local/free models may make a backend usable
without an OAuth login. Setup detection above does **not** imply that Sesori
can initiate login, and managed installation does **not** authenticate a harness.

## MCP management native evidence

Phone and desktop share MCP inventory, server details, connection controls,
native sign-in, credential forgetting, typed forms and URL requests. Clients
show only the controls a plugin declares. Behavior, lifecycle and the
qualification matrix live in
[MCP management regression coverage](regression/mcp-management.md); this section
records the per-harness gaps. Evidence comes from isolated macOS arm64 native
fixtures (2026-10-13 to 2026-10-15) at the versions named below. Real providers,
packaged clients, relay modes, Linux and Windows hosts and the final L4 matrix
remain unqualified, and native recording is deferred. See the
[versioned contract evidence](../.plan/completed/mcp-management/evidence/native-contracts.md)
and [reproduction tools](../tool/mcp-contracts/README.md).

| Harness | Inventory | Reconnect, enable, disable | Sign-in and credential forgetting | Offered connectors |
|---|---|---|---|---|
| Claude | ✅ Live resident session; ⬜ project and harness scope | ✅ Live process only; no configuration write | ✅ Native-configured HTTP servers; ⬜ SSE servers and Windows; 🚫 stdio | ⬜ |
| Codex | ✅ Exact session and harness; 🚫 project scope | 🚫 Not in the native API | ✅ Sign-in; 🚫 forgetting | ✅ Native `app/list` with a setup handoff |
| OpenCode v2 | ✅ Project and exact session location; harness scope unavailable | ✅ Location effect | ✅ Servers with an `integrationID`; 🚫 others | 🚫 No catalog in the v2 MCP API |
| OpenCode v1 | ✅ Project and exact session directory; harness scope unavailable | ✅ Project effect | ✅ Remote servers with OAuth enabled; 🚫 local, OAuth-disabled and unknown types | 🚫 Not in this seam |
| Pi | 🚫 No MCP method in the resident RPC | 🚫 | 🚫 | 🚫 |
| Antigravity, Copilot, Cursor, DeepSeek, Grok, Hermes, Muse, OMP | 🚫 Standard ACP has no management API | 🚫 | 🚫 | 🚫 |

Plugin descriptors declare the inventory scopes above (`mcpScopes`). With a
bridge that reports them, harness settings show the MCP entry only for a harness
that answers harness scope, which today is Codex alone, and the session menu
shows it only for a harness that answers session scope (Claude, Codex and
OpenCode), so Pi and the ACP harnesses show none. An older bridge omits
`mcpScopes`, so every harness keeps the entries it had before.

Typed MCP forms and URL requests are implemented for Claude and Codex only;
other plugins return empty snapshots and refuse typed replies.

- **Claude** (2.1.221 and 2.1.291): sign-in runs the CLI's terminal login, since
  plain-pipe login lacks the no-browser journey; the Linux terminal path is
  unqualified. Dynamic or unknown session configuration needs native setup.
  Forgetting keeps server definitions, though the CLI may update its own
  bookkeeping. Status omits tool descriptions. Approval frames carry `mcp_server`
  context, and URL requests work, only from 2.1.291; 2.1.221 rejects URL
  requests before forwarding.
- **Codex** (0.139.0 and 0.160.1): 0.139.0 reports no runtime status, discovery
  error or endpoint origin, which stay unknown, and omits legacy `enumNames`, so
  form labels show native values (`oneOf` titles work on both). Session sign-in
  needs 0.160.1 or later, because 0.139.0 ignores the login thread and picks the harness
  issuer; harness sign-in works on both, with harness-scoped credential effects.
  There is no MCP attempt ID or cancel RPC, so an attempt holds ownership until
  native settlement or teardown. `config/mcpServer/reload` keeps the resident
  tool call on its old connection, so it is not reconnect. Unauthenticated
  `app/list` returned an empty catalog; real offers, setup and entitlement are
  unqualified.
- **OpenCode v2** (2.0.11 and 2.0.24): sign-in also needs exactly one form-free
  OAuth method. Sign-in and forgetting affect the native harness profile.
- **OpenCode v1** (1.14.17, the earliest published 1.14.x since the 1.14.0 floor
  has no artifact, and 1.17.7): client registration, unsupported callback
  overrides and malformed remote URLs need native setup. Sign-in completes only
  by manual callback delivery to the native code-only API. 🚫 There is no
  credential-preserving cancel or pending-status seam: denial callbacks are
  rejected and the attempt holds ownership until native completion or runtime
  retirement. An already-authorized start completes on 1.17.7 but returns a
  serialization failure on 1.14.17, which stays uncertain until retirement.

### Secondary MCP source and adapter audit

Audited from source on 2026-10-15 and not re-audited on later pins. Pi's
[0.99.0][pi-mcp-rpc-min] and [1.0.4][pi-mcp-rpc-target] RPC types expose no
structured MCP management method. The bundled `/mcp` command stays usable (see
"Command limitations"), but its [login][pi-mcp-extension] opens the browser on
the bridge host and its [CLI list][pi-mcp-cli] connects servers in a fresh
process, so neither serves resident inventory or Sesori-owned sign-in.

In the [ACP protocol-1 schema][acp-mcp-schema], `mcpCapabilities.http` and
`.sse` and the server definitions that `session/new` and `session/load` take
describe accepted transports only, not inventory, controls, OAuth or connector
discovery; Sesori's list carries only its own `sesori_bridge` server, and only
on harnesses that inject it (see "Sesori agent tools"). Vendor extensions and
separate native CLIs are not implemented or audited, so this does not claim
those harnesses lack MCP internally.

[pi-mcp-rpc-min]: https://github.com/earendil-works/pi/blob/4b060d3a98618019adb9985d517516c8e99a2bbe/packages/coding-agent/src/modes/rpc/rpc-types.ts
[pi-mcp-rpc-target]: https://github.com/earendil-works/pi/blob/7c10bd4337495ee613f2224843ecdf349b80d1df/packages/coding-agent/src/modes/rpc/rpc-types.ts
[pi-mcp-extension]: https://github.com/earendil-works/pi/blob/7c10bd4337495ee613f2224843ecdf349b80d1df/packages/coding-agent/src/extensions/mcp/index.ts
[pi-mcp-cli]: https://github.com/earendil-works/pi/blob/7c10bd4337495ee613f2224843ecdf349b80d1df/packages/coding-agent/src/extensions/mcp/cli.ts
[acp-mcp-schema]: https://github.com/agentclientprotocol/agent-client-protocol/blob/59fdb36c3520fe40109e628c48eede5a2a6204df/schema/schema.json

## Context compaction row

The transcript marks a context compaction with a row. Where the harness
reports a start, the row appears live with a timer and settles in place as
"Context compacted" or as a one-line failure note, naming the reason when the
plugin recognizes the harness's error and logging the raw error locally. A
settled row shows the
freed tokens when the harness reports them, marks an automatic compaction when
the harness reports its trigger, and opens the carried-forward summary when the
harness exposes it.

| Harness | Compaction row | Summary |
|---|---|---|
| Claude | ✅ Live from the first `system/status` `compacting` frame, timed from the bridge's stamp of it, settling in place at the closing status's `compact_result`; the summary frame then fills in the details under the same row. A `failed` result becomes a failure note, reading "nothing to compact yet" or "stopped" when `compact_error` says so and no reason for any other error; a failure writes no dedicated compaction record, so the note is gone after a history re-import. Stop or a process exit leaves the running row to the bridge sweep's note. Freed tokens are `pre − post` from `compact_boundary` `compact_metadata` live and the boundary record's `compactMetadata` in history, with the trigger. The transcript keeps no start-time id, so a later re-import re-keys a live row to the summary record's id at the same place, once (verified on 2.1.291). | ✅ The synthetic summary message after `compact_boundary` live, and the `isCompactSummary` transcript record in history (verified on 2.1.291). |
| OpenCode v1 | ✅ Live from the first text of the `summary: true` assistant message, with the newest summary words streamed from its text deltas, settling in place when the message finishes, as completed or as a failure note ("stopped" for `MessageAbortedError`, no reason for any other error; a summary that errors before writing text stays an error message). An automatic trigger (from the compaction marker's `auto`) is shown as "· auto" (a manual one is not named); the freed count is not reported. A compaction that starts during a bridge stream outage shows plain text live until a read reloads the transcript from OpenCode, which maps it to the row in its stored state. | ✅ The text of the `summary: true` assistant message. |
| OpenCode v2 | ✅ Live from `session.compaction.started` once its running snapshot loads (or from the next delta after a bridge reconnect), with the newest summary words streamed from its deltas, settling in place as completed or as a failure note with no reason, because OpenCode's structured error type is free-form. An automatic trigger is shown as "· auto" (a manual one is not named); the freed count is not reported, because the reported tokens are the summary call's usage. | ✅ The completed native compaction message's `summary`. |
| Pi | ✅ Live from `compaction_start`, timed from the bridge's stamp of it (Pi sends no time), staying live while Pi retries and settling in place on success. A terminal failure or abort becomes a failure note, moved off the reserved compaction id, reading "stopped" for an abort, "already compacted" or "nothing to compact yet" for Pi's matching errors, and no reason for any other; Stop or a process exit leaves the running row to the bridge sweep's note. A `threshold` or `overflow` trigger is shown as "· auto" once a live compaction completes; history entries carry no reason. No freed count: Pi reports only the tokens before compaction. | ✅ `compaction_end.result.summary` live and the compaction entry in history (verified on 0.87.1). |
| Codex | ✅ Live from `item/started`, timed from `startedAtMs` or the bridge's stamp, settling in place at `item/completed`. Codex reports no failure, tokens or trigger, so a missing completion is left to the bridge sweep's note and the row has no details. | 🚫 Mostly: live compaction items carry no summary, and remote compaction stores it encrypted, so only a plain rollout `compacted.message` is shown. |
| DeepSeek | ✅ Live only, from `compaction_started`, timed from the bridge's stamp and settling at `compaction_completed`. The statuses carry no ids, tokens, trigger or failure kind, and DeepSeek's history has no compaction record, so the row has no details, a warning or turn end leaves it to the bridge sweep's note, and it survives one history re-import, then disappears. | ⬜ The runtime reports no summary. |
| OMP | ✅ Automatic compaction only, live from `_omp/compaction/start`, timed from the bridge's stamp (OMP sends no time), settling in place at `_omp/compaction/end` as completed with "· auto", or as a failure note reading "stopped" for an abort, "nothing to compact yet" for OMP's benign skip, and no reason for an error (logged locally). A compaction outside a prompt (the opt-in idle compaction) reports the session busy to status reads until it ends, so a history read keeps the row running, but sends no live busy status; OMP holds a prompt sent meanwhile until it ends. When a method fails and OMP falls back to the next preferred one, the fallback gets its own row under the failure note. No freed count (OMP reports only the tokens before), and the row is live only. 🚫 A manual `/compact` sends no ACP signal, so it shows no row. | ⬜ The ACP notifications carry no summary; what history replay shows of OMP's stored summary was not verified. |
| Grok | ✅ An automatic compaction shows from `_x.ai/session_notification` `auto_compact_started`, timed from its `_meta.agentTimestampMs`, settling in place at `auto_compact_completed` with the freed `tokens_before − tokens_after` and "· auto"; `auto_compact_failed` becomes a failure note with no reason (the error is logged locally), and the retry Grok makes of a failed request gets its own row. A manual `/compact` sends no start, so its row shows from the `_x.ai/queue/changed` entry that runs it, timed from the bridge's stamp (the entry carries no time), and settles at the same completion, with no trigger label. A count is shown only when tokens were freed. A failed manual compaction fails its prompt instead, and a Stop sends no end, so both leave the running row to the bridge sweep's note. History replay (`_x.ai/session/update`) carries the same frames; an automatic row keeps the start's `_meta.eventId` and a manual one its `/compact` prompt id, so the replayed row replaces the live one under the same id and survives every re-import. Replay sends a manual completion before its `/compact`, so that row is placed at the `/compact` turn's end (verified on 1.0.30). | ⬜ `summary_preview` was null in every probe. |
| Cursor | 🚫 The ACP adapter (2026.07.23) sends no compaction update or extension notification, so `/summarize` behind Sesori's `compact` command arrives as ordinary agent text. | 🚫 |
| Hermes | ✅ A live automatic row only in session-splitting mode (`compression.in_place: false`). In the default in-place mode (`compression.in_place: true`), an automatic compaction sends no live signal at all, so it shows no row until the history reloads; the replay then shows the summary, marked `_meta.hermes.compactionSummary`, in place of the compacted turns, and it becomes a completed row with no time, tokens or trigger. In session-splitting mode, a compaction moves the session onto a new internal session, and Hermes reports it once, after the turn's reply, as a `session_info_update` whose `_meta.hermes.sessionProvenance` has `reason: "compression"`; one report covers every compaction of the turn and becomes one completed row with "· auto" and no tokens or summary. Its replay keeps the turns from before the move and no summary, so that row is live only. In either mode, a `/compress` reply becomes a live completed row with "· manual" and the freed tokens when Hermes's estimate fell, or a "nothing to compact" note; its history keeps no record of it, so that row is live only. A summary Hermes merges into a reply (`containsCompactionSummary`) stays text (verified on v0.21.5). | ✅ In-place history rows show the summary without Hermes's instructions to the model. |
| Antigravity, Copilot | ⬜ Not probed: neither is installed on the probe machine. The ACP session updates Sesori consumes have no compaction variant. Copilot's own SDK protocol has `session.compaction_start` and `session.compaction_complete` events; whether its ACP mode forwards them is unknown. | ⬜ |

A row without a summary is inert. Apps at v1.9.0 or older ignore the
compaction state and show no row.

## Compaction on request

The bridge can ask a harness to compact a session's context without a client
command, through `compactSession`. Same-session scheduled tasks with auto-compact on
call it once a run's session has been quiet for `min(cache life - 2 minutes,
25 minutes)` (25 minutes when the life is unknown), or before the next run
when that comes first. It only starts a compaction on a
quiet session: a session that
is running, retrying, holding queued prompts or waiting for input answers
"busy", and the request never stops or queues behind that work. A harness that
cannot compact answers "unsupported". Each plugin's descriptor declares
`supportsCompactionOnRequest` for the verified harness, but the running
plugin's answer is authoritative.

| Harness | Compaction on request |
|---|---|
| Claude | ✅ `/compact` as a turn, with the session's applied model, effort, permission mode and fast mode. A sub-agent session is unsupported. |
| Codex | ✅ Native `thread/compact/start`. |
| OpenCode v2 | ✅ Native `POST /api/session/{id}/compact`, even when a project command is named `compact`. |
| OpenCode v1 | 🚫 v1 compaction needs the session's model, which only a client's command carries; v1 is being retired, so it answers unsupported. |
| Pi | ✅ RPC `compact`, even when a Pi command is named `compact`. |
| Cursor | ✅ Native `/summarize`. |
| Copilot | ✅ `/compact`, advertised and verified after a real turn on 1.0.109 ("Compacted conversation history"). |
| Hermes | ✅ `/compress`, verified on v0.21.5. `/compress` keeps the ACP session id (live-verified on v0.21.5+2453); only Hermes' internal head id rotates on automatic compression, and Sesori never uses it. |
| OMP | ✅ `/compact`, handled natively on 18.20.2. A compaction with real history was not exercised; an empty session answers "Nothing to compact". |
| Grok | ✅ `/compact`, verified on an idle session on 1.0.30. |
| DeepSeek | ✅ `compact` from `deepseek/catalog` on 0.2.2. A compaction with real history was not exercised; an empty session answers "No compactable history yet." |
| Antigravity | 🚫 1.5.2 advertises only `logout`, `plan` and `usage` (packaged source, unchanged since 1.4.5), so the request answers unsupported and sends nothing (a typed `/compact` reaches the model as plain text). A signed-in account was not probed, and 1.5.29 was not re-checked. |

The ACP plugins (Copilot, Cursor, Hermes, OMP, Grok, DeepSeek, Antigravity)
send the command only when the session's command list advertises it, and
answer unsupported otherwise, so an Antigravity version that adds `/compact`
works without a bridge change. A freshly started agent process has advertised
no commands yet, so the plugin first loads the quiet session, as its next turn
would, and then reads them.

The task editor's Auto-compact switch follows the descriptor flag: it is off
and inert for Antigravity, and a tap says the harness can't compact on request.
OpenCode declares the flag for v1 too, so a v1 task saves auto-compact on and
its runs' requests answer unsupported. See
[Scheduled tasks](regression/scheduled-tasks.md) for the policy's coverage.

### Prompt-cache life

Each plugin answers `getPromptCacheLife` with how long its harness keeps a
session's prompt cache after the last use, so the bridge can compact a quiet
scheduled-task session while the cache is still warm. Null means unknown.

| Harness | Prompt-cache life |
|---|---|
| Claude | Read from the init handshake's account: 1 hour when it reports `subscriptionType` (even with `apiProvider`), 5 minutes when it reports `apiProvider` without one (API key, Bedrock or Vertex), and 1 hour when it reports neither. |
| Codex | 30 minutes. |
| OpenCode v2 | 5 minutes for an Anthropic model (OpenCode sends no cache lifetime); unknown for other providers. |
| OpenCode v1 | Unknown; v1 does not compact on request. |
| Pi | 5 minutes (Pi's default "short" retention). |
| Cursor | 5 minutes for an Anthropic model; unknown for the others, which cache for 30 minutes or longer. |
| Hermes | 5 minutes (the default `cache_ttl`; Sesori does not read the user's Hermes config). |
| OMP | 5 minutes. An Anthropic subscription seat caches for an hour, but the seat is not visible over ACP, so the shorter life is answered. |
| Copilot, Grok, DeepSeek, Antigravity | Unknown: not published, or evicted without a fixed lifetime. |

## Command limitations

Pi advertises its bundled `/llama` command over RPC, but the handler supports
only the interactive TUI. Sesori excludes this bundled command source
(`builtin:llama.cpp` since Pi 0.99.0), including numbered invocation aliases,
while preserving user commands with the same name. This command is **not
supported** through Pi RPC; ordinary extension, prompt, and skill commands
remain available. The bundled `/mcp` command stays listed: over RPC it reports
server status and handles `reconnect`, `logout` and `login` through Pi
notifications and an input dialog, although `login` opens its browser on the
bridge host. A sandboxed, credential-free Pi 1.0.4 RPC probe on macOS arm64
(2026-10-06) confirmed both sources, the `/mcp` status reply and the hidden
`/llama`; OAuth sign-in against a real MCP server was not exercised.

Native commands that change a setting a composer picker owns (the model, the
effort level, fast mode or the session's approval mode) are hidden, and sending
one is rejected as a stale option, so the harness cannot drift from what Sesori
sends:

| Harness | Hidden | Evidence |
|---|---|---|
| Claude | `/model`, `/effort`, `/fast` | CLI 2.1.325 lists all three as non-interactive built-ins. |
| OMP | `/model`, `/switch`, `/effort` | Captured ACP command list. |
| Hermes | `/model` | Captured ACP command list. |
| GitHub Copilot | `/model`, `/allow-all`, `/permissions` | `/allow-all` and `/permissions` (`default`, `allow-all`, `show`) are in a captured 1.0.109 ACP list. `/model` is a CLI 1.0.78 built-in that no capture confirms is advertised. |
| Grok | `/always-approve` | Captured 1.0.30 ACP list. |

Commands no picker covers stay listed: OMP's `/fast` and `/slow` (OMP's picker
has no fast toggle) and `/modelpreset`, Claude's `/config` and `/output-style`,
DeepSeek's `/permission` (its presets also switch the sandbox), Copilot's
`/autopilot` and `/reset-allowed-tools`, and every harness's plan command (the
composer has no plan-mode picker).

The other harnesses advertise nothing a picker owns (checked 2026-11-15):

- Codex: the plugin builds the list itself from skills plus a synthesized
  `/compact`.
- OpenCode: the server's `/command` list holds configured commands, MCP prompts
  and skills, plus the synthesized `/compact`.
- Pi 1.8.0: RPC `get_commands` returns extension, prompt-template and skill
  commands. Its bundled extensions, read from the installed package, register
  only `/llama` (already excluded), `/mcp` and `/name`.
- Cursor 2026.07.23: the installed agent's `sendAvailableCommands` sends
  `/copy-request-id` plus user commands and skills (read from source, no live
  capture).
- DeepSeek 0.2.2: read from the installed command registry, no live capture.
- Antigravity 1.5.2: from packaged source (same command list as 1.4.5), no live capture.

## Shell commands that ask for a terminal

Oh My Pi's bash tool has a `pty` argument. Over ACP there is no terminal to give,
and OMP before 19.8.13 fails such a call instead of returning its output. Sesori starts
OMP with `PI_NO_PTY=1`, unless the user set that variable, so the command runs
without a terminal and its result ends with `[pty unavailable; ran without]`.
Verified live on 2026-12-31 with OMP 19.8.6 and 19.9.1.

## Harness-made session titles

From 19.9.0 OMP names an ACP session itself, with up to three extra requests to
the user's model per chat. Sesori names its chats itself, so it starts OMP with
`PI_NO_TITLE=1`, unless the user set that variable (verified live on 2026-12-31
with OMP 19.9.1).

## Pi extension startup dialogs

Pi RPC supports extension select, confirm, input, and editor dialogs during
startup through Sesori's temporary startup extension. Catalog probes cancel
these dialogs; session launches use the existing question/reply flow and do not
grant MCP access automatically. Commands buffered during extension startup are
handed back to native RPC unchanged, and native Pi owns later dialogs.

Startup dialog fixtures and catalog discovery were verified on macOS arm64 with
Pi 1.0.4 (npm) and managed Pi 0.85.1 and 0.84.4. Pi 1.0.4 also passed installed
MCP adapter approvals, new/resume/fork RPC launches, and a full Sesori plugin
session completing an authenticated GPT-6.1 request. Pi 1.0.4 awaits
extension startup before reading stdin (1.8.0 through 1.10.0 source still attach the reader
after startup `session_start`; not re-probed live on the current target 1.10.0
or floor 0.99.0); an unanswered startup dialog can
otherwise exit or hang the process. Sesori forwards startup questions before
waiting for initial history. A runtime already reading stdin uses its own
implementation directly.

## Accepted prompts without transcript output

An accepted prompt must gain a bridge-queue or transcript representation, or
end with `session.prompt-settled` so clients can remove its optimistic row.

| Harness | Status and settlement source |
|---|---|
| Claude | ✅ Command dispatch publishes a correlated synthetic user message. |
| OpenCode v1 | ✅ Correlated backend user echoes cover prompts, commands and manual compaction. |
| OpenCode v2 prompts / fallback compaction | ✅ Caller-supplied native IDs correlate prompt echoes; completed or failed compaction snapshots emit explicit prompt settlement. |
| OpenCode v2 native commands | 🚫 The command route (unchanged from 2.1.4 through 2.2.7) exposes neither caller nor result message identity. There is no correlated echo or explicit settlement; an optimistic command row can remain after acceptance. |
| Codex | ✅ Turn-backed commands correlate their user echo; native `compact` emits explicit prompt settlement because it returns no turn identity. |
| Pi | ✅ User echoes and agent-running fallback synthesis remain transcript-backed; an accepted slash command with no agent work emits explicit prompt settlement after its state barrier. |
| Antigravity, Copilot, Cursor, Hermes, OMP, DeepSeek, Grok | ✅ Shared ACP dispatch publishes a correlated user message; no silent accepted-command path is exposed. |

The explicit event is additive across the client/bridge wire boundary. Older
clients ignore it and converge on refresh; newer clients retain snapshot
reconciliation when connected to an older bridge.

## Tool calls in replayed history

The live stream gives every visible ACP tool call its own message, and the
shared replay does the same for every ACP harness, also after reasoning or text
chunks stamped with a message id. Before, a replayed tool call joined the
stamped message before it, so a re-import showed it twice: inside the replayed
assistant message and as the live tool row. A harness that replays without
message ids was never affected.

| Harness | Status |
|---|---|
| Oh My Pi | ✅ Stamps its chunks. Verified live on 18.20.2 (2026-11-15): a tool turn with reasoning before the tool shows once after a forced re-import and after a bridge kill mid-tool. |
| DeepSeek | ✅ Stamps its chunks. Verified live on adapter 0.2.2 (2026-11-15): before the change a forced re-import showed every tool call twice; after it, a tool turn shows once after a forced re-import and after a bridge kill mid-tool. |
| Hermes | ✅ Not affected: Hermes's history replays its chunks without message ids. |
| Grok | ✅ Not affected as recorded: the `session/load` replay fixtures from 1.0.30 carry no message ids on their chunks. Not verified live with a tool turn. |
| Codex | ✅ From 0.179.0 Codex runs MCP tools from a script (`exec`). The rollout writes the call as a completed `McpToolCall` item (id `exec-…`) between the script's call and its output, without naming the script. A call from a script, to Sesori or another server, has its row in replayed history too, and a script that did nothing else drops its own row. When that is not certain, or the tool returned structured data its row leaves out, both rows stay. |
| Cursor, Copilot, Antigravity | ⚠️ Not verified live, and no recorded replay shows whether they stamp chunks. Either way, a replayed tool call now gets its own message. |

## History imports during a turn

The bridge stores a running turn under the ids the live stream gives it. When
a harness replays that turn under other ids, an import while the turn runs
would show the streaming reply twice, so the bridge waits and imports once the
turn ends (`replaysHistoryDuringTurn: false`). A turn that starts while an
import is fetching, such as a wake-up sent the moment the previous turn ends,
also defers that import to its end; otherwise its prompt and reply would be
kept twice. A change made outside Sesori during a turn then shows when the
turn ends.

| Harness | Status |
|---|---|
| Claude Code, Codex, Pi, OpenCode | ✅ Import during a turn: the same ids live and in replay. |
| DeepSeek | ✅ Imports during a turn: its own history read names user rows by their ACP message ids. Not verified live. |
| Oh My Pi, Grok, Copilot | ⏳ Import after the turn: they replay under fresh ids. |
| Hermes | ⏳ Imports after the turn. From the plugin code: Hermes stamps message ids on live replies only, so the replay names every row differently, and the shared ACP replay never keeps the live user row's prompt id. Not verified live. |
| Cursor, Antigravity | ⏳ Import after the turn. From the plugin code: the shared ACP replay never keeps the live user row's prompt id, and the reply keeps its live id only if the agent stamps the same message id live and in replay, which no recorded payload shows. Not verified live: both need a real account. |

## Failed-turn notices sent as text

Some ACP harnesses end a turn that did no work with `stopReason: end_turn` and
send the reason as ordinary assistant text. The plugin recognizes that text and
shows it as an error notice instead of a reply. Recognition matches the
harness's exact wording, so a reworded notice falls back to plain assistant
text.

The bridge's history store keeps one notice per failed turn. When the live
notice and the replayed one are worded differently, the stored notice shows the
live wording. It adds the replayed wording after it only when the replayed
notice has another error name, that is, when it says something of its own, and
another message id. A replayed notice under the live notice's own id is an
update from the backend, so with another error name its wording replaces the
live one.

| Harness | Sesori availability |
|---|---|
| Cursor | ✅ The account/plan gate ("Check your settings to continue"), live and after history load. |
| Oh My Pi | ✅ An aborted reply that produced nothing, which OMP sends as its bare abort reason ("Interrupted by user" after a stop, "Request was aborted" otherwise): after history load, and live when a failed request never streamed. The stop's reason is the Stopped line (see Stopped turns), named like the live stop's line so a reload keeps one; "Request was aborted" stays a red notice. Wording read in the OMP 18.20.2 source on 2026-11-15. ⚠️ From 19.4.2 a turn whose final provider request fails (not a refusal, an abort or an agent-loop error) still streams the provider's error text as a plain reply, and then fails `session/prompt` with JSON-RPC `-32603` "Internal error: Provider request failed" (data: provider, model, HTTP status) instead of ending it with `end_turn`. Sesori then fails the turn and adds that message as a red notice below the reply. Probed offline with a loopback provider answering HTTP 400 on 2026-12-03 and unchanged on 19.4.8 (2026-12-07); 19.4.0 ended the same turn with `end_turn` and only the reply. |
| Hermes | ✅ The English failure copy Hermes sends as its final response, live and after history load: retries exhausted (including the stream-lifetime cap), first-attempt rate limits, usage limits, rejected credentials (including a sign-in that can no longer be renewed, such as Qwen OAuth), unknown models, a rejected reasoning level, a provider that does not serve the request's region, content policy, prompt-injection guardrail rejections, data-policy refusals, billing, the Nous free tier's refusals and outage, loop errors, context overflow, cut-off actions, shutdown, the "No reply:" explanations for exits that fail the turn (a stop on a pending tool result, no answer after all retries, a local context window too small, an error near the iteration limit, repeated errors, and every session-storage failure), a scheduled-job chat, a missing working folder and a chat whose launch API key is gone (in other languages by its untranslated `Details: launch_credentials_unavailable (<field>: <detail>)` line after a one-line notice naming the same key; Hermes's other translated copy stays a plain reply). Hermes saves a different row for a failed turn ("Your request was not processed…", "This turn did not complete. Some actions may already have run…" after a tool ran, or "An automated delivery was interrupted…" for a lost cron or webhook turn, and "This message was refused by the model's safety filter…" for a refused turn); it replays as the turn's notice, so a turn that failed outside Sesori still shows one, and a reload of a turn seen live shows only Hermes's live reason, followed by the row's warning when actions may already have run. Wording read in the Hermes 0.21.5 source on 2026-11-09, the 0.23.1 source on 2026-11-12, the 0.23.2 source on 2026-11-17 and the 0.23.6 source on 2026-12-03, and checked unchanged in the 0.23.3 source on 2026-11-20, the 0.23.4 source on 2026-11-24 and the 0.23.5 source on 2026-11-28. Hermes appends its generic "Your request was not processed…" row to a live reason; Sesori drops it so the notice reads the same live and after a reload. Hermes then fails the prompt with `admitted_turn_failed`, which adds no second notice; when the model streamed part of a reply first, Hermes sends no failure text, so that failed prompt shows as Hermes's own "Your request was not processed…" notice. ⚠️ A reasoning-only stop stays a reply, since it carries the model's last thoughts, and so do the "No reply:" explanations for exits that do not fail the turn (no reply after retries, a partial stream recovered, prior context shown, restart limits, budget or iteration limit reached, an interrupted call). 🚫 Hermes does not report its provider retries over ACP, so such a turn shows "Working…" for about 6.5 minutes before the error arrives. |
| DeepSeek | ✅ A turn DeepSeek's content safety review refused, from adapter 0.2.4 (DeepSeek Harness 0.2.2-rc.4): the adapter sends the harness's "DeepSeek refused to answer under its content safety review…" explanation, with the provider's reason such as a blocked image, as one message under a `deepseek-refusal-` id, then ends the prompt with `refusal`, which adds no second notice. The plugin shows that message as an error notice, live and after history load. Other DeepSeek turn failures still fail the prompt with the adapter's generic error. Not yet seen live: a real refusal needs a provider credential. |

Claude Code does not need text matching: it tags a failed turn's assistant
message with an error code, and every code shows as an error notice with Claude
Code's own text. `authentication_failed` also asks for a login (or, behind a
custom base URL, for the gateway's configuration), and `cloud_credential_error`
(2.1.322+) asks the user to fix the cloud provider's credentials on the bridge
machine. `account_on_hold` and `verification_required` (2.1.322+) stay notices,
since neither a login nor setup can clear them.

## Saved prompt files

The bridge core saves every prompt file that doesn't reach the plugin as an
inline image under `~/.sesori/uploads/<sessionId>/` and gives the agent a text
note with the path, the same way for every harness. Every current harness
takes inline images, so images go inline and are not saved.

Grok Build sends inline images to its model. Checked on 2026-12-03 against
1.0.100 with the production launch (`--no-auto-update agent --no-leader stdio`)
in an isolated home and with outbound network denied, Grok pointed by
`config.toml` at a loopback fake OpenAI-compatible endpoint: a `session/prompt`
with a text block and a 32×32 PNG image block reached the endpoint as the user
message's text part followed by an `image_url` part holding the PNG's exact
bytes as a `data:image/png;base64,` URL, and a fresh process's `session/load`
replayed the image block with identical data after the text. Grok drops an
image under 8×8 pixels and tells the model so instead. 1.0.30 behaved the same
although its `initialize` advertised `promptCapabilities.image: false`; 1.0.92
and later advertise `true`. A real xAI model's handling was not exercised, and
releases 1.0.5 to 1.0.29 were not probed.

Whether the agent can then read a saved file
depends on the harness, because the folder is outside the session's working
directory, like the local paths Sesori inserts as text when a file is dropped
on a bridge on the same computer:

| Harness | Reads a saved file | Asks first |
|---|---|---|
| Claude Code 2.1.325 | ✅ Quoted it. | No: every launch allows reading `~/.sesori/uploads` and `~/.sesori/transcripts` with read-only `Read(//<folder>/**)` rules. Rechecked on 2026-11-15. |
| Codex 0.167.0 | ✅ Quoted it. | No. |
| OpenCode 2.2.6 | ✅ Quoted it. | No, on a config whose `permission.read` is `"*": "allow"`. The default agent's `external_directory: * → ask` may still ask on other configs; that is unverified. |
| Pi 1.5.0 | ✅ Quoted it. | No. |
| OMP 18.18.2 (ACP) | ✅ Quoted it. | No. |
| DeepSeek runtime 0.2.1 (ACP) | ✅ Quoted it. | No. |
| Grok Build 1.0.30 | ✅ Quoted it. | No. |
| Hermes 0.21.5 (ACP) | Unverified: the file was saved and the note delivered, but the turn never reached a model. | Unverified. |
| Cursor (ACP) | Unverified: the installed CLI (2026.07.23) is older than the 2026.09.23 Sesori requires. | Unverified. |
| Copilot (ACP) | Unverified: runtime not installed. | Unverified. |
| Antigravity (ACP) | Unverified: runtime not installed. | Unverified. |

Checked live on 2026-11-08 from the iOS simulator against a bridge on the same
Mac, reached through the relay, so it counted as remote. Each check sent a
`.txt` holding a known sentence to a new session and asked the agent to quote
it. A permission request is counted from the bridge log. That bridge had YOLO
on, so each request was approved automatically, and in Ask mode it would have
been a prompt. Pi read it on DeepSeek V4.1 Flash, because the machine's OpenAI
login for Pi had expired. Sesori's ACP client advertises
`fs.readTextFile: false`, so ACP harnesses read through their own tools.
Claude Code was rechecked on 2026-11-15 through the local debug server, on a
session set to Ask: one prompt attached a `.txt` and named a file under
`~/.sesori/transcripts`, Claude read and quoted both, and no permission request
was raised. A read of a file outside both folders in the same session did raise
one.

## Sending a session into another

The bridge core builds session sending the same way on every harness (see
`docs/regression/session-sending.md`). The source's agent writes the summary in
a normal turn, and the bridge stamps the handoff marker on the live echo, so no
harness needs native merge support. What differs is how the target's agent
treats the transcript file outside its working directory, and what the handoff
prompt does to a target that is running, from each plugin's
`busyPromptHandling`:

| Harness | Summary turn | Handoff marker | Reads the transcript file | Asks first | Running target |
|---|---|---|---|---|---|
| Claude Code 2.1.325 | ✅ | ✅ | ✅ Read it when asked, with Read. | No: step 5's read-only `Read(//<folder>/**)` rule for `~/.sesori/transcripts` (#2613), verified 2026-11-15 and rechecked 2026-11-16. | Steers into the running turn. |
| Codex 0.169.0 | ✅ | ✅ | ✅ Read it when asked, through the shell. | No. | Steers into the running turn. |
| OpenCode 2.3.0 | ✅ | ✅ | ✅ Read it when asked, with read. | No, on the user's config and on a stock config. | Steers into the running turn. |
| Pi 1.5.2 | ✅ | ✅ | ✅ Read it when asked, with read. | No. | Steers into the running turn. |
| OMP 18.20.2 (ACP) | ✅ | ✅ | ✅ Read it when asked, but kept working on its own todo instead of answering. | No. | Steers into the running turn.¹ |
| Grok Build 1.0.30 | ✅ | ✅ | ✅ Read it when asked, with read. | No, with `permission_mode` both `always-approve` and `ask`. | Stops the running turn. |
| Hermes 0.21.5 (ACP) | ✅ | ✅ | ✅ Read it when asked.² | No. | Stops the running turn. |
| DeepSeek runtime 0.2.2 (ACP) | ✅ | ✅ | Unverified: the runtime offers a fixed DeepSeek model list, so it can't be pointed at the test proxy that live checks use. | Unverified. | Stops the running turn. |
| Cursor (ACP) | ✅ | ✅ | Unverified: the installed CLI (2026.07.23) is older than the 2026.09.23 Sesori requires. | Unverified. | Stops the running turn. |
| Copilot (ACP) | ✅ | ✅ | Unverified: runtime not installed. | Unverified. | Stops the running turn. |
| Antigravity (ACP) | ✅ | ✅ | Unverified: runtime not installed. | Unverified. | Stops the running turn. |

¹ OMP's `busyPromptHandling` is static. The bundled OMP 19.4.10 advertises
`_session/steering`. An older OMP on PATH without it stops the running turn,
and the picker still shows the plain "Running" label instead of the warning. A
steer that OMP admits as `promptRequired` runs as the next turn, without
cancelling the current one.

² A first check found that Hermes ignored the first question after a Stop,
answering "Stopped waiting for another Hermes process on this session. Your
message was not processed." A Stop on an idle session no longer does this; a
Stop that lands just after a turn ends still can. See [Stopped turns](#stopped-turns).

Checked live on 2026-11-16 (UTC) against a source-run bridge on its local debug
server, with one Pi session as the source and a fresh session of each installed
harness as the target. Each target was set to Ask by its per-session approval
override, and harnesses that need a model endpoint used the local test proxy.
Every target received the handoff with its stamp. None read the file on
arrival: each began on the summary's next steps, and Codex and OMP raised
permission requests for that work, not for the read. Asked for a timestamp
that only the transcript file held, every target read the file and quoted it,
with no permission request for the read. On a headless iOS simulator, the Pi
source showed "Summary sent to … · Open" and "Couldn't send to …" markers and
the "Handoff summary" sheet. The Codex target showed the "From …" card, which
Show all expanded.
Later the same day, on a headless iOS simulator with Claude and Codex as
source and target in both directions, the send from the session menu and a
list row, the "Writing a summary…" marker, the archive switch with Undo, the
pinned-source confirmation, a busy source with Stop, and the update alert from
a bridge older than session sending all passed. An OMP target whose saved agent
OMP no longer offers is now refused before acceptance and corrected, instead of
dropping the handoff.

Stale saved options on the target, a model, mode or reasoning level the harness
no longer lists:

| Harness | When the stale option is caught |
|---|---|
| Copilot, Grok, Antigravity (ACP) | ✅ Refused before the prompt is accepted, against the options each harness last reported. |
| OMP (ACP) | ✅ Refused before the prompt is accepted, so the bridge's stale-option correction runs or the send fails visibly. |
| Cursor (ACP) | ✅ Refused before the prompt is accepted, against the catalog Cursor last reported. An option kind Cursor has not reported yet is not checked. An option the catalog still lists but Cursor rejects when the turn applies it fails that turn with a session error, instead of running on the previous settings. |
| Hermes (ACP) | ✅ A model the catalog no longer lists is refused before the prompt is accepted (checked live on 0.21.5 through the test proxy). Hermes applies no reasoning level or mode, so neither is checked. A model Hermes rejects when the turn applies it fails that turn with a session error. |
| DeepSeek (ACP) | ✅ A model or reasoning level missing from the last `deepseek/catalog` result for the project is refused before the prompt is accepted; a model that lists no reasoning levels refuses any. Without a catalog for the project, only the model is checked, against the list the session itself reported. Before either was reported, nothing is checked, and a rejection when the turn applies it fails that turn with a session error. Not checked live: the runtime needs a DeepSeek account. |

## Sub-agents

| Capability | Claude | OpenCode | Antigravity | Codex | Copilot | Cursor | Hermes | Pi | OMP | DeepSeek | Grok |
|---|---|---|---|---|---|---|---|---|---|---|---|
| Sub-agents rendered as inline subtask tiles | ✅ | ✅ | 🚫¹⁹ | ✅³ | 🚫⁴ | ✅⁵ | 🚫⁶ | 🚫⁷ | 🚫⁸ | ✅⁹ | ✅¹⁰ |
| Sub-agent transcripts exposed as child sessions | ✅ | ✅ | 🚫¹⁹ | ✅³ | 🚫⁴ | ✅⁵ | 🚫⁶ | 🚫⁷ | 🚫⁸ | ✅⁹ | ✅¹⁰ |
| Scoped stop: confirmation while sub-agents run, `stop` cancels them all | ✅ | ✅ | 🚫¹⁹ | ✅ (snapshot)³ | 🚫⁴ | ✅ (root only)⁵ | 🚫⁶ | 🚫⁷ | 🚫⁸ | ✅⁹ | ✅ (snapshot)¹⁰ |
| Stop the sub-agents only while the main agent is idle (`stop`) | ✅ | ✅ | 🚫¹⁹ | ✅³ | 🚫⁴ | 🚫⁵ | 🚫⁶ | 🚫⁷ | 🚫⁸ | ✅⁹ | ✅¹⁰ |
| Stop the main agent only while it runs, keeping its sub-agents | 🚫¹ | 🚫² | 🚫¹⁹ | ✅³ | 🚫⁴ | 🚫⁵ | 🚫⁶ | 🚫⁷ | 🚫⁸ | ✅⁹ | 🚫¹⁰ |

ACP plugins declare one closed scoped-stop capability: `unsupported`, `rootSessionCancel` (Cursor),
`perChildSnapshot` (Grok), or `completeNativeAtomic` (DeepSeek). Plugins that report a scoped-stop rejection declare
whether "main agent only" is honored through `mainAgentOnlySupported`; the app offers that action only when it is
true.

¹ Claude Code's only stop primitive (`interrupt`, verified on 2.1.257) stops
background sub-agents together with the running main turn.

² OpenCode's task tool cancels a foreground child when its root is aborted
(verified on 1.18.25); background children survive, and the tracker cannot tell
the two apart, so the option is not offered.
Atomic subtree completion acknowledgment is **not implemented** for OpenCode;
its observed-child snapshot retains legacy client fanout. A v2 stop confirms,
keeps and interrupts working sub-agents at any depth; v1 reaches the direct
children only.

³ Codex (managed codex-cli 0.153.4, probed 2026-09-08): live children announce
through parent activity and status, never `thread/started`; persisted activity
is `event_msg/item_completed/item/SubAgentActivity`, whose item id exactly
matches `spawn_agent.call_id`. Normal initial child input is encrypted in the
rollout and absent from `thread/read`. Live/replayed tiles join by exact
parent-local call ID and use that spawn call's exact nonblank message for the
encrypted-input fallback; they never use parent user history, task names,
labels, order, timing, or the encrypted envelope header. Validated initial
child-owned plaintext `NEW_TASK` can override the fallback. Missing activity
leaves the generic tool card. Native-plugin QA verified forked/nonforked tiles,
cold replay, busy-root handling, and disconnect cleanup. Duplicate display
names, plaintext input, and a differently-terminal resumed child were not run
live. Direct app-server `turn/start` input to v2 sub-agents is **not supported**
by Codex 0.153.4; this does not establish a parent-mediated messaging limit.
Sesori exposes child threads under their direct parent and keeps running
descendants in root busy state. Metadata-only
`thread/read(includeTurns: false)` retains parent and nickname enrichment.
Raw task paths are formatted for display, not used for tile correlation.
`turn/interrupt` works per child with its `turnId`, while parent interrupt
leaves children running, so main-agent-only stop is implemented. Full scoped
stop snapshots the named thread's known running descendants and fans out exact
per-thread interrupts; it is not atomic subtree authority, so accepted results
deliberately report `subAgentsHandled: false` and retain client fallback.
Managed-0.153.4 actual-plugin QA on 2026-09-10 passed its executed scope:
side-effect-free root and named-child confirmation, accurate descendant counts
and named-thread state, root-only `keep`, named-child subtree isolation,
full-root snapshot fanout, authoritative `turn_aborted` for every selected
target, and a surviving runtime. Full-stop targets became non-busy in plugin
status; root `keep` stopped its own turn while effective root status remained
busy for retained descendants. Live matrix is partial: no
pending-input request surfaced, so that case remains automated rather than
live-plugin coverage.
From codex-cli 0.167 a started `subAgentActivity` carries the child's resolved
`model` and `reasoningEffort` (schema dump, 2026-11-12); live child messages
show them as model and effort, as replay already did from `turn_context`. Older
Codex falls back to the child's `thread/read` model and effort, when present.
Live check with an API-key provider on 0.167.1 (2026-11-12): with
`[features] multi_agent_v2 = true` the child session appears and its messages
carry the model; the effort was not exercised because Codex sent no reasoning
effort for the custom model. With `multi_agent_v2` off, Codex's default in
0.167.1, sub-agents arrive as v1 `collabAgentToolCall` items; a completed
`spawnAgent` call with exactly one receiver names the child thread, so the
child session and its subtask tile appear live and in replay (live check on
0.167.2, 2026-11-12). The `<subagent_notification>` user message Codex adds to
the parent when a v1 child finishes is hidden, as the tile already shows it; v2
sends none. In both modes `wait_agent` renders as a "Waiting for N sub-agents" tool row. Sessions whose v1 sub-agents ran before
this mapping keep their generic `Spawn_agent` card, because their child was
never registered.

⁴ Copilot CLI (plugin targets 1.0.129) runs custom agents as subagents. When
probed on 1.0.80, inside the supported range (minimum 1.0.78), its Agent Client
Protocol server exposed no subagent lifecycle, no child session, and only the
turn-wide `session/cancel`. Copilot's changelog says ACP clients receive
subagent IDs since 1.0.81; Sesori has not re-probed on the 1.0.129 pin and maps
no Copilot sub-agent data, so these cells stay 🚫 until a probe confirms usable
sub-agent identity, lifecycle and per-child stop.

⁵ Cursor (PATH minimum `2026.09.23`, managed target `2026.12.29-c9d2c23`;
shapes derived from the CLI bundle on 2026-10-06 and not yet confirmed on the
wire) runs each sub-agent as a native child session once the client sends
`clientCapabilities._meta.subagents: true`, which Sesori always does. A Task
tool call renders no generic card: `subagent_spawned` opens one tile linked to
the child session, and `subagent_state_update` settles it (`completed`,
`failed` as error, `cancelled`, and `disconnected` as error because the outcome
is unknown; an unknown state finishes nothing). The tile's prompt comes from the
Task call's input. Nested sub-agents attach to their direct parent, and a
resumed sub-agent run is a new `<agentId>.<n>` child. Cursor holds the root
prompt open while any sub-agent runs, background ones included, so the root
stays busy until they finish. `cursor/task` requests are acknowledged and
ignored. Reloaded history (`session/load`) keeps its childless tiles for
completed foreground Task calls; only live tiles link a child session.
Unverified: whether loading a child id returns its transcript, whether
`session/list` lists child sessions, and whether pre-capability transcripts
carry `agentId`.
From `2026.12.01-2cce722`, the update check of an interactive Cursor launch may
repoint the user's own `cursor-agent` link to the Grok CLI. A PATH `cursor-agent` that then fails
the version check is reported as outdated or unverified and does not start;
that case is untested against a real switched install.
Cursor can cancel only the root: `session/cancel` cascades to every
descendant. A stop on the root while sub-agents run asks for confirmation;
`stop` sends one root cancel, resolves pending input for the root and every
descendant, waits up to 20 seconds, and then fails with HTTP 502 if any
sub-agent is still running. A stop addressed to a sub-agent session is refused
with a "stop the parent session" message before any cancel, and queued prompts
stay. A follow-up prompt while sub-agents run uses the shared stop-and-send, so
it cancels every running sub-agent, background ones included, as on Grok.

⁶ Hermes (hermes-agent 0.19.0) has `delegate_task`, but its ACP adapter
flattens delegation into an ordinary tool call and maps `session/cancel` to a
hard interrupt of the whole agent; no child ids or per-delegate stop cross the
seam. Not re-probed on the supported range (minimum 0.20.0); the plugin still
maps no delegation data.

⁷ Pi (0.84.4) has no native sub-agents. Delegation exists only through
third-party extensions (`pi-subagents`) that spawn separate `pi` processes with
their own control channel, invisible to the RPC stream Sesori drives. Not
re-probed on the supported range (minimum 0.99.0).

⁸ Oh My Pi (18.0.3) has subagents, but its ACP mode maps the task tool to a
generic `tool_call` with no ids or lifecycle notifications; those exist only in
`--mode rpc`, which Sesori does not drive. `session/cancel` aborts the whole
turn.

⁹ DeepSeek's published adapter 0.3.2 over dsh 0.3.0-rc.2 is the managed target;
adapter 0.1.5 remains the minimum accepted runtime. From dsh 0.2.0 a sub-agent
may delegate only one level by default (previously three), with at most eight
active; users raise `subagent.config.maxDepth` in their DeepSeek profile. Provider
settings live in `$DSH_HOME/profiles/sesori/cordis.patch.yml`; `settings.yaml` is
ignored with no automatic import, and a custom provider `baseURL` must speak the
Anthropic Messages API. From dsh 0.2.1 every `subagent` and `subagent_fork`
delegation starts a background child, and the harness lists no models until a
provider credential is configured, so session-option discovery fails with setup
guidance instead of a later failed prompt. ACP uses native subtree stop for the named scope
and every independently resident descendant root, while ordered input cancel,
exact-child authority, lifecycle, tiles, and child catalogs remain native-backed.
Released clients retain their own child fanout. Phone stop/input QA ran only on
adapter 0.1.4, below the 0.1.5 minimum, and has not been repeated on a supported version.
The adapter loads explicitly installed local plugins from only the application-owned
`$DSH_HOME/profiles/sesori` profile on startup, including after `dsh --profile sesori`
rewrites the profile root, then reapplies Sesori's mandatory
runtime constraints; profile changes require restart. A failing optional profile plugin is
skipped with a stderr warning; an invalid profile or failing required row falls
back to the pinned in-memory graph. These plugins are trusted local in-process code, not a
trust grant for future cloud or otherwise managed-trust runtimes.
The native model catalog includes `deepseek-flash` (DeepSeek V4.1 Flash) with
image input and reasoning controls. Refresh rereads the installed harness's
configured catalog; it does not upgrade that harness or fetch a live provider catalog.
Native `web_search` and `web_fetch` tools are enabled: outbound requests occur
when invoked, without a Web BFF, HTTP listener, extra process, or telemetry exporter.

¹⁰ Grok Build (1.0.5, probed 2026-09-03, 2026-09-10, and 2026-09-12) sends
`subagent_spawned`/`subagent_progress`/`subagent_finished` with parent and child
session ids as `_x.ai/session_notification` extension notifications and streams
child updates under the child id. Root `session/load` replays lifecycle as
`_x.ai/session/update`; an unfinished loaded episode can settle later through
`_x.ai/session_notification`, so both remain in the replay drain. Sesori exposes
persisted/live children, loads child transcripts by exact native id, and rebuilds
root tiles from each exact child's first user-message run only when that run is
nonblank, without reading live tracker state. A blank or missing first run
produces no tile; later runs never substitute. Permission denial persistence is
unverified and has no outcome model. Grok scoped stop snapshots the named
scope before mutation, sends root `session/cancel` first, and fans out exact
`_x.ai/subagent/cancel {subagentId}` requests for its running children. This is
not complete native subtree authority: accepted results deliberately report
`subAgentsHandled: false` and retain current-client fallback. Main-agent-only
stop is unsupported because root cancellation stopped every observed child;
idle-root child-only `keep` remains side-effect free. Automated coverage proves
rejection, fanout, outcome mapping, lifecycle-only settlement, and exact pending
permission/queue isolation. Production-composition QA after PR #1429 passed its
executed named-isolation, full-stop, idle-keep/wake, already-finished, replay,
settlement, fresh-session, and runtime-reuse scope; root confirmation reuses an
earlier passing run. That unchanged headless run emitted no permission request.
Subsequent owned-phone QA exercised one genuine request with `Once`; no question
support is claimed. The bounded phone matrix passed creation, tile lifecycle,
exact Stop dismissal and full cancellation, same-session/runtime reuse, cold root
history, and exact read-only child navigation. Final fixed-build QA showed one
stable child-owned initial row plus one assistant/tool/assistant sequence on two
opens. Background completion delivery was attempted, but no OS notification was
observed; notification and push delivery remain unclaimed.

¹⁹ Antigravity's official managed ACP pair (package 1.0.0, runtime
`agy_acp_server_20260818_01_RC01`, probed 2026-09-12) can invoke native internal
sub-agents. Two authenticated default-mode turns returned the expected bounded
reasoning result after `invoke_subagent` activity and one warning-free
`allow_once` decision each. The official ACP projection does not expose a
trustworthy Sesori subtask seam, however: every update carried only the parent
session id; no child session, child id, child lifecycle extension, background
fact, or child-cancel method appeared. Live `invoke_subagent` calls moved from
`pending` to `failed` even though the root reported the delegated result, while
`session/load` replayed those same calls as `completed`, string-encoded their
structured input, and supplied blank raw output. Nested work appeared only as
additional generic parent-local tool calls without correlation to the invocation.
Sesori therefore keeps these calls generic and does not infer tiles, child
history, descendant busy state, or scoped stop from call order, prompt text, or
replay's contradictory status. Standard turn-wide `session/cancel` remains
available, but it cannot implement any sub-agent-specific stop row above. This
is a limitation of the ACP projection Sesori drives, not a claim that native
Antigravity lacks delegation. Not re-probed on the current `1.5.29` CLI; the
plugin still maps no sub-agent data. Details:
[completed probe record](../.plan/completed/claude-inline-subtasks/followups/antigravity-probe.md).

¹¹ Pi (0.84.4, probed 2026-09-05) reports it from `pi --list-models`, which
prints one row per usable model and otherwise prints the
"No models available. Use /login…" text that
`PiRpcClient.noModelsDiagnosticPrefix` already matches on the session path, so
an empty listing is the logged-out signal. Listing resolves every credential
source Pi accepts — `~/.pi/agent/auth.json`, inline provider keys in
`~/.pi/agent/models.json`, and environment API keys — which reading the auth
file alone would not: a user carrying only an environment key or a local
provider has no `auth.json` entry and a working install. `pi auth check` is
unusable here because it requires an explicit `--provider` or `--model` and Pi
exposes no global variant. Verified against a fresh Sesori-managed 0.84.2
install with no credentials; not re-probed on the supported range (minimum 0.99.0).
A logged-out RPC process still starts, on a placeholder `unknown` model, and
rejects a prompt with "No API key found for the selected model." (seen on
1.5.2, 1.6.0, 1.6.1, 1.7.0 and 1.8.0). The plugin matches that first line exactly. The turn fails
with the login toast, and then the plugin reports authentication required with
the same `/login` action as setup detection, as Claude does for a login that
fails at turn time.

¹² OpenCode (1.18.25, probed 2026-09-05) has no logged-out state to report.
`opencode models` lists the bundled free `opencode/…` models identically with
five credentials and with zero, so an install with an empty credential store
is usable and ready is the correct state for it. `opencode auth list` counts
credentials, but that count is not this capability: reporting authentication
required from it would block working installs. Ready remains correct for
OpenCode regardless of stored credentials.

¹³ Copilot has not been probed for a non-interactive credential check.

¹⁴ Oh My Pi (18.1.10, probed 2026-09-05) reports it from `omp models --json`,
which returns `{"models":[]}` with no credentials and a populated list
otherwise — the same signal Pi exposes, in a structured form. Only a listing
that parses and reports no models downgrades setup: supported releases reach
back to 17.2.13 and `models --json` is not guaranteed across that range, so an
unparsable or failing listing leaves setup ready instead of regressing a
working older install.

¹⁵ DeepSeek already probes readiness in `inspectSetup` but maps a negative
result to `PluginSetupUnknown`, so a logged-out install is reported as
undetermined rather than as authentication required.

¹⁶ Grok Build (1.0.5, probed 2026-09-05) reports it from `grok models`, which
prints `You are logged in with <account>.` or `You are not authenticated.`
ahead of a model list that is identical either way, so the authentication line
is the signal and the listing itself is not one. Only that line downgrades
setup; unrecognized wording leaves setup ready rather than blocking a working
install on a phrase a later release may change.

¹⁷ Hermes 0.19.0 exposed no effort or thinking levels over its ACP seam. From
0.22.6, new and load results carry a reasoning-effort `configOptions` entry
(category `thought_level`), set through `session/set_config_option` (read in
the 0.23.1 source, 2026-11-12). Sesori does not drive it yet, and the 0.20.0
minimum predates it.

¹⁸ DeepSeek model ids are deliberately opaque tokens with no vendor signal, so
its models keep DeepSeek's catalog order; its efforts are ordered.

²⁰ Muse Code (1.4.28, probed 2026-12-11) reports it from `muse usage --json`,
which needs no session or workspace trust and, logged out, exits 1 at once with
"not logged in: run `muse login` first". Only that wording downgrades setup;
any other output or failure leaves setup ready. The logged-in output is not yet
verified, since no Muse account was available; a signed-in check is still to come.

## Weekly allowance

Sesori shows how much of the computer login's weekly plan allowance is left. It
reads only the window the harness labels weekly and shows nothing rather than
guess.

| Harness | Native seam | Sesori availability |
|---|---|---|
| Claude Code | Experimental `get_usage` control request (`rate_limits.seven_day`, percent used); after a turn, a `seven_day` `rate_limit_event` (fraction used) when `get_usage` is missing | ✅ On request and after each turn. A request with no session process starts a short probe process. API-key, Bedrock and Vertex logins report no rate limits, so nothing shows |
| Codex | `account/rateLimits/read`; `account/rateLimits/updated` after each turn | ✅ The `codex` bucket's window lasting 7 days ±5% (the TUI's rule). A login without a ChatGPT plan gets an error, so nothing shows |
| Other harnesses | No plan rate limit seam | 🚫 |
