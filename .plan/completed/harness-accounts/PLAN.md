# Harness accounts: several Claude Code and Codex logins per computer

Status: drafted 2026-12-14 and architecture-reviewed (approve with changes, all applied). Q3–Q7 decided 2026-12-14;
Q2 in [QUESTIONS.md](QUESTIONS.md) is waiting on the user. The Codex path was redesigned on 2026-12-14 around one
`CODEX_HOME` per account (research report `sesori-eng-agent/codex-accounts/REPORT.md`), which replaces the internal
`chatgptAuthTokens` mode and makes Q1 moot. Code read on `sesori_apps_monorepo` origin/main
`b278ff2235`, Claude Code 2.1.346 and Codex CLI 0.177.3 (source tag `rust-v0.177.3`). Progress: [TRACKER.md](TRACKER.md).

## Goal and scope

Today each harness runs on the one login the bridge's environment sees. The bridge reads `CLAUDE_CONFIG_DIR` and
`CODEX_HOME` once per process (`claude_config_directory.dart`, `codex_rollout_api.dart:42 resolveCodexHome`) and never
per launch. The user wants extra **accounts** per harness, added in the app under Settings > Harnesses next to the
computer's own login. Each session, agent or orchestrator runs on a chosen account; the computer's own login stays the
default and keeps working unchanged.

- **Pilot: Claude Code and Codex only.** Sesori will not build this for other harnesses; several (OpenCode, Pi,
  Copilot) already handle multiple models and accounts themselves. There is no generic account framework: no
  account-provider interface and no per-harness plugin points. The design is two concrete code paths (one in
  `sesori_plugin_claude`, one in `sesori_plugin_codex`) plus the small shared storage and wire fields they need.
- **Naming:** the UI says "account", never "profile". "Profile" already means a Sesori profile (an orchestrator and its
  agents, `sesori_profiles` table), Antigravity's isolated profile, and Codex config profiles. "Account" is unused in
  the code today.

## Decisions

- **Isolation (decided by the user, 2026-12-14): an added account swaps only the login.** Settings, plugins, MCP
  servers, hooks, skills and history stay shared with the computer's default setup (`~/.claude`, `~/.codex`, or the
  `CLAUDE_CONFIG_DIR` / `CODEX_HOME` the bridge already sees). Claude gets a credentials-only per-launch override and
  no config dir. Codex gets an account home that holds only the login and links every other entry of the shared home,
  so settings, plugins, MCP servers, skills and threads stay shared. Section 1 shows both work.
- **Consequence: catalog and resume need no per-account lookup.** Transcripts and rollouts stay in the default dir, so
  `ClaudeTranscriptCatalogRepository`, `CodexCatalogRepository` and outside-session listing are unchanged. The account a
  session uses is recorded by the bridge on the session row (`sessions_table.accountId`, section 4) and handed to the
  plugin on every call that can start a process.
- **Product choices (decided by the user, 2026-12-14, [QUESTIONS.md](QUESTIONS.md)):**
  - Q3 A: the orchestrator gets its own account pick (profile setup and orchestrator settings).
  - Q4 A: removing an account falls back to the computer's login on the next turn; the remove dialog shows how many
    sessions it affects.
  - Q5 B: sessions started from the app default to the last account picked for that harness; agents use the
    computer's login unless the orchestrator names an account.
  - Q6 A: an existing session's account is fixed in phase 1; no switching. Reversed by the user decision
    2026-12-15: an agent's or the orchestrator's account can be switched from the app (`POST /agents/:id/account`).
  - Q7 B: Codex suggests the account email as the name; Claude asks the user for a name.
- **Follow-up decisions (Sesori, 2026-12-14, from the step 1 retrospective):**
  - Scheduled tasks are deferred: phase 1 scheduled runs use the computer's login, and `ScheduledTask` gets no
    `accountId` in phase 1.
  - Because of Q5 B, the bridge stores the remembered account per harness and returns it to the new-session picker;
    this is part of step 2.
  - Signing an account in again keeps its account id, so sessions assigned to it stay valid. Re-sign-in replaces only
    the stored token; it is an update of the existing account, never a remove plus add.
- **Waiting on the user:** Q2 (picker placement). The plan follows its recommendation (Q2 B) until the user answers.
  Q1 (Codex on an internal protocol mode) is moot: the per-account `CODEX_HOME` design uses only documented
  environment variables and Codex's own login and refresh. Plumbing, storage and wire shape below are decided.
- **Codex accounts are macOS and Linux only in phase 1:** account homes need symlinks, which Windows allows only with
  Developer Mode or admin rights. On Windows Codex does not declare the accounts capability.

## 1. Evidence: credentials-only override per harness

