# Session Creation And Options

> Sesori pivot step 25 removed New session: the phone's + page and desktop's New session pane, with the worktree
> option from the app. Still current: the session page's composer options, and the bridge's launch routes, which v1.16
> apps still call. Step 32 rewrites this document; until then, treat the removed app behaviour described here as 1.x
> only.

## Capability

Starting a new session: discovering the options a plugin offers for a project
(agents, providers/models, slash commands), choosing plugin, agent, model,
variant, and worktree mode, and creating the session with its first input.

## Required Behavior

- Every new-session entry point opens in one default project. The desktop New session row and Cmd+N start with the
  open session's project, which beats even the filter, since it is where the user is. After that, for every entry
  point: the session list's filter, else "No project" on a bridge that has it, else the project of the newest
  session whose project is still listed. A project picked in a composer, or a session started in one, is not
  remembered: the next new session opens in the default again.
- The desktop sidebar's New session button and Cmd+N (Ctrl+N on Windows/Linux) open the typed setup route in
  that default, else the first listed project; with no project yet they open the Add project dialog, and the
  project it adds opens in setup.
  It opens setup rather than creating a backend session, ignores held-key repeats and respects root popup focus.
- The phone home's New session button opens setup (`/sessions/new?project=<id>`) in the default project.
  "No project" lands at once, without waiting for any session read; the newest session's project is known once
  every project's session read has settled (loaded or failed). With no default it opens a "New
  session" page headed "What should we work on?" whose "Choose a project" picker opens at once with nothing
  selected: its search first, the known projects below and "Open folder…" pinned under them; with no projects
  it offers only that action. Choosing one swaps the prompt for that project's setup page; a project chosen
  later in the setup page's own selector moves the same composer there, with its draft, on the same page.
- The desktop home shows the setup composer in place, in the same default project. A bridge whose only project
  is "No project" still shows the composer, in "No project". The project holds once it lands, so a newer session
  elsewhere never moves a draft; another filter moves it. While the list is still loading the pane waits blank,
  so a project whose sessions load first never takes the draft. With no default it shows the same "What should we work on?" prompt with nothing selected, its picker waiting for a click; with
  no projects the picker offers only "Open folder…". A pick swaps in that project's composer with a
  short crossfade (none under reduced motion).
- On phone and desktop the setup page opens with the heading "What should we work on?" and a project
  selector naming the session's project from the live project list (the route's name until it loads). The
  selector always opens a searchable project picker: a bottom sheet on a phone below 700 pt, and a popover
  anchored to the selector on wider layouts, the iPad and desktop. Under touch, the sheet and the popover
  open with the keyboard down; tapping the search field raises it, and the sheet and its field stay still
  while the list shortens above the keyboard. Under a pointer the search takes focus as the popover opens, so typing
  filters at once. The home's title switcher is the same picker. The search is the first control under the
  title, and the list holds only folder projects, never "No project". A footer is pinned below the list, outside
  its scroll, set off by a hairline: one full-width button, or, on a bridge with "No project", a "No project"
  button beside it. The search never filters or hides it, so it is there with one project, with none, and
  when the search matches nothing ("No projects match"). On a phone it sits at the sheet's bottom edge and
  rides above the raised keyboard while the search stays still; in a popover it sits right under the rows.
  Under a pointer it has a hover state, and the keyboard highlight starts on the first matching project and
  never on the button: Down past the last project highlights it and Enter picks it, typing then Enter picks
  the first matching project, and with nothing matching Enter picks nothing. When the picker chooses a
  project rather than a filter, the button is "Open folder…": it closes the picker, opens the folder browser
  once the picker has closed, and
  selects the project the browser adds. Filtering a list instead, it is "All projects": while every
  project is shown it carries a check, no project is checked, and it only closes the picker; otherwise it
  clears the filter. "No project" picks like a project row in either picker: it closes the picker and selects
  "No project", so the selector, or the home's title when filtering, then reads "No project", and it carries the
  check while it is the choice.
  Search matches project names and paths; a path shows under a name only when another project shares that
  name, shortened to the folders that tell them apart. Choosing another project moves the same composer there
  and keeps the page: its text, staged images and command, harness, worktree toggle, and agent, model, effort
  and fast-mode picks stay, and nothing on screen blanks, jumps or crossfades. Only the option pills refresh in
  place, keeping what they show until the new project answers. A pick the new project doesn't offer gives way
  to its default and comes back on switching to a project that offers it; a staged command it lacks is
  dropped. Answers still on their way for the project left are dropped; a login card's Check setup or a Retry
  still on its way is asked again of the new project, so it resolves without a second press. The session starts
  in the project shown at Send, and a composer opened before the project list named its project takes that
  name once the list does, for the failure alert and the session's route title. Choosing the current project only closes the picker. The new-session composer keeps one
  draft whatever its project. The desktop home's composer uses the same picker and works the same way, and so
  does another filter on either home. On the phone the header sits above
  the options and stays in place while the keyboard is open, the composer's or the picker's.
- The composer shows the agent entry only when the harness advertises more than one selectable agent.
  Claude, Codex, Copilot, Cursor and OMP advertise only their default mode as one agent, so their composer
  shows model and effort alone; OpenCode lists its real agents. A released mode name such as Plan or Ask
  that still arrives is honoured by the plugin, and naming the advertised default returns a session left in
  another mode to the default with its next prompt.
- The agent, model and effort selectors sit in one strip above the input on every surface, each a pill
  with a leading glyph and an unfold caret. A label too long for its pill keeps its end behind a leading
  ellipsis, "…Opus 5" rather than "Claude Op…", and screen readers hear the whole name. On a pointer
  surface the pills size to their labels; on touch they share the width. On either surface a pill whose
  share of the strip is too narrow for a readable label shows only its glyph, keeping the name as its
  tooltip, so a narrow window never overflows the strip. On a pointer surface the attach
  and command buttons are always visible and the box grows with the draft instead of opening an editor
  sheet. It stops at a third of the window and the draft scrolls, so even the minimum window keeps the
  selectors on screen.
- A session that cannot prompt, a sub-agent's page or an archived session, shows what it ran with in the
  composer's place: the same agent pill and model and effort control, sized as on that surface, with no
  caret, no press feedback and no picker; screen readers hear values, not buttons. The bridge's prompt defaults
  decide them, else the newest agent reply's agent and model. A value the session cannot know is left out,
  never guessed: the agent shows only where the harness lists more than one, and the effort only where the
  harness reported it (per-harness gaps in `docs/HARNESS_CAPABILITIES.md`). Archiving clears the defaults,
  so an archived session never shows an effort; its options come from the bridge's cache only, never from
  discovery. A harness notice sits above the pills, and with nothing known there is no strip.
- A session with sub-agents shows a pill at the strip's trailing edge. While any sub-agent works it leads
  with a spinner and the running count, then the sub-agent glyph and the total, muted; idle, it shows the
  glyph and the total only. It never claims sub-agents are finished, since an idle one can be resumed.
  It stays while a staged command, the recording hint or the saved-recording actions take the selectors'
  place. Tapping it opens the sub-agent list above the pill, running first, without changing the
  composer's height; a tap elsewhere closes it. With more room below, as under a tall draft in a short
  window, the list opens below instead, and it scrolls rather than leaving the screen. The tooltip and
  screen-reader label read "N sub-agents, M working", and a screen reader can open the list from it.
- Options are discovered per plugin and cached under the plugin's declared
  coherence scope; retention and replacement are bridge-owned.
