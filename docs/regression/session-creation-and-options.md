# Session Creation And Options

## Capability

How sessions start, and the options a session runs with. In the current app the user creates no session: Sesori's
setup starts each profile's orchestrator, the orchestrator starts agents with `create_agent` and adopts existing
sessions with `create_agent_from_session` (see [Sesori MCP](sesori-mcp.md) and
[Sesori agents and calendar](sesori-agents-and-calendar.md)). v1.16 apps still create sessions through
`POST /session/create` and its options and defaults routes (compatibility), and 1.x scheduled tasks start run sessions
until a Sesori profile exists, which adopts them as duties (see [Scheduled tasks](scheduled-tasks.md)). Per-session
options (agent, model and effort, fast mode, approval mode, slash commands) are discovered per plugin by the bridge
and picked in the session composer, which Sesori's chat uses on phone and desktop.

## Required Behavior

### Sesori's own sessions

- Every orchestrator and agent session is created with no first prompt, on the harness's own defaults except a
  requested model; no agent, variant or fast mode is sent and no dedicated worktree is made. Its YOLO approval override
  and its roster row (role, name, label, harness) are stored in the transaction that stores the session row, so the
  session never exists outside the roster or outside YOLO; if registering fails, no session is stored. It never changes
  the remembered new-session defaults and gets no generated title, since there is no first text.