All experiments ran in an isolated HOME under `env -i` from `l3-sandbox.sh` with a throwaway keychain, using fake
credentials and a local capture server. No real sign-in happened. See [Safety note](#safety-note-from-the-research).

### Claude Code: `CLAUDE_CODE_OAUTH_TOKEN` from `claude setup-token`

- **Precedence** (docs `code.claude.com/docs/en/authentication.md`, confirmed in the sandbox): cloud provider >
  `ANTHROPIC_AUTH_TOKEN` > `ANTHROPIC_API_KEY` > `apiKeyHelper` > `CLAUDE_CODE_OAUTH_TOKEN` > stored `/login`. With a
  fake stored Max login present, a child launched with `CLAUDE_CODE_OAUTH_TOKEN` reported `authMethod:"oauth_token"`
  and sent `Authorization: Bearer <that token>` to the capture server. The stored `.credentials.json` stayed
  byte-identical and `.claude.json`'s `oauthAccount` was not overwritten. On a 401 the CLI keeps the env token
  (binary string "OAuth 401: keeping the user-supplied CLAUDE_CODE_OAUTH_TOKEN instead of adopting the stored
  credential"), so it never silently falls back to the computer's login.
- **Source of the token:** `claude setup-token` mints a one-year OAuth token (docs; CLI banner "long-lived (1-year)"),
  prints it, and saves nothing (sandbox: keychain and credentials file unchanged after reaching the URL step). Scope is
  inference only (binary string "env-var and setup-token sessions default to user:inference only").
- **Needs a terminal:** with piped stdio it prints nothing; under `script` (a pseudo-terminal) it prints an
  `https://claude.ai/oauth/authorize?...` link wrapped in ANSI/OSC-8 escapes and `Paste code here if prompted >`. The
  bridge already has `HostClaudeProcessFactory.spawnTerminal` (`claude_process_factory.dart:40`, `/usr/bin/script`,
  used by `claude mcp login --no-browser`), macOS and Linux only.
- **Rejected alternatives:** `CLAUDE_CODE_OAUTH_REFRESH_TOKEN` is consumed only by `claude auth login` and saves the
  result as the stored login (replaces the default). There is no credentials-path variable. Running our own OAuth with
  Claude's client id and refreshing short-lived tokens imitates Anthropic's client and a running child does not pick up
  a rotated env token; not used.
- **Storage per config dir (for the record):** macOS keychain, falling back to `$CLAUDE_CONFIG_DIR/.credentials.json`
  (0600); Linux and Windows use `~/.claude/.credentials.json`. Docs: a non-default `CLAUDE_CONFIG_DIR` "keys the macOS
  Keychain entry to that directory" (historically `Claude Code-credentials-<first 8 hex of sha256(dir)>`; the exact
  formula in 2.1.346 is not visible in the bytecode). Irrelevant to the chosen design, which never writes the store.
- **Limits of a token-only login:** `claude auth status` shows no email, org or plan, so the app asks the user to name
  the account. No claude.ai connectors or Remote Control (docs). `/usage` most likely fails (needs `user:profile`);
  unverified. An `apiKeyHelper` in the shared `settings.json`, or `ANTHROPIC_API_KEY` / `ANTHROPIC_AUTH_TOKEN` in the
  bridge environment, would win over the account token; on such a computer the default login is not a subscription
  login anyway, so phase 1 shows the account as unusable there (setup inspection with the token reports the auth
  method) rather than adding override machinery.

### Codex: one `CODEX_HOME` per account

Research on Codex 0.177.3 (source and sandbox, report `sesori-eng-agent/codex-accounts/REPORT.md`):

- **Login is per home.** Every login and refresh goes through `create_auth_storage(codex_home, …)`
  (`login/src/auth/storage.rs`): file mode writes `$CODEX_HOME/auth.json`, keyring mode keys the item by the home's
  real path. A login on an account home never touches the shared `auth.json`; `account/logout` there deletes only that
  home's login.
- **Everything else can be shared by symlink.** Codex writes `config.toml` through the link, appends rollouts, history
  and the session index under shared locks, and expects several processes on one home already (terminal, Desktop app
  and the bridge share `~/.codex` today). Three app-servers on three homes ran turns concurrently with clean databases.
- **Threads resume across homes,** with one catch: the shared state database stores each rollout path through the
  home that created it, so an account home must never disappear.
- **Hazards:** the SQLite databases carry a version in their names, so they are pointed at with `CODEX_SQLITE_HOME`
  instead of linked. Anything missing from the shared home when the links are made is created inside the account
  home and drifts. `thread/delete` replaces the session index by rename, turning the link into a file.
  `.credentials.json` refuses writes through a link; `secrets/` is keyed per home.
- **Sign-in:** the existing device-code flow (`codex_plugin_descriptor.dart` `_authenticate`, temporary stdio
  app-server, `account/login/start chatgptDeviceCode`) runs with `CODEX_HOME=<account home>`; `account/read` then
  returns the email used as the suggested name. No token handling or Codex client id in the bridge.
- **Accepted risks:** a future Codex version could add per-home state that should be per account (re-linking at every
  start limits this; check the home layout on each Codex upgrade); Sesori creates a few empty entries in the user's
  shared home when missing; every account shares one `installation_id`.

### Safety note from the research

During the research, a few `claude --version`, `claude auth status` and `--help` runs happened with `HOME` unset
because zsh did not word-split `$E` in `env -i $E ...`. Claude fell back to the real home directory: it may have read
the real `~/.claude` and `~/.claude.json` and probably refreshed startup metadata in `~/.claude.json`. No login,
`setup-token` or model call ran that way, and nothing inside the real directory was inspected afterwards. Later runs
used a bash wrapper and `check` was all PASS. Live tests for this plan must call `env -i $(l3-sandbox.sh env DIR) ...`
inline or through a bash script, never a zsh variable.

## 2. Current behavior (code paths)

- **Sign-in:** `InteractivePluginAuthenticationDescriptor.authenticate` (`plugin_authentication.dart:13`) is the only
  hook; operations `.deviceCode` (Codex), `.browser` (Antigravity), `.pastedCode` (Claude). Routes
  `POST/DELETE /plugin/:id/authentication`, `/authentication/code`, `/authentication/redirect`
  (`plugin_authentication_handlers.dart`), driven by `PluginLifecycleService.authenticate` (`:451`). Claude runs
  `claude auth login --claudeai` with `BROWSER=true` (`claude_authentication_repository.dart:43`); Codex the device
  flow above. No sign-out, no account identity: `ClaudeAuthStatusDto` has only `loggedIn`; Codex status is parsed text.
- **Claude launches:** every child goes through `HostClaudeProcessFactory` with `{...bridgeEnv, ...launch.environment}`.
  Sessions, resumes and rewinds build a `ClaudeLaunchSpec` in `ClaudeSessionProcessRepository._connect` (`:648`),
  reached from `ensureResident`, `resumeAt` and `_resumeWithoutTurn` (side questions and MCP `startSessionProcess`
  resume a non-resident session this way); `/compact` reuses the resident process; title
  generation is server-side. So `ClaudeLaunchSpec.environment` is the one place the credential is set, fed by every path that reaches `_connect`.
- **Codex:** one managed `codex app-server --listen ws://` per bridge (`codex_runtime_policy.dart:79,94,159`), one
  `CodexAppServerApi` client used by every thread (`startThread :134`, `resumeThread :159`, `forkThread :330`).
- **Session choices:** the bridge passes harness choices on every plugin call (`BridgePlugin.createSession :75`,
  `sendPrompt :186`; bridge side `session_repository.dart:346,830`, defaults from the row at `:2590`). Persisted on
  `sessions_table` (`pluginId`, `lastAgentModel`, `fastMode`) and `new_session_defaults_table` (per `pluginId`).
- **Agents and orchestrator:** agents come from the orchestrator's `create_agent` MCP tool (`agent_tool.dart:34`, params
  `name, role, harness, model`) → `SesoriAgentService.createAgent` → `SessionCreationService.createSesoriSession`.
  Harness changes go through `SetAgentHarnessRequest{pluginId, model}` (`POST /agents/:id/harness`). Orchestrator setup
  is `SesoriSetupRequest{profileName, pluginId}`.