- Claude's options are project-scoped: each project's command list holds the
  project's `.claude/commands` and `.claude/skills` entries plus the user's and
  Claude's own, and another project's picker never shows them. Claude applies its
  own listing rules to them (naming, descriptions, `user-invocable: false`, a skill
  winning over a same-named command, the user's `skillOverrides`). Not listed:
  commands from plugins enabled only in a project's settings, and entries in a
  parent folder's `.claude`. `skillOverrides` set in the project's own settings is
  not applied, so a skill turned off there still lists and fails when run. A request that names no project, or a project
  whose folder was deleted, probes in the host-created state directory, never the
  bridge process's launch directory, so a deleted project's sessions still open and
  reload with the user's and Claude's own entries.
- A native command that changes a setting a composer picker owns (model, effort,
  fast mode or approval mode) is never listed, and sending one fails as a stale
  option. Hidden per harness:
  - Claude: `/model`, `/effort`, `/fast`
  - OMP: `/model`, `/switch`, `/effort`
  - Hermes: `/model`
  - GitHub Copilot: `/model`, `/allow-all`, `/permissions`
  - Grok: `/always-approve`

  Commands no picker covers stay listed, such as OMP's `/fast`, DeepSeek's
  `/permission` and every plan command.
- A Claude catalog probe never runs anything the project controls: a project's
  probe runs in a temporary mirror holding only copies of its command files
  (`.claude/commands/**/*.md`) and skill files (`.claude/skills/<skill>/SKILL.md`),
  with all hooks disabled and no MCP servers, so opening a
  picker or history runs no project settings helper (such as `apiKeyHelper` or
  `otelHeadersHelper`), no SessionStart hook and no `.mcp.json` server. The mirror
  is deleted after the probe, also when it fails. Linked command files and skill
  folders are followed and copied; an unreadable file or a broken link is logged
  and skipped, as Claude skips it, and the rest still lists. It needs no symbolic-link
  privilege, so per-project listing works on Windows without Developer Mode.
  Managed-policy settings still apply. Failure signal: a project helper's
  or hook's side effect, or an MCP server process, appearing when only a picker was
  opened.
- Claude labels a listed command a skill when its name matches a skill in the
  project's `.claude/skills` or the user's `<config dir>/skills` (frontmatter
  `name`, else folder name); every other entry is a command. A replayed run takes
  its kind from its session project's list.
- Claude's catalog drops the CLI's own `default` model entry and names the
  selection instead: Opus is the default model and `high` the default effort, so
  every picker entry states what will actually run.
- Claude's picker offers only each family's newest model per context window
  (Fable, Opus, Sonnet, Haiku), strongest first. The CLI also lists pinned older
  versions (`claude-opus-4-8`); those are not offered, even through search. A
  family alias (`opus`) ranks by the model it resolves to, so it never sorts
  below a pinned older version.
- Claude stamps assistant and error messages with the catalog picker id and
  effort the turn ran with, so a reopened session keeps its model and variants
  selected. Replayed transcripts and live turns without an explicit selection
  map resolved names (`claude-fable-5-1`) and short family/context aliases
  (`fable[1m]`) through the current catalog; an unknown name stays as recorded.
- For every harness, a history re-import that names a model the cached catalog
  doesn't offer (a gateway that answers under another name) keeps the session's
  stored model, so the picker and every bridge-sent prompt (notices, quota
  continuations) stay on a model that runs. An offered imported model still
  replaces it, and with no stored model or no cached catalog the imported one
  is taken. Failure signal: after a bridge restart, a notice or the picker
  switches to the gateway's name and the turn fails with an unknown model.
- No picker offers an unnamed "Default" option. Plugins declare effort variants
  in picker order and may name a default; when switching models, an existing
  compatible variant is kept; otherwise a model that offers variants uses the
  agent's declared variant when valid, then the model's declared default when
  offered, then the first listed. Selecting a variant is therefore a switch
  between named levels, never a reset to unset.
- Every plugin that exposes effort variants lists them strongest first on one
  shared ladder (`ultra`, `max`/`highest`, `xhigh`, `high`, `medium`/`mid`,
  `low`, `minimal`/`min`, then `off`/`none`; unknown names a plugin retains
  follow in backend order) and declares the default separately: the backend's
  own default where it names one (Claude `high`, Codex, DeepSeek, Grok),
  otherwise the variant the backend listed first, so reordering never changes
  what runs. Hermes exposes none, and Claude and Pi drop names outside their
  own closed level sets before ordering.
- The model list's level strip displays that catalog in reverse: the lowest
  level on the left, the strongest (`max`, `xhigh`) on the right. A name off
  the shared ladder keeps its catalog place, so Oh My Pi's `auto` sits left of
  `off`. Declared defaults and the model order are unchanged on mobile and
  desktop.
- Every plugin ranks Anthropic and OpenAI models strongest first from the model
  id through one shared rule: newest generation first, then Fable, Opus,
  Sonnet, Haiku, or Astra, Sol, Terra, Luna, the bare GPT model, then other
  suffixes such as Mini, then the fuller version. Models of other vendors keep
  the plugin's own order after them: OpenCode newest release first, undated
  last, ties by name; other plugins backend order. DeepSeek model ids are opaque,
  so its models keep DeepSeek's order. The model picker never reorders models:
  it shows each plugin's declared order.
- The model picker groups available models by their reported family: each row
  shows its family under the name, and with an empty search it lists one model
  per family plus the selected model; search reaches the rest. A family's
  representative is its newest release; models without dates, or with the same
  date, go to the one listed first. Codex reports the family from the model id's
  suffix in display case (`gpt-5.6-sol` is `Sol`, `gpt-5.6-codex-mini` is
  `Codex Mini`); a bare id (`gpt-5.5`) or one it cannot parse (`gpt-default`)
  is its own family with no subtitle. So Codex's picker shows the newest model
  of each family, not the oldest.
- A provider with no available declared default starts on its newest dated
  model; in an undated catalog that is the first-listed model (plugins list
  strongest and newest first), never the alphabetically first id. A declared
  default or a remembered pick still wins.
- One rule decides what a selection reconciles to, on every surface. A model the
  backend reports unavailable is treated as absent everywhere: it is neither
  selectable nor a source of variants, whether the screen is New Session or a
  live session, and an agent's declared model is validated against the catalog
  before it is adopted. Hidden agents and sub-agents are never picker entries, a
  withdrawn agent falls back to the first selectable one, and the variant list a
  screen shows always belongs to the model it currently has selected.
- One order decides the model, everywhere. What the caller asked for wins when
  the catalog still offers it: the agent just picked declares one, the bridge
  reported a remembered default, or the selection is simply being revalidated.
  Only when nothing asked for survives does retention apply, and it is what
  keeps a live session usable — the session's own transcript model, or the model
  already on screen, adopted even though the catalog does not list it. Failing
  both, the resolved agent's declared model is used, then the catalog's default.
- Retention is therefore a fallback, never an override: switching to an agent
  that declares an available model does change the model, and an agent declaring
  none leaves the current one alone. A refresh takes no retention at all, since
  adopting the catalog it just fetched is the reason it ran; there a replacement
  agent's declared model outranks the departed agent's.
- After a new session and its first prompt or command are accepted, the bridge
  remembers the complete agent, model, and effort selection per plugin. The next
  New Session screen uses it as the prefill across projects for that plugin after
  validating every value against the current catalog; removed values fall back to
  current plugin defaults. A failed creation never replaces the remembered
  selection. Preference read/write failures stay observable locally but never hide
  usable options or turn an already-created session into a retryable failure.
- The New Session harness pill shows the picked harness's mark, its name and a
  down chevron in one row on phone and desktop, and opens its harness menu
  beside the pill, above or below it, toward the side with more room. The menu's
  title, "HARNESSES", is in spaced capitals like every menu and picker section
  heading, with the harness settings button beside it.
- A harness the user picks on the New Session screen carries over when the
  project changes before the session is created, on the same bridge and while
  that harness stays routable; otherwise the saved or default harness applies.
- A harness the bridge stopped after a refused request (a gateway rejecting
  Claude Code's credentials, a login that stopped working) stays in the harness
  picker and can be picked; `GET /plugin` lists it with `failureBlock` and the
  setup's hint. It is never preselected: when the saved, last-used or
  carried-over harness is held back as the screen opens or reloads, the
  default (the preferred harness if selectable, else the first selectable one)
  is preselected instead and the saved preference stays, so the harness is
  preselected again once it runs. A held-back harness on screen, picked by the
  user or held back while shown, stays selected, including after a Check setup
  that does not clear it, a reconnect, and Retry after a failed rediscovery.
  Picked, or
  kept on screen, it shows in the composer's place the same
  notice a chat does: "`<harness>` is unavailable." (or the login title for a
  lost login), the setup's hint, "Open harness settings" and "Check setup".
  No options load and creation stays blocked. Check setup has the bridge
  inspect setup again; once that clears the block the harness is usable in
  place, its options load and the composer returns. A harness unavailable by
  inspection, such as one never installed or never logged in, stays out of the
  picker, and so does every held-back harness on a bridge without the field.
  Like the login card, the notice holds through a disconnect and comes back
  after the rediscovery; a failed rediscovery shows its Retry instead.
- Hermes Agent seeds its configured model and provider from `hermes status`,
  then discovers the available model catalog in a separate empty ACP session
  before the user creates one. The discovery process must exit before Sesori
  deletes that exact persisted Hermes session; failed cleanup fails discovery
  rather than caching a catalog that left a known artifact. Reuse is
  process-scoped, explicit refresh creates a fresh probe, and a failed first
  probe retains the configured-model fallback. Picker IDs remain the exact
  Hermes values accepted by `session/set_model`, including named custom
  providers, and a selected model is applied before the turn. Hermes also
  advertises image prompt capability so inline attachments are accepted.
- DeepSeek exposes one primary agent plus provider-grouped models, exact
  reasoning variants, and commands from `deepseek/catalog`. Model identifiers
  remain opaque even when upstream provider/model names contain slashes or
  Unicode. Sound providers survive bounded peer failures as a partial result;
  total provider failure is explicit so bridge-owned cache retention applies.
  The plugin writes `deepseek.model` and then `deepseek.reasoning_effort`
  before prompt dispatch, fails closed on either rejection, and records the
  selected identity only after every requested write succeeds. The session
  header resolves that opaque identity through the loaded provider catalog and
  shows the model name when available. Catalog reads use the connected adapter
  without creating a session or model request; selection is session-local and
  never writes normal `DSH_HOME` settings. The default native catalog includes
  DeepSeek V4.1 Flash (`deepseek-flash`) with image input and reasoning controls.
  Refresh rereads the installed harness's configured catalog, not a live provider
  model endpoint; discovering models added by a newer harness requires updating
  the runtime. Explicit user model configuration remains authoritative.
- Grok exposes one primary agent and one provider group from initialize-owned
  model state. Model IDs and canonical reasoning-effort values remain exact and
  opaque; declared defaults stay distinct from the current selection. Explicit
  refresh uses an initialize-only process, creates no session, and replaces the
  last-good catalog only after a complete valid result. Malformed individual
  models or efforts are filtered without inventing values. Before creation or a
  turn, the complete model/effort tuple is validated against the current catalog
  and applied through Grok's plugin-local `session/set_model` extension; a failed
  write preserves the prior tracked selection and dispatches no prompt. An
  effort-only load waits for the session's exact loaded model before validation.
- Antigravity exposes one primary agent and discovers selectable models before the first chat through one retained,
  hidden, no-prompt native session at `GEMINI_HOME/antigravity-acp/conversations`. Missing-cache reads and refreshes
  coalesce; reuse is inert, refresh resumes the reserved ID, and a restart recovers the first sorted matching ID through
  standard `session/list`, creating only when none exists. List, project, import and metadata recovery hide every session
  in the reserved cwd. Failures create no replacement after a known ID and retain the last-good catalog. Exact paired
  High/Medium/Low ID and label suffixes become variants; ambiguous entries remain raw. Standard ACP configuration gets
  the exact native ID, then mode `default`; tracked live/replay selection uses normalized model plus variant. Connection
  reset clears catalog and attribution state and fences late discovery results while retaining the reserved ID hint.
- GitHub Copilot discovers model, mode, model-specific reasoning, and slash-command
  options through a bounded isolated ACP session while retaining the user's normal
  Copilot configuration for login, settings, and BYOK. The probe closes its own
  session and process. Equivalent probes coalesce, probes for different selected
  models serialize, and only the selected model's returned reasoning catalog can
  validate a turn. A stale model, mode, or reasoning value fails before prompt
  acceptance, invalidates that selection, and refreshes without inventing an
  option Copilot did not advertise. A catalog with no mode remains usable.
- A create with a command whose options the harness refuses as stale deletes
  the session it just made, logging its id, before answering with the same
  stale-options rejection. The deletion event removes the row from session
  lists, so no empty session sits beside the corrected retry. This applies to a
  scheduled run's first session too.
- Read intents stay distinct: a normal load may serve a valid cache or discover,
  a cache-only read never discovers and reports cache-unavailable, and an
  explicit refresh forces fresh discovery.
- A normal load reports whether the cache it served has aged past the bridge's
  ten-minute freshness window or was captured before the current bridge process started
  (so an upgraded bridge fills in catalog fields an older build did not map,
  such as fast mode), and the client then refreshes it in the background: the
  options stay on screen and usable, with no loading state, and simply change if
  the backend's answer did. The failure fallback never reports staleness, so a
  failed refresh is not retried at once. Both the New Session screen and a live
  session honor that report; a live session has no refresh control of its own.
- Every committed snapshot announces itself to clients as `session.options_updated`,
  naming the plugin and, for a project-scoped catalog, the project. A plugin-scoped
  catalog names no project because every project shares it. A live session showing
  that plugin re-reads the cache without discovering, and re-validates its selected
  agent, model, and variant against the result, so a withdrawn value is corrected
  before the next send rather than by its rejection. Overlapping re-reads keep the
  newest answer regardless of completion order.
- One background refresh runs per selection, and an explicit refresh joins it
  rather than discovering twice. It joins only a refresh that can still deliver:
  one belonging to a superseded selection, or to options the user has since
  edited, is left behind and the press starts its own.
- A choice made while a background refresh runs outranks it. The refresh was
  resolved against the agent, model, variant, and staged command as they stood
  when it started, so it is dropped rather than reverting the user.
- New Session never waits on options. The composer stays typeable throughout, and a
  session can be created before options arrive: agent, model, and variant are then
  omitted and the harness uses its defaults. Creation still waits for a verified
  bridge, a routable harness, and the project's worktree check.
- The page never describes where options came from. The composer appears at its
  final layout in one step: every part still loading shimmers at its final size
  from the first frame, with no delay, and its value then fills in where it is, so
  neither the heading nor the composer moves as the bridge answers. The agent and
  model pills shimmer until options arrive, and the harness pill until discovery
  answers; its width then eases over about 200 ms to the chosen harness's, so the
  centred project pill glides to its new place. When discovery fails or finds no harness, the harness pill's room
  leaves at once; the project pill paints from where it was and slides across over about 200 ms to rest exactly
  centred, on one line or wrapped (`new_session_screen_test`), moving with the heading as the page re-centres.
  When Retry brings the harness pill's room back, the project pill slides back to its loading place the same way.
  Reduced motion places it at once both ways. The attach button holds its place, inert, until the harness says
  whether it takes images; only a harness that does not take images folds it away. The
  "New worktree" row shimmers in the room the last project left it while a folder
  project is checked; a page's first composer gives a folder that room. "No project"
  never has the row: it gets no room on a first composer, and room the last project
  left it folds from the next frame without waiting for the check. When the answer
  adds or removes the row, it opens or folds as it fades over about 200 ms, so the
  composer glides instead of jumping. When the bridge answers that it runs no harness, the composer and the gap
  above it fold away in that motion as the no-harness notice opens in the options' place, and open again when a
  harness returns, so the heading barely moves. That answer stands through a disconnect and the rediscovery after
  it: the notice holds still, the composer stays folded, and neither Retry nor the harness pill's shimmer appears
  until discovery answers otherwise, a harness (on that computer or another) opening the composer and a failed
  rediscovery showing its error and Retry. With a harness and its options on screen, a disconnect and the
  rediscovery after it likewise hold the option pills and the "New worktree" toggle still: neither Retry nor a
  shimmer replaces them, and the project recheck keeps the toggle in place. Until the rediscovery verifies the
  bridge, the pills and the harness menu take no pick and Send waits; the pills then change only if its answer
  does, and a failed rediscovery shows its error and Retry. A login card holds still the same way through a
  disconnect, the rediscovery and the options load after it, with no popup saying the harness logged out; it gives
  way only to the answer, the options once the harness has logged in or a failed rediscovery's error and Retry.
  The login card's "Check setup" has the bridge inspect the harness setup again, as a chat's Check setup and
  harness settings' do, so a login made in a terminal is noticed, then loads the options. Pressed before the
  bridge is verified again it rediscovers instead of loading options from it; pressed while the reconnect still
  rechecks the project, it loads the options at once. Pills still loading when the
  connection drops keep their shimmer, with no Retry, until the reconnect's answer, and the "project cannot be
  checked" card holds still, with creation blocked, until the bridge answers its "Recheck". On either card a
  press starts one check; if that check has not finished about 300 ms after the press, the same button's label
  cross-fades into a spinner in its own room (reduced motion keeps the fades), so nothing moves, and the button
  takes no press, reading to screen readers as disabled, until the answer, whichever it is, and a card the answer
  clears fades out with the spinner still standing, never showing its label again; a faster answer never shows
  the spinner. When options cannot
  be loaded, one "Retry loading models" button stands in the pills' place; a bridge that can load options only by
  starting the harness offers "Load models" there instead.
  Whether a press repeats harness discovery, the project check, or the options
  themselves is decided behind it. When discovery or creation fails, the error above the composer's pills opens as
  it fades in over about 200 ms, and folds as it fades out once Retry clears it. On desktop the centred heading and
  pills glide, by under 1.5 px a frame, with the project pill riding under the heading
  (`desktop_new_session_screen_test`); on the phone the pills hold their place as the composer's top edge rises
  (`new_session_screen_test`). Another error while one shows replaces the words in place without fading, its room
  easing to the new height. Reduced motion keeps the fades, and the page changes once, as the state does, with options
  and the composer's room changing in that same frame.
- The "New worktree" toggle opens with the value the last session on this device
  was started with (on when none was ever started), whatever the project or
  bridge. Only a Send where the toggle was shown updates the remembered value.
- Concurrent requests coalesce; an incomplete observation never replaces a
  complete cached one, and a moved project invalidates its entries. Completeness
  decides replacement only at capture time; the stored row holds just the
  catalog payload and its revision, so a payload that no longer decodes is
  discarded by revision and rediscovered instead of blocking discovery.
  Rejected-selection invalidation keeps its epoch checks before serving or
  committing, so a retained snapshot invalidated during discovery is not served
  once.
- Backend notifications use scoped event domains: Codex skill changes invalidate
  the options catalog rather than reporting project activity, while MCP startup
  changes remain MCP-tool events. A backend change that names a session refreshes
  that session's catalog; one that names none refreshes every project the plugin
  already holds a snapshot for, and never discovers for a project it does not.
  OpenCode 2's `agent.updated`, `command.updated`, `provider.updated`,
  `model.updated` and `skill.updated` refresh the same way: on a cold location OpenCode first
  answers an empty or partial catalog, then announces the loaded one, and it
  announces again after an edited `opencode.json`, agent or command file
  (credential changes too, per its source; not probed live). A provider or model added to `opencode.json` while the bridge runs
  appears the next time the picker opens. OpenCode 2.2.7 watches only a
  location's real path, so the bridge opens an OpenCode 2 project and its new
  sessions by the project's existing real path; an agent file added to a
  project opened through a symlink still appears without a restart, and the
  project keeps the path the user opened. A missing path is sent unchanged.
  Directories OpenCode reports (a session's, a loaded location's) are used as
  reported, so pending permissions and forms of a location opened through a
  symlink still show. Sessions created through the symlink before this still
  list under the project, which OpenCode keys by its id, not the directory.
- OpenCode 2 lists its skills (`GET /api/skill`) in the command picker labelled
  Skill, after the native commands; a skill named like a native command or
  `compact` is hidden and the command runs. Picking a skill and sending sends the typed text
  as the prompt with the skill attached, and the reply follows the skill's
  instructions. A skill that disappeared before sending fails with the stale
  options error instead of sending a plain prompt.
- A plugin may declare start warm-up work that makes later requests faster.
  The bridge runs it once a generation becomes routable and never waits on it,
  so a slow or failing warm-up neither delays the request that triggered the
  start nor retires a healthy generation. OpenCode warms its command catalog.
  V1's `GET /command` can block on MCP startup and has a longer read timeout;
  v2 warms the native `/api/command` catalog without a directory override.
- Failure with a valid cache still serves it; failure without one is an explicit
  error, never an empty option set. Automatic refresh never starts a stopped
  backend and no-ops for a superseded generation. A backend started only to
  discover options idles out within five minutes unless a session uses it.
- Creation resolves and validates the project handle before checking plugin
  routability, so an unknown project causes no plugin, metadata, git, or session
  persistence effect. Plugin startup, git/worktree preparation, backend creation,
  durable binding, first-input acceptance, and slash-command acceptance remain
  synchronous. Metadata starts only after those gates and does not delay the
  canonical, immediately queryable session response.
- OpenCode v2 creates standalone sessions. An explicit parent-linked creation
  request fails before mutation rather than silently creating an unrelated root.
  Existing native subagents remain discoverable and controllable. Explicit agent,
  model and variant choices are validated before prompt dispatch; omitted choices
  preserve native defaults. Agent names reaching clients are display names, with
  native identifiers resolved only inside the plugin.
- Dedicated mode creates a worktree on a detached HEAD at the latest commit of the resolved base branch; the bridge
  creates no branch. The worktree directory is a bridge-generated lowercase `color-animal` slug, created at
  `~/.sesori/worktrees/<project folder>-<8-hex path hash>/<slug>`, outside the project. History import hides sessions
  found there, and worktrees that older bridges created in `<project>/.worktrees/` stay removable. It checks
  filesystem-path occupancy across three distinct pairs, then makes bounded attempts with a secure hexadecimal suffix.
  It falls back to the project directory when the repository is absent, commitless, or creation fails, and records
  worktree, base branch, and base commit; in-place mode records none of them. The session note tells
  the agent the worktree is detached at the base branch's latest commit and asks it to create a branch for the task,
  named by the repository's own instructions, before its first commit or after the work.
- The project base branch can be read and set through `/project/base-branch`; setting rejects empty input, applies to
  later dedicated worktrees, and resolves the stable project identifier to the live directory before git runs.
- A session's reported branch is the one the bridge stored for its dedicated worktree, never the branch checked
  out now, so a new dedicated worktree, a session in the project folder and a "No project" session report none.
  No current client screen shows it; v1.9.1 apps show it on session rows.
- The session note does not appear in the user's message, live or after history load, on every harness except the
  OpenCode command gap below. The bridge
  strips it from every text part it receives, before storing or delivering it: a part that is only the note is dropped,
  and a leading command token such as `/review` or `$review` stays. Claude also strips it from the first-prompt session
  title. Known gap: an OpenCode command template expands its arguments on the server, so the note can land mid-text
  and stay visible (see `docs/HARNESS_CAPABILITIES.md`).
- A session created for the bridge's scratch project, whose id is the scratch
  root `~/.sesori/scratch`, runs in its own new folder
  `~/.sesori/scratch/<YYYY-MM-DD>-<random>`; the bridge creates the root when it
  is missing. That folder is stored as the session directory. There is no
  repository to branch from, so a dedicated-worktree request is ignored: no
  worktree, branch, or base commit is recorded, and the backend receives no
  worktree system context. The scratch project is the "No project" project
  described in `projects-and-sessions.md`.
- Base-branch refresh skips fetching when the repository has no `origin`, so
  local-only Git projects can create dedicated worktrees without a fetch warning.
  A configured origin that cannot be fetched still logs the failure and uses
  existing refs.
- The model and slash-command pickers open as popovers anchored to their
  composer button on phone and desktop, above it, inside the window edge, and
  no taller than 380 px; their rows scroll inside. Each has a search field.
  The model picker groups models under provider headings in spaced capitals (as
  every menu and picker section heading is, on phone and desktop), shows each
  provider's representative models until a search reveals the rest, and checks
  the selected model, following a selection or catalog change while open. The
  command picker shows source tags in both themes; long names and tags wrap
  within narrow layouts, descriptions and argument hints remain readable, and
  large catalogs stay lazy. Search matches names,
  descriptions, and hints, including a query entered during loading; clearing
  it restores the catalog. Selecting a row returns that exact model or command
  and closes the popover.
- On desktop the search field takes focus as the picker opens, so typing
  filters at once. Up and Down move one highlight across the options, skipping
  headings and holding at either end; the mouse moves the same highlight.
  Enter picks the highlighted option and Esc closes the picker without a
  choice. On the phone nothing is highlighted and the keyboard stays down
  until the field is tapped.
- Prompt and slash-command starts are exclusive; only user-authored text is
  user-visible, and attachments appear only where declared. The session keys on
  the stable project identifier and carries title, defaults, and worktree facts.
- Send immediately cross-fades the options into the submitted message, shown as
  the session transcript's sending bubble (text, `/command args`, and local image
  previews) at the transcript's newest-row position above the composer (live
  dictated words glide onto it first; see `voice-input.md`), while the
  unresolved URI remains `/sessions/new?project=<projectId>`. It never shows a
  spinner page. The bubble lands with room already kept below it for its status
  line, which stays empty until about two seconds in, when "Sending to
  `<harness>`…", or "Sending" with no harness name yet, fades into that room
  without moving the bubble, also under reduced motion (see `session-turns.md`).
  Only this first message of a new session keeps that room. When it is
  delivered before "Working…" shows, the room is released and the bubble
  eases down 22 pt.
  The composer stays mounted with
  its text, staged images, voice
  and focus; on a pointer surface it moves once from the centred column to the
  bottom edge at the session page's composer width (240 ms, instant under
  reduced motion) while the top bar, header, options and footer fade out, also
  under reduced motion. A
  second Send never creates a second session: it queues a follow-up below the
  first bubble, removable until it sends, carrying the options committed at the
  first Send. The pills stay visible but read-only while sending: they keep
  their size and look, open nothing, and take no taps, hover cursor, keyboard
  focus or assistive actions; text, images and commands stay live. Creation waits up to
  180 s for the bridge before reporting an uncertain failure. Back leaves
  creation running under an app-lifetime owner, so a success after leaving still
  records its outcome and clears the options chosen for it exactly as an
  in-route success does. Success replaces the route only when that launch route
  is still current and the returned session is durable. A success or failure
  landing while the composer records or transcribes voice, holds a failed
  recording awaiting Retry or Discard, is picking or pasting an image, or has a
  word still being composed by the keyboard, waits for it to settle, so the
  result reaches the draft the session screen takes over or the restored draft;
  the first message keeps sending meanwhile. The session screen that
  replaces it opens on the same bubble, in the same place and with the same
  words, including a "Sending to `<harness>`…" already showing; it never shows
  a loading status or "No messages yet" in between. The bubble stays until the
  harness's own transcript or queue shows the message, and a stop removes it.
  The follow-ups follow it in the same rows, sent in press order once the session
  exists, whether or not any screen is open, each saying "Queued" or "Sending"
  only two seconds after it was sent; a failed one offers Retry, and Remove after
  an authoritative rejection. A session screen opened from a list before the
  session's create reply, with the composer still open under it, shows each
  follow-up once and no first-message bubble, and a later reopen of the
  session shows no first-message bubble either; the composer keeps the text,
  images, files and staged command it held unsent, and if it closes without the
  user going back to it, the next new-session composer opens with them. A follow-up the bridge refused
  for stale options (a command, agent, model, variant, or fast mode it no
  longer offers) would be resent with the same options, so it offers only
  Remove, with the reason "An
  option this message uses is no longer available. Remove it and send it
  again." A Stop pressed while they wait, during
  creation, holds them until the stop is decided. An accepted Stop returns
  every one the bridge has not accepted to the composer, in order, instead of
  sending it; one still sending finishes, counting as sent if the bridge accepts
  it and coming back after the others if it fails. After an ambiguous Stop
  outcome the bridge may already hold a returned one, so sending it again can
  duplicate it. A refused Stop leaves them queued, and they still send. A
  harness block that shuts the harness down returns each one it accepted that
  the transcript has not shown yet to the composer, images included, as it does the session screen's sends, and
  each one still queued or failed too, so none sends to the blocked harness (see
  [session turns](session-turns.md)). The session screen's composer is
  there from its first frame, in the new-session composer's place, with the
  committed options (read-only), any unsent text with its caret or selection
  (including which end is active), command and images, and the keyboard up when
  the composer had focus; a message sent before the first load queues
  behind the follow-ups and sends when it lands. A failed first load keeps it
  and the follow-ups in view for Retry, and a first load that finds the harness
  blocked keeps them under its notice with their Cancel and Remove actions;
  both keep them exactly where the launch view drew them (bottom-anchored,
  clear of the device inset, within the transcript column) through Retry or
  Recheck.
  The same composer carries into the loaded session.