- An orchestrator is created project-less: at first setup, for each added profile, and at bridge start for every
  profile that is not archived and has lost its orchestrator (on the profile's harness, when that harness is available
  and carries Sesori's tools; otherwise it is logged and tried at the next start). Its brief or "Sesori restarted"
  notice is then delivered after its turn (see [Sesori home and first run](sesori-home-and-first-run.md)).
- `create_agent` creates the agent's session on the named harness. With `folder`, the folder's catalog project is used,
  opened without Git when not yet listed; without one, the session is project-less. A requested `model` must be in the
  harness's option list for that project: a stale cached list that lacks it is refreshed once, and an unreadable list
  lets the model through. Refusals are listed in [Sesori MCP](sesori-mcp.md). `set_agent_model` and
  `POST /agents/:id/model` later replace the agent session's remembered model and effort the same way.
- Each Sesori session runs on one harness login. The orchestrator starts on the profile's remembered account (the
  computer's login unless set). `create_agent` takes an optional `account`, an id that `list_harnesses` lists, and
  otherwise uses the computer's login. Moving an agent or the orchestrator to another harness puts it on the account
  the request names, or on that harness's computer login when it names none. See [harness accounts](harness-accounts.md).
- Moving the orchestrator to another harness keeps its role on the new session and gives it no pending opening notice;
  agents' unsent messages to Sesori go to the new session, and a message already being sent reaches exactly one
  session. The same holds for an agent's unsent messages when the agent moves.
- `create_agent_from_session` creates nothing: the outside session keeps its harness, folder, model and history and
  gains the roster row and YOLO override together under its session lock.
- A project-less session runs in its own new folder `~/.sesori/scratch/<YYYY-MM-DD>-<random>` (the root is created when
  missing), stored as the session directory. There is no repository, so a dedicated-worktree request is ignored: no
  worktree, branch or base commit is recorded and the backend receives no worktree context.

### Creation contract (v1.16 apps and scheduled runs)

- Creation resolves the project handle before checking plugin routability, so an unknown project causes no plugin,
  metadata, Git or persistence effect. Plugin start, worktree preparation, backend creation, durable binding and
  first-input or slash-command acceptance are synchronous; generated metadata starts only after them and never delays
  the queryable session response. A prompt start and a command start are exclusive.
- A create whose first command the harness refuses as stale deletes the session it made (removing a project-less
  session's folder) before answering with the stale-options rejection, so no empty session sits beside the retry. This
  applies to a scheduled run's first session too.
- After a user creation is accepted, the bridge remembers its agent, model, effort and fast mode per plugin for v1.16
  apps' next New session; a failed creation, a scheduled run and Sesori's own sessions never replace it.
- A title from the backend may come in the response; otherwise a generated title arrives later as a conditional
  `session.updated`. A user rename or a deletion wins, and a failed plugin rename keeps the local title.
- Graceful shutdown fences new creates, aborts and drains metadata work, drains session operations, then closes event
  delivery. Attachment-bearing creates encode incrementally and keep the exact wire payload at maximum size.
- Dedicated mode creates a worktree on a detached HEAD at the latest commit of the resolved base branch and creates no
  branch. Its directory is a lowercase `color-animal` slug under
  `~/.sesori/worktrees/<project folder>-<8-hex path hash>/`, outside the project; occupied paths are skipped, then a
  secure hex suffix is tried, and a path an archived session's kept HEAD ref holds is never reused. It falls back to the
  project directory when the repository is absent, commitless or creation fails. Base-branch refresh skips fetching
  without an `origin`; an unfetchable origin is logged and existing refs are used. `/project/base-branch` reads and sets
  the base for later worktrees, rejecting empty input.
- The worktree note asks the agent to create a branch for the task before its first commit. It never shows as the
  user's message: the bridge strips it from every text part before storing or delivering, keeping a leading command
  token, except where an OpenCode command template expands it mid-text (see `docs/HARNESS_CAPABILITIES.md`). A
  session's reported branch is the one stored for its dedicated worktree, never the current checkout.
- OpenCode v2 creates standalone sessions; a parent-linked creation request fails before mutation. OpenCode 2 opens a
  project and its new sessions by the project's real path, so files added through a symlinked project still refresh.

### Options discovery and cache

- Options (agents, providers and models, effort variants, fast mode, commands) are discovered per plugin and cached
  under the plugin's declared coherence scope, project or plugin. Concurrent requests coalesce, an incomplete
  observation never replaces a complete cached one, a moved project invalidates its entries, and a payload that no
  longer decodes is discarded by revision and rediscovered.
- Read intents stay distinct: a normal load serves a valid cache or discovers, a cache-only read never discovers and
  reports cache-unavailable, and an explicit refresh forces discovery. Failure with a valid cache serves it; failure
  without one is an explicit error, never an empty set. Automatic refresh never starts a stopped backend, and a backend
  started only to discover idles out within five minutes unless a session uses it.
- A normal load reports a cache older than ten minutes, or captured before this bridge process started, as stale; the
  client refreshes it in the background with the options on screen and usable. One background refresh runs per
  selection; an explicit refresh joins it only while it can still deliver, and a choice the user made meanwhile
  outranks its result.
- Every committed snapshot is announced as `session.options_updated`, naming the plugin and, for a project-scoped
  catalog, the project. An open session on that plugin re-reads the cache without discovering and revalidates its
  agent, model and variant, newest answer winning. Backend change events refresh the named session's catalog, or every
  project the plugin already holds a snapshot for; OpenCode 2's `agent.updated`, `command.updated`,
  `provider.updated`, `model.updated` and `skill.updated` do the same.
- A plugin may declare start warm-up work, run once per routable generation and never awaited. OpenCode warms its
  command catalog.
- Authentication-required discovery keeps any last-good options without reporting a successful refresh and answers
  `/session/options` with a typed condition and plugin-owned bounded guidance; it never blocks the runtime globally.
  A session's stale-option recovery shows that guidance and parks the prompt instead of retrying.
- A native command that changes a setting a composer picker owns is never listed, and sending one fails as stale:
  Claude `/model`, `/effort`, `/fast`; OMP `/model`, `/switch`, `/effort`; Hermes `/model`; Copilot `/model`,
  `/allow-all`, `/permissions`; Grok `/always-approve`. Commands no picker covers stay listed.

### Model and effort catalog rules

- No picker offers an unnamed "Default". Plugins list effort variants strongest first on one ladder (`persistent`,
  `ultra`, `max`/`highest`, `xhigh`, `high`, `medium`/`mid`, `low`, `minimal`/`min`, `off`/`none`; unknown names follow in
  backend order) and declare the default separately: the backend's own where it names one (Claude `high`, Codex,
  DeepSeek, Grok), else the first listed. Hermes exposes none; Claude and Pi drop names outside their closed sets.
- On a model switch an existing compatible variant is kept; otherwise the agent's declared variant when valid, then the
  model's declared default, then the first listed.
- Anthropic and OpenAI models rank strongest first by one shared rule (newest generation, then Fable, Opus, Sonnet,
  Haiku, or Astra, Sol, Terra, Luna, the bare GPT model, other suffixes, then the fuller version); other vendors keep
  the plugin's order (OpenCode newest release first, DeepSeek as listed). The picker never reorders.
- Models carry their family. Codex derives it from the id suffix in display case (`gpt-5.6-sol` is `Sol`); a bare or
  unparsable id is its own family with no subtitle. A family's representative is its newest release, ties going to the
  first listed. A provider without an available declared default starts on its newest dated model, else the first
  listed.
- One rule reconciles a selection everywhere: a model reported unavailable is neither selectable nor a source of
  variants, an agent's declared model is validated before adoption, hidden agents and sub-agents are never entries, a
  withdrawn agent falls back to the first selectable one, and the variant list belongs to the selected model. What the
  caller asked for wins while the catalog offers it; only then does retention keep the session's transcript model or
  the model on screen, then the agent's declared model, then the catalog default. A refresh takes no retention.
- A history re-import naming a model the cached catalog doesn't offer, or naming one while no catalog is cached, keeps
  the session's stored model, so the picker and bridge-sent prompts (notices, wake-ups) stay on a model that runs.
  It also keeps a stored model the catalog offers when history names another one the harness reports under the same
  API name: Claude reports `opus` and `opus[1m]` both as `claude-opus-…`, so a session on `opus[1m]` stays on it,
  taking the effort history records.
- The orchestrator's and agents' sessions always keep their stored model and effort: neither a model the harness
  reports during a turn (OpenCode does at each step), nor its own selection read when the chat opens or by a catalog
  rescan, nor a history re-import replaces it. Plain sessions keep taking what the harness reports.
- Claude: a prompt, command or edited message with a model or command Claude no longer lists fails as stale before it
  is queued, so the client keeps the text and asks. Listed older versions and a model the session's own replies came
  from still go through, and nothing is refused before this bridge process has read Claude's list. A command counts as
  gone only when a list read since the start had it and none has it now, so one that only the project folder has still
  goes through from a worktree session. A new session's
  first prompt is not checked. Switching a running session away from an unlisted model and back is Claude's to refuse.
- Codex: a command it no longer lists, or an effort the message's model no longer lists, fails as stale before the
  turn starts. The thread's own effort still goes through, and nothing is refused without a list. A command counts as
  gone only when a list read since the start had it and none has it now, so one that only the project folder has still
  goes through from a worktree session, also right after a restart. A gone model is sent
  on purpose: the message stays in the chat with Codex's own error, which names the model.
- Claude: options are project-scoped (project, user and Claude's own `.claude/commands` and `.claude/skills`, by
  Claude's listing rules; plugins enabled only in project settings, parent folders' `.claude` and project-level
  `skillOverrides` are not applied). A probe runs in a temporary mirror holding only command and skill file copies,
  with hooks disabled and no MCP servers, so no project helper, SessionStart hook or `.mcp.json` server runs; the
  mirror is deleted afterwards and needs no symbolic-link privilege. A request with no project or a deleted project
  folder probes in the host-created state directory. Entries matching a skill name are labelled Skill. The CLI's
  `default` entry is dropped (Opus and `high` are the named defaults), only each family's newest model per context
  window is offered, and replayed and live turns are stamped with the picker id and effort through the current catalog.
- OpenCode 2 lists its skills after native commands, labelled Skill; one named like a native command or `compact` is
  hidden. Sending with a skill attaches it; a skill gone before sending fails as stale.
- Per-harness discovery: Hermes seeds from `hermes status` and discovers in a disposable ACP session whose process
  exits before that exact session is deleted (an absent-session answer completes cleanup; other errors stay visible).
  DeepSeek reads `deepseek/catalog` with opaque ids, keeps sound providers through a peer's failure, writes model then
  effort before a prompt and fails closed, and ships V4.1 Flash (`deepseek-flash`) by default. Grok uses
  initialize-owned model state, validates the full tuple and applies it through `session/set_model` before a turn,
  replacing its catalog only after a complete valid refresh. Antigravity reuses one hidden reserved no-prompt session
  for discovery, hidden from every list, pairing exact High/Medium/Low suffixes into variants. Copilot probes in an
  isolated ACP session with the user's normal login, validates reasoning against the selected model only, and accepts
  a catalog with no mode. OMP discovers modes, commands, every provider's models and per-model thinking levels in a
  project-scoped scratch session, and a deleted project folder falls back to the launch directory's options. OMP and Pi
  report project-scoped authentication-required with local `/login` guidance when no model is usable; a Pi turn
  rejected with its logged-out text shows the login toast. Pi startup extension dialogs use the RPC question path
  before native RPC reads input; catalog probes cancel them without granting MCP access, and buffered input keeps its
  order and bytes. Muse options are plugin-scoped: it discovers models (`model/list`) and per-model reasoning levels
  in an unprompted probe session in its own `muse serve` process, which it stops afterwards; a later process does not
  list that session. Discovery works logged out. It offers one agent and one command, `compact`. Model then reasoning
  level are applied through `session/set_config_option` (Muse `session/setModel`, `session/setReasoningEffort`) before
  a turn, and a level Muse no longer offers fails as stale. Checked live with a custom endpoint, not with a signed-in
  Meta account.

### Composer options

- The session composer, in Sesori's chat and every session page on phone and desktop, holds one strip above the input
  (under a pointer, in the composer's action row): one small tune control, the fast-mode pill, and status chips, which
  sit at the strip's end on touch. The tune control opens an options menu above it with a Model row (`Model · Level`)
  and a Mode row naming the selected agent. The Mode row shows only outside Sesori's chat and only when the harness
  lists more than one selectable agent (Claude, Codex, Copilot, Cursor and OMP list only their default mode; OpenCode
  lists its real agents); `SessionDetailCubit` offers no selectable agents in a Sesori profile's orchestrator chat,
  which runs as the harness's default agent, and none until Sesori's profiles tell which chat this is, so Sesori's chat
  never flashes Mode while they load. The Mode row opens the agent list from the tune control, and its pick
  applies to the next prompt. The control's screen-reader label is "Model and mode", or "Model" with no Mode row.
  While a launch's options are still committed (before its session loads), a tap on the tune control says so instead
  of opening the menu. A released mode name such as Plan that still arrives is honoured by the plugin.
- Status chips: on a 1.x session page the approval chip, YOLO under a bridge-wide YOLO setting on a bridge without
  per-session override (it opens settings), otherwise the session's approval mode (see
  [Permission auto-approval](permission-auto-approval.md)); Sesori's chat shows no approval chip on phone or desktop,
  though its session still runs as YOLO; auto-continuation while enabled but not due (see
  [Quota auto continuation](quota-auto-continuation.md)); and an alarm chip while agents have set wake-ups (see
  [Sesori MCP](sesori-mcp.md)).
- A session with sub-agents shows a pill at the strip's trailing edge: a spinner and the running count while any
  works, then the sub-agent glyph and the total. Tapping it opens the sub-agent list, running first, above the pill
  (below with more room there) without changing the composer's height. Its label reads "N sub-agents, M working".
- The tune control and the fast-mode pill are squares, 36 pt on touch and 28 pt under a pointer, with their names as
  tooltips. Under a pointer the attach and command buttons are always visible and the box grows with the draft up to a
  third of the window.
- A session that cannot prompt (a sub-agent's page, an archived session) shows what it ran with in the composer's
  place: an agent pill (only with more than one selectable agent, never in Sesori's chat) and the model control with
  no caret, press feedback or picker; screen readers hear values. The
  bridge's prompt defaults decide them, else the newest reply's agent and model; an unknown value is left out, never
  guessed. An archived session's options come from the cache only.
- The model list and command picker open as popovers anchored to their button (the model list to the tune control), inside the window edge and no taller than
  380 px, each with a search field matching names, descriptions and hints (a query typed while loading included). The
  model list groups models under provider headings, shows each family's representative plus the selected model until
  a search, and checks the selection, following changes while open. The command picker shows source tags, wraps long
  names and stays lazy for large catalogs. On desktop the search takes focus, Up and Down move one highlight skipping
  headings, Enter picks and Esc closes without a choice; while more rows follow, the list's last row fades out, as in
  every long popover, and the highlighted row always stands clear of that fade; a list too short for that, as with large text in a low window, still keeps the row in view; on the phone the keyboard stays down until the field is tapped.

### Fast mode

- A model advertises fast mode through `ProviderModel.fastMode`. The composer shows the ⚡ pill beside the tune control
  only when that support is available or unavailable; an absent or unknown value shows nothing. The orbits picker also
  carries its own fast toggle.
- Available: the bolt is yellow while on, in both themes, and neutral while off. Prompts and commands carry the choice
  as `fastMode`; a model without available fast mode always sends `false`.
- Unavailable: the pill is dimmed, and a tap changes nothing and shows the error popup with the closed reason (extra
  usage off, not on the plan, turned off by the organization, or unknown).
- Switching speed drops the backend's prompt cache. When the session has history and the model was last active within
  its cache lifetime (Codex 30 minutes; Claude 60 minutes on a subscription login or when the handshake reports no
  route, 5 minutes on API-key, Bedrock or Vertex), a confirmation explains the full re-read in both directions, and
  turning it on also mentions extra usage. Otherwise it switches at once. Last activity is the newest assistant
  message's completion (its start while streaming), else the session's last update.
- The choice is part of the session's prompt defaults: reopening, or a `session.prompt_defaults_changed` event from
  another surface, restores it.
- Codex sends it as the `priority` service tier (`default` when off) on every turn. Claude applies it through
  `apply_flag_settings` before a turn whose choice differs from the resident process; its catalog probe opts in first
  so the account's real availability reason is reported.

### Model and effort control, model list and orbits picker

- Every harness shows the model and its effort as one choice that picks both: the options menu's Model row reads
  `Model · Level`, or only the name for a model without effort. On an orbit-eligible touch composer the row opens the
  orbits picker; otherwise, and always under a pointer (desktop, an iPad driven by a pointer), it opens the model list.
  A session that cannot prompt shows the read-only chip (touch) or pill (pointer) described above.
- The model list stays a plain list; only the selected row grows a segmented strip of exactly the levels the harness
  reports, lowest on the left, or "No effort setting". Tapping another row selects that model by the switch rule, keeps
  the list open and moves the strip (the old folds as the new unfolds, about 0.25 s, no scroll); tapping the selected
  row closes it; tapping a level commits model and level in one change and closes. Reduced motion moves the strip at
  once. Each segment is a labelled button ("High effort").
- Eligibility comes from the catalog alone: exactly one provider has available models, every reported effort (ignoring
  `none`) is on the ladder `off, minimal, low, medium, high, xhigh, max, ultra, persistent`, at least one model reports a level, and
  a model is selected. One off-ladder name (`mid`, `highest`, Oh My Pi's `auto`) makes the catalog ineligible.
- The read-only chip matches the agent pill (height, surface, border, shadow, font) and hugs its text: the name in full
  ink, then `· <Level>` in the tertiary colour. Under large text the level takes at most half the room and the name
  keeps its end behind a leading ellipsis; nothing overflows. Opening the model list dismisses the keyboard.
- The orbits picker opens from the Model row with a light haptic, over a near-opaque scrim, its rings centred on the
  tune control's leading end: one ring per ring
  model, outermost first in catalog order, with the name along the arc, and one ray per ladder level any ring offers.
  The strongest level sits near the vertical, right after the name, the weakest near the horizontal; five levels fan
  from 10° to 82°, about 47 pt apart on the innermost ring. The choice is an ink ring with a centre dot; a trail runs
  from the weakest level up to it with solid dots, every other dot hollow. Dark mode tints hollow dots and the "All N
  models" pill as beads lighter than the track. Up to nine levels fit a ring. Entry is a ripple of about 0.34 s with
  no overshoot, a plain fade under reduced motion; small overlays shrink the rings. Every level word stays on screen,
  also in landscape down to about 360 pt high: a word near the edge first moves closer to the rings, then the rings
  shrink. The fast toggle and the account pill keep their text inside at every text size.
- The rings are the latest model of each family, up to four, in order of first appearance, the same representatives
  the model list shows; the selected model joins when absent, taking the fourth's place if needed. A catalog without
  families (Claude Code today) gets its first four models.
- Press, slide and release on the open picker: while a finger is down the picker previews exactly the selected state at the dot under it, with its level word in a small
  pill above the finger, and a selection haptic on each new patch. Releasing on a level dot picks model and level in
  one change; on a ring's name it picks the model by the switch rule; anywhere else it closes with no change and no
  haptic. A second finger is ignored. Names are picked along their arc and their drawn letters (at least about 44 pt).
- Tap: a tap on a dot or name picks as a release would, and a tap on empty space closes it. A model without levels has
  one dot, picked from anywhere on its ring.
- The fast toggle in the bottom-right corner shows when the current or any ring model has fast mode, answers only a
  press that starts on it, and follows the ⚡ pill's flow; on a model without fast mode a tap says "`<model>` has no
  fast mode."
- "All N models" shows only when the catalog has more available models than rings; it closes the orbits and opens the
  model list at the tune control, dismissing the keyboard, listing every available model, where a level sets the effort too.
- Each dot, name, the "All N models" pill and the fast toggle is a labelled button; the OFF dot reads "`<model>`,
  effort off".

### Cursor workspace trust

- Cursor refuses sessions in a folder it does not trust. Opening a project in Sesori trusts that folder in Cursor, with
  no prompt or approval card: before the first session create, load, resume or history read in a folder, and before
  options discovery for a selected project, the bridge runs a short-lived `cursor-agent acp --trust` in the resolved
  folder, once per folder per bridge run. This writes Cursor's own persistent trust marker, which stays after the
  bridge stops. Dedicated worktrees and Sesori's scratch folders are trusted the same way.
- The bridge never trusts the filesystem root, the home folder or a folder that contains home, compared after
  resolving symbolic links; Cursor then reports its own "Workspace Trust Required" error. A failed attempt is tried
  again on the next session. Cursor sessions listed only for options discovery are not trusted.
- The trust process starts the Cursor binary by absolute path and gets the folder only as its working directory, never
  as an argument, so a folder name or a repository's own `cursor-agent.cmd` cannot run as a command on Windows.

## Regression Levels

| Level | Boundary | Plugins | Platforms | Added coverage |
|---|---|---|---|---|
| L1 Smoke | Headless bridge | Representative | Release-target bridge host | Sesori setup starts a project-less orchestrator in its own scratch folder, in YOLO and on the roster; a `/session/create` with a first prompt returns a queryable session with a working directory. |
| L2 Routine | Automated; headless bridge | Representative | Release-target bridge host | Bridge tests `session_creation_service_test` (Sesori's own sessions: no prompt, registered with the row, none stored when registering fails, catalog project on its model; scratch folder ignoring a worktree request), `sesori_agent_service_test`, `sesori_setup_service_test`, `create_session_handler_test`, `session_options_service_test`, and in the Cursor plugin `cursor_workspace_trust_service_test` and `cursor_session_options_service_test`. Headless: options return agents, models, commands and the remembered plugin selection; refresh discovers; cache-only reports unavailable without discovering; a stale cache is served and reported stale; a committed snapshot emits `session.options_updated` with the right scope; a dedicated worktree is a `color-animal` detached HEAD at the base tip; metadata never gates the response; Hermes discovery cleanup and Pi startup dialog fixtures. Client tests: `agent_model_buttons_test`, `model_effort/`, `model_orbits_calculator_test`, `fast_mode_toggle_calculator_test`, `default_model_selector_test`, read-only pills in `session_detail_body_test`. |
| L3 Release | Client end to end; live plugin | Every supporting production plugin | Headless iOS simulator; macOS desktop for the pointer layout | In Sesori's chat on OpenCode: the options menu has a Model row and no Mode row, and model, effort and fast mode apply to the next prompt; in an OpenCode agent session the Mode row picks the agent for the next prompt; on an orbit-eligible catalog (at least Claude Code and Codex) the Model row opens the orbits, and a press-slide-release and a tap pick model and level, a release outside changes nothing, the fast toggle confirms a warm-cache switch, "All N models" opens the full list; an ineligible harness (Oh My Pi, Hermes) opens the model list and its strip's level runs; Codex shows the newest model of each family; a stale cache refreshes in the background with no loading state; an options change for the same plugin and project updates an open chat; a sub-agent's page shows read-only pills. On macOS the tune control, its menu and the model list popover with keyboard highlight. `create_agent` with and without `folder` and with a model starts the agent in that project or its own scratch folder; v1.16-style `/session/create` with a dedicated worktree and a slash-command start. Copilot, Grok, DeepSeek and Antigravity use only advertised values and reject a stale tuple. Cursor in an isolated HOME: the first session in an untrusted project and in a dedicated worktree starts, history and resume work after the marker is removed, and home or its parent is refused. |
| L4 Extended | Live plugin; headless bridge | Every supporting production plugin | Release-target bridge host | Occupied worktree paths and suffix exhaustion; non-Git, empty repository, worktree, metadata, plugin rename and persistence failures keep a usable session; rename or deletion beats a late title; failure with and without a retained cache; concurrent option requests coalesce; automatic refresh leaves a stopped plugin stopped; a moved project invalidates its options; an orchestrator recreated at bridge start after its session went. |
| L5 Full | Headless bridge; packaged or external | Every supporting production plugin | Release-target bridge host | Cache expiry and an undecodable entry recover; creation refused for a non-routable plugin and an unknown project; attachment creation only where declared; a released v1.16 app's New session against the current bridge. |

## Exploration Guidance

Vary the creator: Sesori setup, an added profile, a restart that recreates a lost orchestrator, `create_agent` with a
new folder, an existing project folder, no folder and a model the harness lacks, and a v1.16-style create with and
without a dedicated worktree or a slash command. Vary warm cache versus fresh discovery and a cache from before the
bridge restarted. For the composer, vary catalogs with fewer and more models than rings, a selected model outside the
rings, models without levels, mixed fast-mode support, Pi's `off`, Oh My Pi's `auto`, a second provider, the largest
text size, reduced motion, light and dark, a landscape phone, the keyboard up while opening the options menu, Sesori's chat against an OpenCode agent session, and a fast slide
across several patches. For pickers, vary long names, every command source, no-match searches and a trigger near the
window edge on desktop. For per-harness catalogs, vary default versus explicit tuples, a model change whose reasoning
catalog differs, malformed optional entries, refresh failure with a last-good catalog and authentication failure.

## Failure Signals

- Sesori's session exists without its roster row or YOLO override, takes a first prompt, gets a generated title,
  changes the remembered new-session defaults, or a project-less one gets a worktree or another session's folder.
- `create_agent` starts on a model the harness's current list lacks, or a folder agent runs outside that folder.
- Creation succeeds for a non-routable plugin or an unknown project, metadata delays the response, a stale first
  command leaves an empty session, or a late title overwrites a rename or resurrects a deletion.
- Recorded worktree, branch, base branch or base commit disagrees with Git; a new worktree starts on a branch or off
  the base tip; a worktree name is not `color-animal` or collides; bridge context renders as the user's message.
- Options are empty or reported fresh where discovery failed or needs a login, a partial observation overwrites a
  complete cache, a cache-only read starts a backend, a background refresh shows a loading state, runs twice or reverts
  a choice made meanwhile, or an open session keeps options the bridge has replaced.
- A model reported unavailable is selectable or offers variants, an agent's declared model is adopted unchecked, or a
  variant list belongs to another model.
- Read-only pills open a picker, show a caret, guess an effort or make the harness discover.
- The ⚡ pill shows for a model without fast mode, hides for an unavailable one, sends `fastMode: true` where it cannot
  run, switches without confirmation on a warm cache, or loses the choice on reopen.
- Sesori's chat shows a Mode row, a harness with one selectable agent shows one, the composer shows a model or agent
  pill beside the tune control, or a tap on a read-only tune control does nothing.
- Model and effort show as two choices, an ineligible catalog or the pointer layout opens the orbits, a pick arrives
  as two changes, or the prompt runs another level than picked.
- The model list's strip shows unreported levels or another order, scrolls the list as it moves, closes on a tap on
  another model, or stays open after a level.
- The orbits pick on a release outside, close on the first tap, change speed after a slide ending
  on the fast toggle, omit the selected model, show two models of a family or more than four rings, draw the weakest
  level beside the name, or overflow a small or landscape phone.
- A per-harness catalog interprets an opaque id, invents an option, validates effort against another model, creates a
  session during refresh (Grok), more than one reserved session (Antigravity), or dispatches after a partly applied
  selection.
- A Cursor session in an opened project fails with "Workspace Trust Required", or the bridge trusts a folder the user
  did not open, the root, home or a folder above home.

## Known Limitations

- The current app creates no session itself; New session, its project picker and the worktree option are 1.x only
  (v1.16 apps). Sesori's sessions never use a dedicated worktree.
- Sesori does not create parent-linked OpenCode v2 sessions.
- Prompt attachments and fast mode are capability-gated, so absence is not failure. Only plugins registered in the build
  under test count.
- The orbits picker is touch-only. Claude Code reports no model families, so a Claude catalog with more than four
  models shows its first four plus the selected model.
- Claude's per-project listing skips plugins enabled only in project settings, parent folders' `.claude`, and
  project-level `skillOverrides`, so a skill turned off there still lists and fails when run.
- OpenCode command templates can show the worktree note mid-text. DeepSeek refresh rereads the installed catalog, not a
  live provider endpoint. A deleted OMP project folder shows the launch directory's options until a refresh.
- Antigravity keeps one Google-owned empty discovery artifact; Copilot's probe can leave upstream history residue.
- Grok accounts can advertise one model or no reasoning variants.

## Sources

- Bridge: `bridge/app/lib/src/services/session_creation_service.dart`, `sesori_setup_service.dart`,
  `sesori_agent_service.dart`, `session_options_service.dart`, `worktree_service.dart`,
  `bridge/app/lib/src/repositories/scratch_repository.dart`, `session_metadata_repository.dart`,
  `bridge/app/lib/src/routing/create_session_handler.dart`,
  `bridge/app/lib/src/routing/sesori_mcp/groups/agents/agent_tool.dart`, and their tests
  (`session_creation_service_test`, `sesori_agent_service_test`, `sesori_setup_service_test`,
  `create_session_handler_test`, `session_options_service_test`).
- Contracts: `bridge/sesori_plugin_interface/lib/src/models/plugin_session_options.dart`,
  `bridge/sesori_plugin_interface/lib/src/models/catalog_strength_order.dart`,
  `shared/sesori_shared/lib/src/models/sesori/session_options_error_response.dart`.
- Plugins: `bridge/sesori_plugin_opencode/lib/src/v2/`, `bridge/sesori_plugin_codex/lib/src/repositories/`, and the
  services and repositories of `sesori_plugin_omp`, `sesori_plugin_deepseek`, `sesori_plugin_copilot`,
  `sesori_plugin_antigravity`, `sesori_plugin_grok`, `sesori_plugin_muse`, with their package tests.
- Client: `client/app/lib/features/session_detail/session_detail_screen.dart` (`SesoriChatSession`),
  `client/module_app_ui/lib/src/features/session_detail/widgets/session_detail_composer_controls.dart`,
  `agent_model_buttons.dart`, `model_effort/`, `fast_mode_toggle.dart`, `yolo_chip.dart`,
  `session_approval_chip.dart`, `client/module_core/lib/src/services/session_selection_calculator.dart`,
  `fast_mode_toggle_calculator.dart`, `model_orbits_calculator.dart`, `session_approval_calculator.dart`,
  `session_detail_load_service.dart`, `client/module_core/lib/src/utils/model_filter/default_model_selector.dart`.
- Client tests: `agent_model_buttons_test`, `client/module_app_ui/test/features/session_detail/widgets/model_effort/`,
  `model_orbits_calculator_test`, `fast_mode_toggle_calculator_test`, `default_model_selector_test`,
  `session_detail_body_test`, `desktop_session_detail_screen_test`, `session_detail_resolvers_test`.
- Plans: `.plan/completed/sesori-pivot/TRACKER.md` rows 25 and 26, `.plan/active/sesori-1x-removal/CLEANUP.md`.