- **Data:** `sesoriDataDirectory()` (`sesori_data_directory.dart:27`, `~/.local/share/sesori`); per-plugin state at
  `<installRoot>/plugins/<id>` exposed as `HostJsonStore` (plain atomic writes). Secrets use `writeRestrictedFile`
  (`data_directory_hardening.dart:44`, 0600 in a 0700 dir). Bridge settings in `~/.config/sesori/config.json` are not
  restricted and must not hold secrets.
- **Gating:** per-harness `managementCapabilities` (`plugin_management.dart:174`, checked by the app at
  `harness_settings_detail_view.dart:146`); compatibility comments per AGENTS.md.

## 3. Design (phase 1)

### Storage and ownership

- **Account list (bridge app):** new Drift table `harness_accounts {id TEXT PK (uuid), pluginId TEXT, label TEXT,
  createdAt INT}` behind `HarnessAccountDao` (`api/database`) and `HarnessAccountRepository`. Labels are not secret.
- **`HarnessAccountService` (bridge app)** owns the account routes, creates the row after a completed account sign-in,
  validates on session create and send that an `accountId` belongs to that session's `pluginId`, and on removal
  deletes the secret first (through the descriptor, below), then the row, then nulls `accountId` on sessions and
  defaults.
- **Account on sessions:** nullable `accountId` on `sessions_table` and `new_session_defaults_table`. Null means the
  computer's login; it is an honest null (absence is meaningful), so no backfill. Agents and the orchestrator are
  sessions, so their account rides on their session row.