- Mobile and desktop compose the same new-session view while retaining
  shell-owned routing, DI, connection-banner policy, and platform capabilities.
  Mobile keeps voice capture and keyboard visibility. Desktop is explicitly
  text-first with a click-to-talk mic (see `voice-input.md`), uses its native image picker when the
  selected plugin declares attachments, and exposes the same dedicated-workspace
  option rather than substituting a desktop-only creation path.
- A creation failure on the still-current route restores the exact submitted
  text/voice spans, command intent, and memory-only attachment identities once,
  and warns that manual resend can duplicate a session because response loss
  cannot prove the bridge did not commit. It never auto-resends. Queued
  follow-ups and whatever was still in the composer are appended to that draft
  in the order typed, each after a blank line, with their images re-staged.
  Failure after leaving the route does not repopulate shared composer state;
  it removes the launch's launching row and shows an error alert, on phone and
  desktop alike, naming the project ("Couldn't create your new session in
  `<project>`", or without a project when its name was never loaded) with the
  same duplicate warning. Failures that land together, such as every creation
  in flight when the bridge drops, share one alert ("Couldn't create 2 new
  sessions in `<projects>`") rather than replacing each other. Signing
  out drops every launch and takes away a failure alert that is still showing
  or about to show, so no launching row or failure alert reaches the login
  screen or the next account. A failure on the still-current route shows no
  such alert.
- Attachment-bearing creation yields incrementally while encoding attachment
  base64, inner request JSON, and outer relay-envelope JSON/UTF-8. Maximum-size
  input preserves the exact wire payload without copying attachment buffers to
  an isolate or blocking launch rendering.
- A backend creation title may appear in the initial response; otherwise the
  title stays missing until generated metadata succeeds. Generated title is a
  conditional bridge-owned update delivered through the existing
  `session.updated` event. User rename or deletion wins, and plugin rename
  failure does not remove the locally committed generated title.
- Graceful shutdown fences new create routes, aborts and drains accepted metadata
  work, drains session operations and local mutations, then closes normalized
  event delivery and its remaining tails.
- Hermes discovers its model catalog through a disposable ACP session and settles
  that process before deleting any persisted discovery row. An empty session may
  never be persisted: the CLI's exact not-found response for that session completes
  cleanup with a local diagnostic. Other CLI/database errors retain both output
  streams and follow the existing failed-discovery/fallback policy rather than
  being misclassified as harmless absence.
- OMP discovers modes, commands, every advertised provider/model, and model-specific
  thinking levels in a project-scoped scratch session. Large catalogs from multiple
  logged-in providers remain complete so they can replace an older complete cache.
  Model values remain exact even when the model ID contains slashes, and the configured
  pre-sweep model remains the default. A rejected or partially applied selection fails
  before prompting. Finding no usable model returns project-scoped authentication-required
  state with local login guidance; it does not mark the whole OMP runtime unauthenticated.
  A project folder deleted after its sessions ran falls back to the bridge launch
  directory's options, so an old session there still opens and reloads. Those options
  can omit the project's own commands. Only a missing folder falls back: an existing
  folder whose probe fails still reports the failure. The bridge caches the fallback
  under the deleted project, so a folder recreated at the same path shows the launch
  directory's options until an options refresh. Failure signal: reloading such a
  session shows the full error screen.
- Pi likewise discovers every advertised model and its available thinking levels within
  the existing total probe deadline, so catalog size alone never makes a healthy refresh
  partial or leaves an older complete cache in place. A missing model catalog returns the
  same scoped authentication-required state rather than an empty successful snapshot or
  a global runtime failure. Its bounded action directs the user to Pi's local `/login`;
  provider diagnostics and local paths never enter that guidance.
- A Pi turn rejected with Pi's logged-out text ("No API key found for the selected
  model.") fails with the login toast, and Pi then reports authentication required with the
  same `/login` action. Any other prompt rejection stays an ordinary turn failure. Failure
  signal: a logged-out turn shows only "Pi could not run this turn." and setup stays ready.
- Pi startup extension dialogs use the existing RPC question/reply path before
  native RPC begins reading stdin and before initial session history completes.
  Catalog probes cancel those dialogs without
  granting MCP access; new, resumed, and forked sessions retain their normal
  extension dialogs. Buffered commands and partial UTF-8 input reach native RPC
  in their original order after startup, and subsequent dialogs use native Pi.
  Installed extensions, credentials, and MCP approval settings remain intact.
- Authentication-required discovery preserves any last-good durable options without
  reporting them as a successful refresh. `/session/options` carries the condition as a
  typed response. New Session replaces the composer with a login card
  titled from the selected plugin's display name, carrying the plugin's guidance, "Open
  harness settings", and "Check setup", and creation is blocked. The login card or the "project cannot be
  checked" card and the composer trade places in a 200 ms cross-fade, either way, while their shared room
  eases between their heights, so the phone's options and the desktop's centred heading glide; reduced
  motion swaps them at once, and the composer keeps its draft behind a card. A warning popup adds the same
  guidance only when the login requirement is newly discovered, after the page already had
  usable options for that harness; a requirement known on arrival shows only the card. A session-detail stale-option recovery also shows the bounded
  guidance and parks the prompt instead of retrying with unavailable options.

### Fast mode

- A model advertises fast mode through `ProviderModel.fastMode`. The composer
  shows the ⚡ pill next to the model and effort control, in New Session and in
  session detail, only when that support is available or unavailable. On a
  touch composer with the orbits picker (below), the chip's bolt and the
  picker's toggle take the pill's place with the same rules. An absent or
  unknown value (older bridge, harness without fast mode, a model without it)
  shows no pill.
- Available: the pill's bolt is yellow while on, in both themes, and neutral
  while off. Prompts,
  slash commands, and session creation carry the choice as `fastMode`; a model
  without available fast mode always sends `fastMode: false`, whatever was chosen.
- Unavailable: the pill is dimmed. A tap changes nothing and shows the standard
  error popup with the closed reason (extra usage turned off, not on the plan,
  turned off by the organization, or unknown).
- Switching speed drops the backend's prompt cache. When the session has
  history and the model was last active less than the model's cache lifetime
  ago (Codex 30 minutes; Claude 60 minutes on a subscription login, 5 minutes
  on API-key, Bedrock, or Vertex routes, and 60 minutes when the handshake
  reports no route), a confirmation explains the full
  re-read, and in both directions; turning fast mode on also mentions the extra
  usage. A session without history, or one whose cache has expired, switches
  at once. Last activity is the newest assistant message's completion time
  (its start time while it streams), else the session's last update.
- The choice is part of the session's prompt defaults. Reopening the session,
  or a `session.prompt_defaults_changed` event from another surface, restores
  it. New Session remembers the last choice per plugin like the
  variant, and seeds it from the plugin's last-used prompt defaults.
- Codex sends the choice as the `priority` service tier (`default` when off) on
  every turn, and on `thread/start` for a session created fast. Claude applies
  it through the `apply_flag_settings` control request before a turn whose
  choice differs from the resident process; the catalog probe opts in first so
  the account's real availability reason is reported. See
  `docs/HARNESS_CAPABILITIES.md` for the harness details.
- Coverage: the toggle calculator's visibility, forced-off, and confirmation
  matrix (including the exact cache-lifetime boundary) and the cubits' send and
  reconciliation paths run as unit tests. The pill's hidden, dimmed, and on
  states and its popup and confirmation dispatch run as widget tests. Release
  coverage (L3) toggles fast mode on a live Codex and Claude session with a
  warm and a cold cache and reopens the session to confirm the choice persists.

### Model and effort control, model list and orbits picker

- Every harness shows the model and its effort as one control that picks both,
  in New Session, session detail and the run-detail pills: the chip below on
  the touch composer, and under a pointer (desktop, and an iPad driven by a
  pointer) one pill reading the same `Model · Level` that hugs its label. A
  model without effort shows only its name. On an orbit-eligible touch
  composer the chip opens the orbits picker; otherwise, and always under a
  pointer, it opens the model list (a popover beside it on a pointer).
- The model list stays a plain list; only the selected row grows a segmented
  strip of that model's levels under its name, exactly the levels the harness
  reports, lowest on the left (3 to 7 levels, Pi's `Off`, an on/off thinking
  pair, Oh My Pi's `Auto` first). A selected model without effort shows a
  quiet "No effort setting" instead. Tapping another row selects that model
  with the switch rule (the current level when the model offers it, else its
  fallbacks), keeps the list open, and moves the strip to it: the old strip
  folds while the new one unfolds, in about 0.25 s, and the list does not
  scroll. Tapping the selected row closes the list with no change. Tapping a
  level commits that model and level in one change and closes the list.
  Reduced motion moves the strip at once. Each segment is a labelled button
  ("High effort") and the selected one reads as selected.
- Eligibility is decided from the catalog alone, never from the harness name:
  exactly one provider has available models, every effort it reports (ignoring
  `none`) is an exact level of the ladder `off, minimal, low, medium, high,
  xhigh, max, ultra`, at least one model reports a level, and a model is
  selected. `off` (Pi's thinking off) is the weakest level. One effort name
  off the ladder (`mid`, `highest`, Oh My Pi's `auto`) makes the whole
  catalog ineligible: the orbits draw no ray for it, and "All N models" does
  not show in a small catalog. See `docs/HARNESS_CAPABILITIES.md` for which
  harnesses qualify today.
- On the touch composer (phone and touch iPad, in New Session and session
  detail) the chip leads the row, and the agent pill and the trailing status
  chips (such as YOLO) sit at its end. In session detail, while agents have set
  wake-ups, an alarm chip joins after them (see [Sesori MCP](sesori-mcp.md)); watched PRs show in the session
  header instead (see [pull request monitor](pull-request-monitor.md)). An eligible catalog folds the ⚡ pill
  into the chip's bolt; an ineligible one keeps the ⚡ pill beside the chip.
  The run-detail pills of sub-agent and archived sessions show the same chip,
  read-only.
- The chip is the same pill as the agent pill: height, surface, border,
  shadow, font and selector caret. It hugs its text: the model name in full
  ink, then `· <Level>` in the tertiary colour (`Opus 5.5 · High`, `· Off`),
  or the name alone for a model without levels. Fast mode adds a small bolt
  after the level, or after the name when the model has no levels. When large
  text leaves too little room, the level takes at most half the space and the
  name the rest; the name keeps its end behind a leading ellipsis like the
  pills' labels, the level is cut at its end, and nothing overflows. A
  model, level or speed change cross-fades the text and eases the pill to its
  new width; nothing snaps. Its text follows the system text size settings.
- The chip is one control: a keyboard focuses it with Tab and shows the focus
  ring, and Enter or Space opens the picker; a screen reader reads it as a
  button naming the model and level. Pressing the chip or the orbits picker
  leaves an open soft keyboard up, so the composer stays under the finger; a
  chip that opens the model list dismisses it, as "All N models" does.
- Read-only states keep the chip, as they keep the pills: while a new session
  is sending and during the launch hand-off to the session screen, the same
  chip stays in the same place with the committed choice, its caret faded out
  but its room kept, and it takes no taps, focus or keyboard activation. Nothing swaps between chip and pills or
  shifts as the composer turns live again.
- The orbits picker opens over a near-opaque scrim from the chip, so the
  transcript and composer behind it read as background, its rings centred on the
  chip's leading end: one ring per ring model, outermost first in catalog order, with
  the name along the arc, and one ray per ladder level any ring offers. Effort
  rises upwards: the strongest level sits right after the model name near the
  vertical and the weakest at the far end near the horizontal, so up and out
  (the strongest model is outermost) both mean more. Five levels fan from 10°
  to 82°, about 47 pt apart on the innermost ring; fewer keep that fan, more
  lift the strongest a degree each. The level words sit on the rays past the
  outermost ring. The current choice is an ink ring with an ink centre dot,
  like a selected radio button, in a thin gap of the background; a trail runs
  along its ring from the weakest level up to it, and every level dot the
  trail passes is a solid dot (white in dark mode, ink in light mode). Every other dot is the same hollow dot. The Fast toggle fills with
  ink while on. In dark mode the hollow dots and the
  "All N models" pill are tinted beads a little lighter than the track, with
  a lighter edge, and the level words are brighter; light mode keeps white
  dots. Up to eight levels (`OFF` to `ULTRA`) fit a ring without overlapping
  patches. Entry is a ripple of about 0.34 s from the
  chip with no overshoot; under reduced motion it is a plain fade. On a
  small overlay (narrow or landscape phone) the rings shrink to fit.
- The rings are the latest model of each family, up to four: families in order
  of first appearance in the catalog, each represented by the same model the
  model picker shows for it. When the selected model is not among them, it is
  added when there are fewer than four, otherwise it takes the fourth's place;
  the rings still sit in catalog order. A catalog without families (an older
  bridge, Claude Code today) gets its first four models this way.
- Press, slide and release: the picker opens as the finger lands on the chip,
  with a light haptic, and the same finger slides into the rings. While the
  finger is down, the picker draws what lifting it there would pick exactly
  as the selected state: the marker on the dot under the finger, its ring's
  trail and solid trail dots, its name in bold, and the committed choice as
  ordinary dots. A ring's name previews the model at the current level when
  it offers it, otherwise with no level marked; a model without levels
  previews its single dot. Off every target (and the "All N models" pill)
  the committed choice shows again. Each change cross-fades in about 0.12 s
  and nothing moves under the finger. The dot under the finger also names its
  level (`HIGH`, `OFF`) in a small ink pill just above it, which follows the
  finger from dot to dot and shows nothing over a name or with no finger
  down. Entering a new dot's patch plays a selection haptic; a
  patch already under the finger when the picker opens does not add a second
  one. Releasing on a level dot picks that model and level together in one
  change, with a light haptic; releasing on a ring's
  name picks the model with the model picker's switch rule (the current level
  when the model offers it, else its fallbacks), with the same light haptic;
  releasing anywhere else closes the picker with no change and no haptic. A
  second finger is ignored. A name is picked across its ring from just past
  the vertical to just before the strongest dot, and also along its drawn
  letters inside the ring (at least about 44 pt, even for a short name); the
  dots under the letters keep the band from just inside the ring line
  outwards.
- Tap: a tap on the chip opens the picker and leaves it open, and a tap on a dot
  or name then picks as a release would, with the same light haptic; a tap on
  empty space closes it.
  Opening by keyboard or by a screen reader's tap plays the same light haptic.
  A
  model without levels has one dot at the ring's end and is picked from
  anywhere on its ring.
- The fast toggle in the picker's bottom-right
  corner shows when the current model or any ring model has fast mode. It
  answers only a press that starts on it, so a slide ending there changes
  nothing, and it uses the ⚡ pill's flow: apply, the unavailable reason, or the
  cache-reset confirmation. When the current model has no fast mode, a tap says
  so ("`<model>` has no fast mode.") instead of doing nothing.
- "All N models" shows only when the catalog has more available models than
  rings. It closes the orbits and opens the model list anchored at the chip,
  dismissing the soft keyboard first. Opened from there, the list lists every
  available model rather than one per family, and its strip sets the effort
  too; search still filters it. The list the chip opens directly keeps one
  model per family, plus the selected model when it is not that family's
  representative, until a search.
- Each dot, name, the "All N models" pill and the fast toggle is a labelled
  button for screen readers; the OFF dot reads "`<model>`, effort off".
- A level picked in New Session, from the orbits or the strip, is remembered,
  so a later model switch keeps it when the new model offers it.
- Coverage: eligibility, ring selection, the current-model swap, the no-family
  fallback and the single-change selection run as unit tests. Geometry and hit
  testing, the chip on touch versus pointer and ineligible catalogs, the locked
  chip, press-slide-release, release outside, tap then tap, a name pick, a ring
  without levels, the "All N models" hand-off, the fast toggle, semantics and
  the chip's text and bolt, the hidden read-only caret, the width easing, the OFF level, an eight-level ring's patches, the full
  list behind "All N models", a level picked there, and the dark palette run as widget tests. The strip's
  levels and order (every-level catalogs, `Off`, `Auto`), its move between rows, a level committing both
  and closing, a no-effort model, the combined control on an ineligible catalog and under a pointer, and the
  read-only control run as widget tests too. Release coverage (L3) drives the chip on a headless iOS
  simulator.

## Regression Levels

| Level | Additional coverage |
|---|---|
| L1 Smoke | Headless bridge, representative plugin: a session is created with a first prompt and has attribution and a working directory. |
| L2 Routine | Headless bridge, representative plugin: options return agents, models, commands, and the last successful plugin-scoped creation selection; explicit refresh forces discovery; cache-only reports unavailable without discovering; a cache past the freshness window or captured before the bridge process started is served at once and reported stale; a committed snapshot emits `session.options_updated` with the right project scope while an uncommitted refresh emits nothing; a session-less backend catalog change refreshes only the plugin's already-cached projects; dedicated mode produces a lowercase `color-animal` worktree on a detached HEAD at the base tip, no branch, and a baseline; a gated metadata request does not gate a queryable create response. Hermes discovery accepts only the exact absent scratch ID after process exit; real deletion/database errors remain visible. Pi startup dialog fixtures: answer questions before initial history, cancel catalog-probe dialogs without granting access, and preserve queued commands and partial UTF-8 bytes when native RPC takes over. Codex models report their family from the model id. |
| L3 Release | Client end to end (phone), plus desktop automated/routing coverage, every supporting production plugin: Send immediately renders the submitted message as a sending bubble at the unresolved route above the same live composer (on desktop moved to the bottom edge), a second Send queues a follow-up below it instead of a second session, waits up to 180 s for a cold create, and replaces with the durable session with the composer and every bubble in place; a success or failure landing mid-recording, during an image pick or paste, or mid-word on an Android keyboard waits for it to settle, and the session screen's draft or the restored draft then holds the result with the caret where it was; the option pills keep their size while read-only; follow-ups send in press order after the first message; a Stop pressed while they still wait, during creation, returns them to the composer in order with none sent after it, and a refused Stop lets them send; a message sent from the session screen before its first load sends after them, or stays in view for Retry when that load fails, or under the blocked notice with Cancel and Remove when that load finds the harness blocked; Back leaves creation running; each declared option scope is honored and usable; chosen agent, model, and variant apply; slash-command start dispatches without rendering bridge context; generated title arrives through `session.updated`; a stale-reported cache refreshes in the background with no loading state; the composer is typeable and Send works before options arrive; switching project while composing keeps the text, images, staged command and picks in the same composer, refreshes the pills in place, falls back for a pick the project lacks and restores it on switching back, ignores the old project's late answers, waits for the new options before Send, and starts the session in the project shown; loading keeps the layout with shimmering pills and a failure shows one retry; a connection blip holds the no-harness notice, the loaded or loading option pills, the login card and the "project cannot be checked" card still until the bridge answers, with picks and Send waiting for it, and Recheck pressed meanwhile counts; a Recheck on either card that waits on a slow bridge turns into a spinner in place after about 300 ms and back on its answer; a New Session options refresh (background, Retry, Load, or Recheck) updates an already-open session's commands, agents, and models for the same plugin and project without reopening it; pickers, plugin chooser, detail loading, and no-harness states render; the project picker opens as a phone sheet with the keyboard down until its search is tapped, then searches over the keyboard, and as an iPad and desktop popover, and its "Open folder…" adds a folder and switches the page to it; a sub-agent's page and an archived session show only the run details their harness knows, as read-only pills. Scoped authentication-required discovery replaces the composer with the login card, and a successful Recheck brings it back, each in a cross-fade with no jump around it, keeps Recheck available, blocks Create, and presents only plugin-owned bounded guidance without globally blocking the harness. Mobile retains hold-to-talk voice capture; desktop remains text-first with a click-to-talk mic and its native attachment picker used only where declared. Copilot uses only the model, mode, model-specific reasoning, and command values advertised to the entitled account, including a healthy no-mode catalog. Grok shows its current default, sends exact advertised model/effort values, rejects a stale tuple, refreshes, and preserves the last successful plugin-scoped choice. On a bridge with "No project", both pickers offer it only in their footer and pick it, the home defaults to it after a filter and before the newest session's project, and a desktop bridge with only "No project" shows the composer in it; a bridge without it shows neither. A project picked in the composer, or a session started in one, is not where the next New session opens: after Back and after a relaunch it opens in the default again. On an orbit-eligible catalog (at least Claude Code and Codex) the phone composer shows the model and effort chip in New Session and session detail: one press-slide-release picks a model and level that the next prompt carries, tap then tap picks too, a release outside changes nothing, the picker's fast toggle confirms a warm-cache switch, and "All N models" opens the model list, where a level sets the effort too; the chip stays in place, locked, while sending and through the launch hand-off; Codex's rings and model list show the newest model of each family; an ineligible harness (Oh My Pi, Hermes) shows the same chip, which opens the model list, and a level on its strip is what the next prompt runs. |
| L4 Extended | Client end to end and live plugin, every supporting production plugin: definitive rejection and response-loss/timeout restore the exact in-route draft with duplicate-risk warning, with queued follow-ups and unsent composer content appended in typed order, reconnect/options refresh cannot erase it, and background failure does not restore an abandoned draft; occupied worktree paths are skipped and path exhaustion uses a suffix; a dedicated worktree starts on a detached HEAD at the base tip with no branch created; non-git, empty-repository, worktree-failure, metadata-failure, plugin-title-rename-failure, persistence failure, and shutdown cases retain a usable session; user rename/deletion wins over late title; failure with a retained cache still serves options while failure without one errors; concurrent requests coalesce; automatic refresh does not start a stopped plugin; a moved project invalidates its options. |
| L5 Full | Client end to end, every supporting production plugin: cache expiry and an undecodable entry recover without wrong options; creation is refused for a non-routable plugin and an unknown project; attachment creation works only where declared; unattributed payloads resolve to the historical identity. |

## Exploration Guidance

Vary plugin choice, warm cache versus fresh discovery, dedicated versus in-place
mode, prompt versus command start, default versus explicit options, and fresh,
collision-prone, or non-git projects. Also vary fast, slow, failed, and
shutdown-aborted metadata, plus user rename/deletion while title generation is
in flight. For dedicated sessions, vary an occupied worktree path and confirm the agent creates its own branch from
the detached HEAD.
For launch behavior, vary in-route versus background completion, success versus
definitive rejection versus response loss, navigation before completion, and
reconnect or option refresh while restoration is pending. For Antigravity, vary cold discovery versus reuse, concurrent reads, reserved-session
restart recovery, explicit refresh, account default versus normalized High/Medium/Low selection, malformed catalog
retention, cold reset/residency, and a stale model or mismatched variant rejected before dispatch. For Copilot, vary the
account's default and explicit model/mode/reasoning choices, a model change whose
reasoning catalog differs, no advertised mode, an exact slash command, stale
selection rejection, and authentication failure during discovery. For Grok,
vary default and explicit model/effort tuples, model-only and effort-only
changes, changing catalogs, malformed optional entries, stale rejection,
refresh failure with a last-good catalog, and headless-auth discovery failure.
For the model list's level strip, vary 3 to 7 levels, Pi's `Off`, an on/off
thinking pair, Oh My Pi's `Auto`, a model without effort, the narrowest
phone, the largest text size and reduced motion, and tapping rows quickly in
turn near the list's ends: the strip never jumps or scrolls the list, and a
level dispatches the exact variant that was tapped.
For the model and effort chip and orbits picker, vary a catalog with fewer and more
models than rings, a selected model outside the rings, a model without levels,
mixed fast-mode support across the rings, a model name that ellipsizes, the
largest text size, reduced motion, light and dark, a landscape phone, the soft
keyboard up while pressing the chip, and a fast slide that crosses several
patches before release. Also vary a catalog that just misses eligibility (a
second provider, one off-ladder effort name, no levels at all), a Pi catalog
with one provider, whose `off` level must show as `OFF`, and an Oh My Pi
catalog, whose chip opens the model list because it offers `auto`.
For the command picker, vary light/dark mode, narrow widths, large text, long
command names, every source label, missing descriptions/hints, empty/no-match
results, and scrolling a large catalog with the keyboard open. For both
pickers on desktop, vary a trigger near the window edge, keyboard versus mouse
highlight, Enter and Esc.

For Pi, exercise select, confirm, input, and editor dialogs during startup in
new, resumed, and forked sessions. Vary answered, cancelled, timed-out, and
aborted dialogs; repeat discovery with an MCP approval still pending; send
multiple commands and a fragmented UTF-8 record before native RPC attaches.
Confirm each question appears once, replies reach the matching session, catalog
probes grant no approval, and later dialogs use native RPC. After a temporary
startup-extension file failure, retry once the filesystem is usable.

## Failure Signals

- The phone home's New session opens a project other than its default (the filtered one, else "No project" on a
  bridge that has it, else the newest session whose project is still listed),
  or, with no default, preselects a project, creates a session before one is chosen, or hides the known projects
  behind the zero-project state.
- Without a filter, the next composer opens in a project picked or started in earlier instead of "No project" on a
  bridge that has it, after Back, a return from a session (desktop home or the wide phone pane), or an app restart.
- Pi exits or hangs on an extension's startup question, a catalog refresh leaves
  newly available models missing for that reason, or an early command is lost,
  duplicated, or corrupted when native RPC starts reading input; startup
  questions cannot be answered until initial history finishes.
- Options are empty or reported successfully where authentication-required
  discovery should be explicit, a partial observation overwrites a complete
  cache, Create remains enabled, Check setup becomes unavailable, the plugin runtime
  becomes globally blocked, or Pi reports no models without local `/login` guidance.
- Options are stale where a discovery failure should be an explicit error.
- When discovery fails or finds no harness, the project pill snaps sideways, slides under reduced motion, drifts
  apart from the heading as the page re-centres, or comes to rest off centre.
- A connection blip reopens the composer folded under the no-harness notice, or brings Retry or the harness pill's
  shimmer back over it, before rediscovery answers differently; or a harness found by rediscovery, on that computer
  or another, or a failed rediscovery, leaves the notice standing.
- A connection blip swaps the loaded option pills for Retry, or shimmers them, the harness pill or the "New worktree"
  toggle, although rediscovery gives the same answer; the held pills take a pick or Send before rediscovery
  verifies the bridge; or changed options leave the old pills standing, or a failed rediscovery shows no Retry.
- A connection blip swaps the login card for Retry, the composer, the pills or their shimmer, or pops up "logged
  out", although the harness still needs a login; or a harness logged in meanwhile, or a failed rediscovery, leaves
  the card standing.
- A connection blip during an options load shows Retry before the reconnect answers; the "project cannot be
  checked" card gives way to the composer while its recheck runs; or "Check setup" pressed on the login card while
  the reconnect rechecks the project does nothing; or "Check setup" on the login card only reloads the options,
  so a login made in a terminal keeps the card up.
- "Check setup" on the login card, or "Recheck" on the "project cannot be checked" card, shows nothing while the bridge takes its time, takes
  a second press, or reads to screen readers as enabled; its spinner flashes on a fast answer, outlives the
  answer (logged in, still blocked, or failed), or moves the button or the card.
- The error above the composer appears or clears in one frame, so the desktop heading and pills jump or the
  phone's pills shift; one error replacing another flashes; or under reduced motion the error cuts instead of fading,
  or the page moves more than once for one change.
- A card and the composer trade places in one frame, so the phone's options or the desktop heading jump; the
  pills loading, typing, or pressing Check setup or Recheck fades them again; the composer loses its draft or staged images
  behind a card; or under reduced motion the swap cuts instead of fading, or its room eases.
- Hermes model discovery falls back solely because an empty, unpersisted scratch
  session cannot be deleted, deletes before the scratch process exits, or hides
  a real CLI/database failure as benign absence.
- An effort popup puts the strongest levels at the top, opens with them hidden
  below the fold, makes the lowest levels unreachable by scrolling toward the
  top, or selects a different level from the tapped row.
- Command rows overflow at larger text sizes, source tags disappear, search
  loses an early query, or the last command cannot be selected.
- A picker opens as a full-screen sheet, detaches from its button, crosses the
  window edge, or grows past its height cap; on desktop, typing does not reach
  the search, the arrows land on a heading, or Esc applies a choice.
- The project picker puts anything between its title and its search, hides
  "Open folder…" behind a search or a scroll or lists it among the projects,
  lets Enter after a search open it over a match, lists a project the search
  does not match, shows paths under names nobody shares, raises the keyboard as
  it opens under touch, leaves its search field behind the phone keyboard once
  tapped, moves its search field as the keyboard rises, moves the page's header
  behind its sheet, or leaves the page on the old project after the folder
  browser adds one.
- The filtering picker lists "All projects" among the projects, hides it
  behind a search or a scroll, leaves it out or unchecked while every project
  is shown, checks a project then, or lets Enter after a search pick it over a
  match.
- Either picker lists "No project" among the projects, leaves it out of the footer on a bridge that has it, or
  shows it on one without; a default skips "No project" for the newest session's project, or a bridge with only
  "No project" shows no composer.
- A model the backend reports unavailable is selectable or offers variants on
  one surface but not another, an agent's declared model is adopted without
  being checked against the catalog, or a screen's variant list describes a
  model it no longer has selected.
- The session screen replacing a new session's route shows a loading status or
  "No messages yet", moves or re-words the sending bubble, reverts
  "Sending to `<harness>`…" to "Sending", or shows the bubble beside the
  delivered message.
- Send disposes or empties the composer, drops its images or focus, jumps it
  instead of moving it on a pointer surface, or lets a picker change the
  options of a launch in flight. A follow-up creates a second session, sends
  out of press order or ahead of the first message, vanishes at the route
  replacement or the first load, or is lost when the first load fails or finds
  the harness blocked. A screen opened before the create reply shows an accepted
  follow-up twice, or a later reopen shows the first message as "Sending"
  again, or the composer under it loses its unsent images, files or staged
  command when it closes. The session screen opens without a composer, with default options
  instead of the
  committed ones, without the unsent text, caret or images, or moves the
  composer when the transcript loads. A picked or pasted image, or a word
  mid-composition, lands in neither composer because the route swapped while
  it was pending.
- A successful creation does not become the next per-plugin prefill (also when
  the user left the route before it finished), a failed creation replaces it, one plugin's selection leaks into another, or a removed
  saved value prevents current catalog defaults from loading.
- A cache-only read starts a backend, or automatic refresh wakes a stopped one.
- The composer or its typing is blocked while options load, sending waits for
  options, the page changes height as options arrive, a status line describes
  the options' origin, or a load failure leaves no retry.
- A known login requirement leaves the composer usable instead of the login
  card, or the popup appears for a requirement already known on arrival.
- A background refresh of a stale cache blocks the composer, shows a loading
  state, runs twice, reverts a choice made while it ran, or leaves an explicit
  refresh waiting on work that can no longer apply.
- A live session keeps serving options the bridge has already replaced, or only
  corrects them when a send is rejected. An options update for another plugin or
  another project changes a session's options, an announcement makes a client
  discover rather than read its cache, an older overlapping re-read undoes a
  newer one, or a background re-read raises a user-facing notice.
- A start warm-up delays or fails a plugin start, runs more than once per
  generation, or a slow first OpenCode command listing fails discovery and
  silently leaves the previous catalog in place.
- Recorded worktree, branch, base branch, or base commit disagrees with git.
- A dedicated workspace name comes from generated metadata, is not lowercase
  `color-animal` form, or collides with an existing path.
- A new dedicated worktree starts on a branch, or its detached HEAD is not the latest base-branch commit.
- A session reports a branch the bridge did not store for its worktree, such as the project folder's checkout.
- A base-branch change does not reach later dedicated worktrees, or git runs in a moved project's old directory.
- Bridge-owned context renders as the user's own message or command arguments.
- DeepSeek's default catalog omits V4.1 Flash after installing the target runtime,
  or selecting it sends a different upstream model ID.
- A DeepSeek catalog loses sound providers because one provider failed, parses
  an opaque model ID, exposes a catalog-resolvable opaque ID in the session
  header, dispatches before both requested config writes settle, or records a
  partially applied selection as successful.
- Antigravity creates more than one reserved discovery session during normal reuse/refresh, prompts that session,
  exposes its cwd through catalog/import/recovery, groups an unpaired or ambiguous suffix, sends a normalized ID to ACP,
  loses normalized model/variant attribution live or on replay, replaces a last-good catalog after failure, accepts an
  unknown/stale tuple, retains a catalog after connection reset, applies a mode other than `default`, or prompts after
  failed configuration.
- A Copilot catalog invents an option, validates reasoning against another model,
  overlaps unlike probes, replaces a coherent cache after authentication failure,
  or accepts a stale selection before applying every requested config value.
- A Grok catalog interprets an opaque ID, replaces its last-good state after a
  failed or malformed refresh, creates a session during refresh, conflates
  declared and current effort, validates effort against the wrong model, or
  dispatches after a stale or partially applied selection.
- Creation succeeds for a non-routable plugin or unknown project.
- Metadata completion delays the create response, creates an unqueryable session,
  overwrites a user title, resurrects a deletion, or loses the local title when
  backend rename fails.
- The sending bubble waits for network metadata, appears after a spinner or
  empty page, omits the submitted text, command or images, gives up on a healthy
  create before 180 s, changes the route before a durable
  response, lets a second Send start a second session, hijacks a later route, loses background work,
  auto-resends, or restores an incomplete/abandoned draft without the
  duplicate-risk warning.
- Desktop cannot open the typed new-session route, loses its click-to-talk mic,
  hides a supported dedicated-workspace option, or bypasses the shared creation
  view and its restoration/launch semantics.
- A sub-agent's or archived session's run-detail pills open a picker, show a caret or press feedback, name
  a placeholder agent or a guessed effort, or make the harness discover options.
- The ⚡ pill shows for a model without fast-mode support, hides for an
  unavailable one, sends `fastMode: true` for a model that cannot run it, or
  switches without confirmation while the prompt cache is warm; the choice is
  lost on reopen or not synchronized from another surface.
- Any harness shows the model and its effort as two controls, an ineligible
  catalog or the pointer layout opens the orbits, or the control swaps or
  shifts when the composer turns read-only or live during sending and the
  launch hand-off.
- The model list cannot set the effort, its strip shows a level the harness
  did not report or in another order, snaps or scrolls the list as it moves,
  closes on a tap on another model, or stays open after a level.
- A locked chip opens the picker, takes focus, or shows press feedback.
- The chip snaps to a new width or text, overflows at a large text size, or
  names a level the model does not run.
- The picker needs a second press after the chip's press, picks on a slide that
  was released outside, closes on the first tap, changes speed after a slide
  that ended on the fast toggle, or misses the haptic on entering a patch.
- A picked model and level arrive as two changes (one transient state between
  them), or the prompt runs another level than the one picked.
- The rings omit the selected model, show two models of one family, show an
  older model of a family than the model picker, or exceed four rings; "All N
  models" shows when every model has a ring, or does not open the model picker;
  the list it opens folds families, or the list the chip opens directly stops
  folding them.
- A Pi catalog with one provider loses the orbits, the chip omits `· Off`, an
  Oh My Pi catalog (it offers `auto`) opens the orbits, or dark mode
  draws the hollow dots as dark holes.
- The ripple overshoots or plays under reduced motion, or rings overflow the
  screen on a small or landscape phone.
- The weakest level sits next to the model name, the trail runs from the name
  instead of from the weakest end, the innermost ring's dots sit closer than
  about 44 pt, the strongest dot's marker cuts into a model name, or a touch
  on a model name's letters picks a level instead of the model.
- A held finger shows a pressed look that differs from the selected one, the
  committed choice stays marked while another dot is previewed, the preview
  stays after the finger leaves every target, or the level word is missing,
  hidden under the finger, or shown with no finger down.
- Codex's model picker shows the oldest model of a family by default, a bare id
  gains a family subtitle, or an undated catalog starts on the alphabetically
  first model instead of the first listed.

## Known Limitations

- Live client end-to-end coverage remains phone-only. The desktop shell can
  create through the shared view and has automated capability/routing coverage,
  but still needs a live desktop release exercise.
- Sesori does not create parent-linked OpenCode v2 sessions; the native
  `parentID` create field (2.0.23+) is unused. Forks are standalone
  sessions, not a substitute for child creation; experimental transcript import
  is not used to bypass that limitation.
- Prompt attachments are capability-gated, so absence is expected, not failure.
- Only plugins registered in the build under test count.
- Antigravity intentionally retains one Google-owned empty `.db`/`.meta` discovery artifact because the pinned runtime
  has no session deletion capability. Rare older duplicates in the reserved cwd are hidden but not cleaned up.
- Copilot's ACP catalog probe closes its scratch session, but the pinned CLI has
  no deletion method; low-impact upstream history residue can remain in the
  user's normal Copilot home.
- The model and effort chip and orbits picker are touch-only; the pointer layout keeps
  the pills. Claude Code reports no model families, so a Claude catalog with
  more than four models shows its first four, plus the selected model.
- An app from before Codex reported families still ranks undated ties by id, so
  its Codex model picker shows the oldest model of each family by default until
  the app updates; the selected and default models are unaffected.
- Grok model and reasoning discovery uses its supported CLI's legacy ACP model
  surface. Accounts and custom configurations can legitimately advertise one
  model or no reasoning variants; absence is not a failure.

## Sources

- Bridge: `bridge/app/lib/src/api/sesori_server_api.dart`,
  `bridge/app/lib/src/repositories/session_metadata_repository.dart`,
  `bridge/app/lib/src/services/` (session creation, mutation, events,
  options, worktree), the create-session, options and base-branch handlers, and their tests
- OpenCode v2: `bridge/sesori_plugin_opencode/lib/src/v2/services/opencode_v2_service.dart`,
  `bridge/sesori_plugin_opencode/lib/src/v2/repositories/v2_model_mapper.dart`,
  `bridge/sesori_plugin_opencode/test/v2/v2_service_writes_test.dart`, and
  `bridge/sesori_plugin_opencode/test/v2/v2_model_mapper_test.dart`
- OMP: `bridge/sesori_plugin_omp/lib/src/services/` and package tests
- DeepSeek: `bridge/sesori_plugin_deepseek/lib/src/repositories/` and
  `bridge/sesori_plugin_deepseek/lib/src/services/`, and package tests
- Copilot: `bridge/sesori_plugin_copilot/lib/src/services/` and
  `bridge/sesori_plugin_copilot/lib/src/repositories/`, and package tests
- Antigravity: `bridge/sesori_plugin_antigravity/lib/src/services/antigravity_session_options_service.dart`,
  its catalog tracker, protocol mapper, composed plugin and tests
- Grok: `bridge/sesori_plugin_grok/lib/src/services/`,
  `bridge/sesori_plugin_grok/lib/src/repositories/`,
  `bridge/sesori_plugin_grok/lib/src/trackers/`, and package tests
- Codex families: `bridge/sesori_plugin_interface/lib/src/models/catalog_strength_order.dart`
  (`openAiFamily`), `bridge/sesori_plugin_codex/lib/src/repositories/codex_model_repository.dart`,
  and their tests
- Contracts: `bridge/sesori_plugin_interface/lib/src/models/plugin_session_options.dart`,
  `bridge/sesori_plugin_interface/lib/src/lifecycle/bridge_plugin_descriptor.dart`,
  `bridge/sesori_plugin_interface/lib/src/lifecycle/bridge_plugin.dart`, and
  `shared/sesori_shared/lib/src/models/sesori/session_options_error_response.dart`
- Client: `client/module_core/lib/src/services/session_selection_calculator.dart`
  (the single owner of selection reconciliation),
  `client/module_core/lib/src/services/new_session_options_service.dart`,
  `client/module_core/lib/src/services/fast_mode_toggle_calculator.dart`,
  `client/module_core/lib/src/services/model_orbits_calculator.dart`,
  `client/module_core/lib/src/utils/model_filter/default_model_selector.dart`,
  `client/module_app_ui/lib/src/features/session_detail/widgets/model_effort/`,
  `client/module_app_ui/lib/src/features/session_detail/widgets/agent_model_buttons.dart`,
  `client/module_core/lib/src/services/session_detail_load_service.dart`,
  `client/module_core/lib/src/cubits/session_detail/session_detail_cubit.dart`,
  `client/module_app_ui/lib/src/features/new_session/`,
  `client/app/lib/features/new_session/new_session_screen.dart`, and
  `client/desktop/lib/features/new_session/desktop_new_session_screen.dart`
- Client tests: `client/module_app_ui/test/features/session_detail/widgets/agent_model_buttons_test.dart`,
  `client/module_app_ui/test/features/session_detail/widgets/model_effort/`,
  `client/module_core/test/services/model_orbits_calculator_test.dart`,
  `client/module_core/test/utils/model_filter/default_model_selector_test.dart`,
  `client/app/test/features/new_session/new_session_screen_test.dart`,
  `client/desktop/test/features/new_session/desktop_new_session_screen_test.dart`,
  `client/desktop/test/core/routing/desktop_router_test.dart`, and, for read-only run details,
  `client/app/test/features/session_detail/widgets/session_detail_body_test.dart`,
  `client/desktop/test/features/sessions/desktop_session_detail_screen_test.dart` and
  `client/module_core/test/cubits/session_detail/session_detail_resolvers_test.dart`
- Plans (discovery only): `.plan/completed/multi-plugin-release-prep`,
  `setup-aware-plugin-lifecycle`