- **Remembered account (Q5 B):** `new_session_defaults_table.accountId` holds the last account picked per harness for
  an app-started session (null = the computer's login). The bridge writes it when the app creates a session and returns
  it in the session options response (`SessionOptionsResponse.lastUsedAccountId`, beside `lastUsedPromptDefaults`),
  so the picker preselects it. Agents and the orchestrator neither read nor write it.
- **Scheduled tasks:** deferred; phase 1 scheduled runs use the computer's login.
- **Harness change of an agent** (`SesoriAgentService._moveAgent`, which creates a new session): the new session uses
  the computer's login (Q5: agents use it unless the orchestrator names an account), never the old account, since an
  account belongs to one `pluginId`.
- **Secrets (plugin-owned):** `ClaudeAccountTokenStorage` keeps one file per account in the plugin state dir.
  `HostJsonStore` gains `writeRestricted` (atomic, written through `writeRestrictedFile`, 0600 in a 0700 dir), added
  in step 4 with its first user. Claude stores the raw token. Codex keeps each account's login where Codex itself puts
  it, in the account home (`<plugin state>/accounts/<id>/home`). The bridge app never sees a secret; the plugins never
  see the label list.
- **Removal (Q4 A):** sessions on a removed account fall back to the computer's login (foreign keys with
  `ON DELETE SET NULL` null `accountId` on sessions and defaults); the remove dialog shows the affected session count,
  whose wire source comes with step 7.

### Plugin interface (narrow, concrete)

- `PluginControlCapability.accounts`, declared only by Claude (macOS and Linux) and Codex.
- **Sign-in target.** `authenticate(...)` gains `required PluginAuthenticationTarget target`, a sealed type:
  `computer()` (today's flow, unchanged) or `account(accountId)`. `PluginAuthenticationCompleted` gains an optional
  `suggestedLabel` (Codex fills it with the token's email; Claude leaves it null).
- **Descriptor-level removal.** The authentication descriptor gains `forgetAccount({accountId, store,
  stateDirectory})`, which deletes the secret and works while the harness is stopped (`stateDirectory` added in step 5
  for the Codex account home). Stopping the running processes bound to a removed account comes
  with the steps that start them (4 for Claude, 6 for Codex).
- **Account per call.** The rule: every plugin call that can make a session resident takes `required String?
  accountId`, passed from the session row. Today that is `createSession`, `sendPrompt`, `sendCommand`,
  `compactSession`, `askSideQuestion`, `SessionForkPluginApi.forkSession` (a fork inherits its parent's account),
  `SessionRewindPluginApi.rewindAndSendPrompt` and `McpManagementPluginApi.startSessionProcess`. The implementing step
  re-checks the list against this rule. Plugins without the capability ignore the value; the bridge never sends a
  non-null id to them. `getSessionOptions` stays account-free: the model catalog is read with the default login.

### Bridge sign-in flow

- `PluginLifecycleService` models the in-flight sign-in target with the same sealed type. For `account(id, label)` it
  skips the "setup must be authentication required" check (`plugin_lifecycle_service.dart:480-487`) and the
  post-sign-in setup inspection (`:671-677`); instead it requires the harness to be Ready and, on completion, calls
  `HarnessAccountService` to create the row (label from the request, else the trimmed `suggestedLabel` when it fits,
  else "Account N" one past the highest N in use). When that insert fails, the plugin forgets the login it stored.
  Removal goes through `PluginLifecycleService.removeAccount` (forget, then delete the row), which refuses (409
  `inFlight`) while that account is signing in and blocks its sign-in until the row is gone; a sign-in again that
  completes after its account was removed fails, so the plugin forgets the login.
  A re-sign-in of an existing account uses the same target with that account's id; on completion the plugin has
  replaced the token and the row stays as it is. There is still one in-flight sign-in per harness.

### Claude path

- **Sign-in:** `ClaudeAccountAuthenticationRepository` spawns `claude setup-token` through `spawnTerminal`, strips
  ANSI/OSC-8, parses the authorize URL (reusing `ClaudeLoginOutputParser`'s URL rules), writes the pasted code, and
  parses the token (`sk-ant-oat01-` prefix) from the output. It then runs `claude auth status --json` with the token in
  the environment; if the reported method is not `oauth_token` (an `apiKeyHelper`, `ANTHROPIC_API_KEY` or
  `ANTHROPIC_AUTH_TOKEN` on this computer would win), it fails with `PluginAuthenticationFailed` and a clear message
  and stores nothing. Same `.pastedCode` operation, URL and paste sheet as today. The exact token output after a real
  sign-in is unverified; step 4 parses it defensively and the owner check (section 5) confirms it.
- **Launch:** every path that spawns a session process (`ClaudeSessionProcessRepository._connect`, reached from
  `ensureResident`, `resumeAt` and `_resumeWithoutTurn`) receives the account id; it reads the token from
  `ClaudeAccountTokenStorage` and sets `ClaudeLaunchSpec.environment["CLAUDE_CODE_OAUTH_TOKEN"]`. A resident process
  remembers its account; `ensureResident` with a different account restarts it (same path as an idle respawn).
- **Removal:** the bridge deletes the token first, then calls the running plugin's optional
  `AccountProcessesPluginApi.stopAccountProcesses`, which stops every process still on that account.
- **Failure:** a 401 on an account surfaces as today's authentication-required error for that session, with a hint to
  sign that account in again (the re-sign-in route keeps the account id and replaces only its token).

### Codex path

Each account has a home at `<plugin stateDirectory>/accounts/<id>/home` (`CodexAccountHomeRepository`). Five rules,
all required:

1. **The account home is a real folder.** These entries stay per account: `auth.json`, `auth.json.lock`, `auth.lock`,
   `secrets/`, `.credentials.json`, `models_cache.json` and `cloud-config-bundle-cache.json`. Every other top-level
   entry of the shared home is symlinked in, except install and daemon state (`packages/`, `app-server-daemon/`,
   `version.json`).
2. **The SQLite databases are not linked.** Every account process starts with `CODEX_SQLITE_HOME=<shared home>` (an
   explicit `CODEX_SQLITE_HOME` in the bridge environment stays).
3. **Before each account server start and each account sign-in:** create `sessions/`, `archived_sessions/`,
   `thread-writer-locks/`, `session_index.jsonl` (and its `.lock`) and `config.toml` in the shared home when missing
   (empty), then link every shared entry that is not per account and not linked yet.
4. **An account home is never deleted.** Removing an account deletes only its `auth.json` and keeps the folder, because
   the shared database stores thread paths through it. A login kept in the keychain (`cli_auth_credentials_store =
   "keyring"`, not the default) stays there unused.
5. **Never send `thread/delete` to an account server.** Thread names, archiving and MCP sign-in go to the shared server.

- **Sign-in:** the existing `_authenticate` device-code flow with `CODEX_HOME=<account home>` and
  `CODEX_SQLITE_HOME=<shared home>`; Codex writes the login into that home. `account/read`'s email becomes
  `suggestedLabel`. Signing in again reuses the home, so the account id stays. The app shows the same device-code sheet.
- **Account servers:** `CodexAccountServerService` starts at most one plain `codex app-server` per account over
  **stdio** with the existing `CodexStdioAppServerClient`, so the child ends with the bridge and needs no port or
  ownership record. Same environment as the shared server plus the account home variables. No token login or refresh:
  Codex refreshes each account's login itself. It applies the same Sesori skill roots (`setExtraRoots`) as the shared
  server and exposes the notifications and server requests of all its servers as one stream each, which the plugin
  merges with the shared server's (request ids carry the account). Servers stop when their last thread is released,
  when the shared connection drops, and with the plugin. Forgetting an account deletes its login; a server still
  running ends when its last thread is released.
- **Routing:** `CodexAccountServerService` keeps the `threadId → accountId` map and gives the plugin a routing
  transport: a request naming a thread goes to that thread's server, everything else (and names, archiving,
  `thread/delete`, MCP sign-in) to the shared one. A thread an account server reports first (a sub-agent) lives
  there. Invariant: a thread is resident on at most one server. `CodexSessionService.useAccount` resolves the account
  from the session's binding, which changes when the user switches an agent's account and reads null once its account
  is removed (Q4 A), so the session moves to the shared server and its next turn resumes there; a sub-agent follows its
  root session. Server request ids carry the server process, and a process that exits or stops withdraws its open
  questions and approvals, so no answer reaches a restarted server.
  Threads start on their account's server. Reconnect resumes use the server the thread is on. Deleting or releasing an
  account's last thread stops its server.
- **Readers stay on the shared home:** catalog, rollout scanning, tailer, session index and config reads all resolve
  the shared home; rollouts written by account servers land in the shared `sessions/` through the link.

### Wire (shared)

- `PluginManagementCapability.accounts` and `PluginManagementMetadata.accounts: List<HarnessAccountSummary{id, label}>`
  `@Default([])`. Old bridges omit both, so the app hides all account UI.
- `POST /plugin/:id/accounts {label?}` starts an account sign-in and returns the existing
  `PluginAuthenticationChallengeResponse`; code submit, progress and cancel reuse the existing authentication routes
  and SSE event. A separate start route keeps an old bridge from ever treating an account sign-in as a computer
  sign-in.
- `POST /plugin/:id/accounts/:accountId/authentication` signs an existing account in again with the same challenge
  response. The account keeps its id and label, so sessions on it stay valid; on completion only its token is replaced.
- `DELETE /plugin/:id/accounts/:accountId`.
- `CreateSessionRequest.accountId: String?` (null = computer login). `Session.accountId: String?` so the app can show
  it. `SessionOptionsResponse.lastUsedAccountId: String?` returns the remembered pick (Q5 B); `SessionPromptDefaults`
  stays unchanged because it also describes a session's own prompt choices.
- Agents and orchestrator: the `create_agent` and `list_harnesses` MCP tools gain an optional `account` (id; the list
  shows labels); `SesoriSetupRequest.accountId: String?` (Q3 A: the orchestrator gets its own pick). An agent created without
  `account` uses the computer's login (Q5).
- **Compatibility (v1.16.0 app ↔ 2.x bridge, and back):** every new field is optional or defaulted, so a v1.16.0 app
  decodes new responses and its requests imply the computer login. A v1.16.0 bridge advertises no `accounts`
  capability, so a new app shows no picker and sends no `accountId`. Each field gets a
  `// COMPATIBILITY 2026-12-14 (v2.0.0): ...` marker per AGENTS.md.

### Client

- **Layers:** `PluginApi` gains `addAccount` and `removeAccount`, through `PluginRepository` to
  `PluginManagementService` and `PluginManagementCubit`, beside the existing authentication calls. The account list
  arrives in `PluginManagementMetadata.accounts` through the existing management updates; no new stream.
- **Settings > Harnesses > Claude Code / Codex** (`harness_settings_detail_view.dart`, sheets in
  `harness_settings_sheets.dart`): an "Accounts" section listing "This computer's login" plus added accounts, "Add
  account" (name per Q7) with the existing authentication sheet, and remove with confirmation.
- **New-session options:** the new-session options cubit reads the harness's accounts from the management metadata and
  owns the picked account; the remembered last pick per harness is the bridge's `new_session_defaults_table` (Q5 B).
  Picker placement is Q2 (waiting on the user).
- Session header/info shows the account label when it is not the computer's login.
- **Account names (Q7 B):** the add flow asks Claude users for a name; for Codex the name field is optional and the
  bridge uses the token's email (`suggestedLabel`) when it is left empty.

## 4. Phase 1 steps

See [TRACKER.md](TRACKER.md) for titles. Sizes are rough authored-line estimates.

1. **Raise the plan** (this PR).
2. **Account storage, wire fields and routes** (~600 + generated Drift and freezed): `harness_accounts` table and
   migration, `accountId` on `sessions_table`, `new_session_defaults_table`; `HarnessAccountDao`,
   `HarnessAccountRepository`, `HarnessAccountService`; `HarnessAccountSummary`, `PluginManagementCapability.accounts`,
   `PluginManagementMetadata.accounts`, `CreateSessionRequest.accountId`, `Session.accountId`, the remembered
   account per harness (`SessionOptionsResponse.lastUsedAccountId`); `DELETE /plugin/:id/accounts/:accountId`.
   Session create rejects an unknown account with 404. The add and sign-in-again routes move to step 3, where a
   sign-in target exists to back them.
3. **Plugin interface for accounts** (~500, mostly mechanical): `PluginAuthenticationTarget`, `suggestedLabel`,
   `PluginAccountsDescriptor.forgetAccount`, `accountId` on every resident-making call in all plugins (others ignore
   it), `PluginLifecycleService` account sign-in target (conflict reason `setupNotReady` when the harness isn't Ready),
   `POST /plugin/:id/accounts` (`AddHarnessAccountRequest`) and `POST /plugin/:id/accounts/:accountId/authentication`,
   removal deletes the secret before the row, bridge passes the row's `accountId` on each call. An agent's harness
   change already creates its new session on the computer's login (step 2). `HostJsonStore.writeRestricted` moves to
   step 4, its first user.
4. **Claude Code accounts** (~600): `ClaudeAccountAuthenticationRepository` (setup-token over `spawnTerminal`, auth
   status check), `ClaudeAccountTokenStorage`, launch env on every spawn path, resident restart on account change,
   capability on macOS and Linux, tests with a fake `claude` script.
5. **Codex account homes and sign-in** (~250): `CodexAccountHomeRepository` (build, re-link, forget), device flow
   with the account home, `suggestedLabel` from `account/read`, `forgetAccount` gains `stateDirectory`. The accounts
   capability waits for step 6, so no account is offered before sessions can run on it.
6. **Codex account servers and routing** (~500): `CodexAccountServerService` (plain stdio servers, home prepared
   before each start, skill roots, merged notifications and server requests, thread routing, stop rules), the
   one-server-per-thread invariant in `CodexSessionService`, accounts capability on macOS and Linux, tests with a fake
   app-server.
7. **App: accounts in harness settings** (~600): `PluginApi` → `PluginManagementCubit` calls, accounts section, add
   and remove flows reusing the authentication sheet, and a wire source for the remove dialog's session count (Q4).
8. **App and MCP: account picker for sessions, agents and orchestrator** (~600): new-session picker and remembered
   default, session label, `create_agent` / `list_harnesses` account, orchestrator pick (Q3 A).
   - `SessionLaunchService` parses `SendPromptErrorResponse(code: refused)` from create-session and shows its message
     the way prompt sends do, instead of mapping every create error to `serverRejected` (never swallow a tap). The
     bridge already answers a refused first prompt this way since step 4, e.g. a project that sets its own Claude key.
     It can't land earlier: before this step the client sends no account selection.
   - Reviewer note: keep the refusal message all the way through `SessionLaunchService`, alongside the client's
     `serverRejected` mapping for every other create error.
9. **Reconcile docs:** `docs/HARNESS_CAPABILITIES.md` (Login initiation, new accounts row), new
   `docs/regression/harness-accounts.md`, update `claude-code-authentication.md` (it says Sesori never sets
   `CLAUDE_CODE_OAUTH_TOKEN` and has no account switching), `session-creation-and-options.md`,
   `sesori-agents-and-calendar.md`, `plugin-setup-and-lifecycle.md`.
10. **Run the verification matrix and retire the plan.**

Order: 2 → 3 → (4, 5 → 6) and (7, 8) in parallel → 9 → 10. Steps 2–6
and 8 run `architecture-implementation-review` (they change contracts or add production classes).

## 5. Verification

- **Unit and widget tests** per step: Drift migration test, wire round-trips with and without the new fields (v1.16.0
  payload fixtures), fake `claude` (records env, emulates setup-token output under a PTY), fake Codex app-server
  (records which server each thread request reaches), account homes built in temporary folders.
- **Sandbox live tests (L3, `l3-sandbox.sh`, `check` all PASS, models pinned to 9router):** a bridge with a fake stored
  default login and one added Claude account whose token is a fake `sk-ant-oat01-` value; a capture server confirms
  that account sessions send the account token and default sessions send the default credential, and the sandbox
  `.credentials.json` / `auth.json` stay byte-identical. Codex: with a fake shared `.codex` in the sandbox and `--with-api-key`
  logins, an account home's server runs a turn, the shared `auth.json` stays byte-identical, the rollout lands in the
  shared `sessions/`, and removal keeps the home.
- **Headless iOS simulator** (fixture data): Settings > Harnesses accounts list, add sheet, remove; new-session picker;
  agent and orchestrator pick.
- **Owner check after merge** (cannot be automated without a real sign-in): add a real Claude account and a real Codex
  account, run one turn on each beside the computer login, confirm the default login and other terminal sessions are
  untouched, confirm a Codex account still works after its access token expires (Codex refreshes it in the account
  home).
- **Highest coverage level:** L3 sandbox bridge plus the iOS simulator; the real-account owner check is recorded as
  pending until the user runs it.

### Results (step 10, 2026-12-16)

Run on `main` at 1fa19ae071 (#3378), L3 sandbox with `check` all PASS (keychain untouched), Claude and Codex pointed at
9router `test-oai`. Accounts and logins are fakes; emails are `*@sesori.com` fixtures.

| Row | Result |
|---|---|
| Unit and widget tests | Pass, per step PR |
| Claude: account sessions send the account token | Pass. The capture server saw the `sk-ant-oat01-ACCOUNT` token on every request of the account session (12 requests over two sessions) and the stored default `sk-ant-oat01-DEFAULT` login on the default session |
| Claude: `.credentials.json` byte-identical | Pass, same SHA-256 before and after |
| Codex: account home runs a turn | Pass. The account app-server ran with `CODEX_HOME=<state>/accounts/<id>/home` and `CODEX_SQLITE_HOME=<shared .codex>`; the shared server kept the shared home |
| Codex: shared `auth.json` byte-identical | Pass, same SHA-256 after the account turn and after removal |
| Codex: rollout lands in shared `sessions/` | Pass. The account turn's and the default turn's rollouts both landed in the shared `sessions/` |
| Codex: removal keeps the home | Pass. `DELETE` removed the row, deleted the home's `auth.json`, nulled the session's account and stopped the account server; the home and its links stayed |
| Account emails | Pass. Management metadata showed the Codex account email and both computer-login emails |
| iOS simulator: Settings > Harnesses | Pass. Claude and Codex account lists with the computer email, add sheet ("Account N" default), remove with confirmation (Claude spare account removed, Codex removal cancelled) |
| iOS simulator: new-session picker | Moot: the 2.0 app creates no plain session (Q2) |
| iOS simulator: agent switch | Pass. A Codex agent on "This computer's login" switched to "Codex (Account 1)" from the chip; toast "Uses Codex (Account 1) from its next turn"; chip and subtitle then read "Codex (Account 1)"; the bridge stored the account on the agent's session |
| iOS simulator: orchestrator switch | Pass. The orchestrator on the computer's Claude login switched to "Claude Code (Account 1)" from the model picker's Account entry; toast "Uses Claude Code (Account 1) from its next turn"; the session subtitle and the Account entry then read "Claude Code (Account 1)"; its next turn sent the account token (capture server) |
| First Codex turn after a switch to an account | Fail, bug found. Within about 60 s of switching a Codex session from the computer's login to an account, the next prompt is refused with 409 `sessionOpenElsewhere` ("This session is open in another Codex app on this computer"): `thread/resume` on the account server finds the thread still loaded by the shared server, which only unloads it after Codex's `thread_unload_delay_secs` (60 s). Reproduced twice; a prompt after 65 s ran on the account server. Switching back to the computer's login and prompting at once worked. Fixed in step 11 (TRACKER row 11): Pass after the fix, see below |
| Owner check with real accounts | Pending, needs real sign-ins |

The switch rows come from a second run with default labels ("Account 1") and fixture logins. Screenshots are on the
`pr-media` branch at 914a64bd72, folder `harness-accounts/retire-plan/`: `01`–`04` agent before, chooser, toast,
after; `05`–`10` orchestrator before, Account entry, chooser, toast, after, Account entry after.

### Results (step 11, 2026-12-16)

Fresh L3 sandbox, bridge built from the step 11 branch at 7b58afeebd, Codex 0.177.3 (the sandbox's installed Codex;
the managed runtime pins 0.177.4, same protocol), two fixture Codex accounts ("Account 1", "Account 2") signed in
with the 9router key. A Codex agent "Docs Helper" ran a warm-up turn on the computer's login, so the shared server
held its thread. Each row switched the agent with `POST /agents/:id/account`, then sent a prompt; "Holder" is the
process that held the thread's writer lock (`thread-writer-locks/<thread>.lock`, via `lsof`) after the turn, and the
reply is the rollout's last assistant message.

| Switch | Switch took | Prompt sent after the switch | Prompt | Holder | Reply |
|---|---|---|---|---|---|
| Computer's login to Account 1 | 0.014 s | 1.08 s | 200 | account server, `CODEX_HOME=…/accounts/2222…/home` | `two` |
| Account 1 to Account 2 | 0.041 s | 1.07 s | 200 | account server, `CODEX_HOME=…/accounts/3333…/home` | `three` |
| Account 2 to the computer's login | 0.041 s | 1.06 s | 200 | shared server (the bridge's `ws://` app-server, `CODEX_HOME=$HOME/.codex`) | `four` |
| Computer's login to Account 1 | 0.014 s | 0.04 s | 200 | account server, `CODEX_HOME=…/accounts/2222…/home` | `five` |
| Account 1 to the computer's login | 0.041 s | 0.04 s | 200 | shared server | `six` |

No 409, no `sessionOpenElsewhere` and no "still loaded" warning in the bridge log: every release got `thread/closed`
well inside its 5 s wait, which also shows Codex honours the per-thread `thread_unload_delay_secs = 0` and sends
`thread/closed` to the connection that unsubscribed.

## 6. Complexity budget

- **New persistent:** `harness_accounts` table; `accountId` on two tables; one secret file per Claude account in the
  plugin state dir; one Codex account home per account (its login plus links), never deleted.
- **New in-memory:** Claude: the account id on each resident process. Codex: a map `accountId → app-server handle`, a
  `threadId → accountId` routing entry for resident threads.
- **Deliberately not added:** separate config dirs (a Codex account home only links the shared entries); Codex token
  handling; API-key accounts; account email lookup for Claude; renaming;
  switching the account of a plain (non-agent) session; automatic account switching on quota; Windows Claude and Codex accounts;
  any generic account provider for other harnesses.

## 7. Cleanup assessment

Nothing becomes obsolete: the computer-login flow stays as the default. The regression doc claim that Sesori never
sets `CLAUDE_CODE_OAUTH_TOKEN` is rewritten in step 8.

## 8. Later phases (Claude Code and Codex only, rough)

- Switch a plain (non-agent) session to another account. Agents and the orchestrator can already switch (user
  decision 2026-12-15).
- Offer another account when a turn hits a quota (pairs with quota auto-continuation).
- Show per-account usage and plan where the harness exposes it.
- Rename accounts; re-sign-in reminders before a Claude token's one-year expiry.
- Run scheduled tasks on a chosen account.
- Use Claude Code accounts without the computer's own `claude` login: phase 1 requires it as the default account and fallback, so a user with only added accounts cannot use Claude Code from Sesori.
- Note for any later per-account isolation via `CLAUDE_CONFIG_DIR`: from Claude Code 2.1.347, setting it stops `~/.claude` instructions (CLAUDE.md) from loading, so such a design must link or copy them in. Phase 1 uses `CLAUDE_CODE_OAUTH_TOKEN` and is unaffected.
