# Harness Accounts

## Capability

Several Claude Code and Codex logins on one bridge machine. Beside "This computer's login" (the harness's own
login), the user can add accounts in harness settings, sign each in again, and remove it. Sesori's orchestrator and
its agents run on one of these logins, and the user can switch them from the app. Only the login changes per account:
config, skills, MCP servers, instructions and history stay shared.

Plugin scope: every supporting production plugin, which is a plugin that declares `PluginControlCapability.accounts`. Today
that is Claude Code and Codex, on macOS and Linux only. Every other harness shows no account UI.

## Required Behavior

### Wire and compatibility

- Every account field is optional or defaulted:
  - `PluginManagementMetadata`: `accounts`, `accountsSupport`, `accountDefaultName`, `computerAccountEmail`;
  - `HarnessAccountSummary.email`;
  - `Session.accountId`, `CreateSessionRequest.accountId`, `SessionOptionsResponse.lastUsedAccountId`;
  - `SesoriSetupRequest.accountId`, `SesoriAgentList.supportsSetAccount`;
  - the completed sign-in's `appliesAfterRestart`.
- A v1.16.0 bridge omits all of these, and the app then shows no account UI. A v1.16.0 app ignores the new fields, and
  its requests imply the computer's login.
- `PluginManagementCapability.accounts` and `signInAgain` decode as `unknown` in older apps, which ignore them.
- Routes:
  - `POST /plugin/:id/accounts {label?}` starts an account sign-in.
  - `POST /plugin/:id/accounts/:accountId/authentication` signs an account in again.
  - `DELETE /plugin/:id/accounts/:accountId` removes an account.
  - `GET /plugin/:id/accounts/:accountId/sessions/count` counts the account's unarchived sessions, agents and the
    orchestrator included.
  - `POST /agents/:id/account {accountId}` switches an agent or the orchestrator. A null `accountId` means the
    computer's login.
  - An unknown account answers 404 on every route.
  - Code submit, progress and cancel reuse the existing authentication routes and SSE event.

### Harness settings

- Settings > Harnesses > harness detail has an "Accounts" section, the one place to sign in, on every harness Sesori can
  sign in to: Claude Code, Codex and Antigravity. "Status & setup" has no sign-in row.
  - It shows only once the harness is installed, and eases in after an install.
  - "This computer's login" comes first, then each added account, oldest first. Its second line is the login's email, or
    "Signed in" without one; "Not signed in" while setup reports authentication required; and "Sign-in status unknown"
    when the setup check can't tell, such as a harness whose setup is unavailable.
  - Signed out, the row carries "Log in", or "Finish sign-in" when the bridge says one is already running. The hint to
    sign in by hand is not shown there. A harness Sesori cannot sign in to has no section and keeps its hint.
  - Antigravity has no added accounts, so it shows only "This computer's login", without "Add account".
  - A Windows bridge shows "This computer's login" and "Accounts aren't available on Windows yet."
    (`accountsSupport: unavailableOnThisPlatform`), without "Add account".
  - A bridge that omits the account fields shows only "This computer's login", and no section on a harness without the
    authentication capability.
- "Add account" opens a sheet with one optional Name field, then the usual sign-in sheet.
  - Codex's hint reads "Leave empty to use the account's email" (`accountEmail`). Claude Code's reads "Leave empty to
    name it Account N" (`numbered`).
  - An empty Codex name takes the login's email. An empty Claude name takes "Account N", one past the highest N in use.
  - Adding needs the harness to be Ready (conflict `setupNotReady` otherwise).
- Each account's "⋯" menu offers "Sign in again", "Rename" and "Remove".
  - Signing in again keeps the account's id and label, so its sessions stay valid. Only the login is replaced.
  - "Rename" opens a sheet with the Name field filled in and "Save". It sends `PATCH /plugin/:id/accounts/:accountId`
    with a trimmed name of at most 100 characters. An empty or unchanged name keeps the old one. A failure shows
    "Couldn't rename the account. Try again."; an older bridge answers 404 and shows the same toast. Renaming runs
    beside a sign-in or a harness action, and the new name arrives with the next snapshot.
- "This computer's login" offers "Sign in again" in the same menu, but only while the harness is Ready and the bridge
  declares `signInAgain`. Codex restarts once it is idle, because a running Codex keeps the login it started with.
  Claude does not restart, because each new CLI process reads the computer's login.
  - When the harness is busy, the restart waits, and the success sheet adds "{harness} switches after it restarts."
- One sign-in at a time per harness. While it is open, the login it signs in carries a "Finish sign-in" button on its
  own row, which reopens the sign-in sheet, beside that row's "⋯" menu:
  - An added account's menu offers "Rename" and "Cancel sign-in". The computer's login offers "Cancel sign-in".
  - "Finish sign-in" and every row's "⋯" look compact but answer taps across a 44 pt target.
  - While a cancel waits for the bridge, the row shows a spinner. A cancel the bridge did not confirm shows "Cancellation
    was sent, but the response was lost…", a failed one shows its reason, and both reload the state from the bridge.
  - A new account gets its own row, named after the Name field or "New account", until its sign-in completes. Its
    "Rename" answers "You can rename it once its sign-in finishes."
  - When the app no longer knows which login signs in, such as after the settings were reopened, a "Finish sign-in"
    row sits above "Add account". A signed-out computer login, or the only login, carries it instead.
  - A tap on "Add account", or on the computer's "Log in", while another sign-in is open answers "Finish or cancel
    the current sign-in first." The tap is never ignored.
- Remove asks `Remove "<name>"?` and shows the session count:
  - "N sessions use this account. They'll use this computer's login from their next turn."
  - "No sessions use this account."
  - "Couldn't check how many sessions use this account." (the count failed, or an older bridge answered 404). Remove is
    still offered.
  - Below it, for a harness whose bridge sends `accountRemovalNotice: claudeAiSignInStaysActive` (Claude Code): "Claude
    keeps this sign-in active. To end it, open claude.ai › Settings › Account › Where you're logged in." Any other
    harness, an older bridge and an unknown value show no such line.
- Removing an account:
  - The plugin forgets the login first, then the row is deleted.
  - Sessions and the remembered default on that account fall back to the computer's login (`ON DELETE SET NULL`).
  - A running turn on the account ends as failed, with a row saying its account was removed.
  - Removal refuses with 409 `inFlight` while that account is signing in.
  - A sign-in again that completes after its account was removed fails, and the plugin forgets that login.

### Account email

- Where the harness keeps a login's email on the bridge machine, it shows as secondary text under the login's name: in
  the settings rows, and in the account chooser under each choice, the computer's login included. The full rules are in
  [plugin setup and lifecycle](plugin-setup-and-lifecycle.md) (Account email). Codex reads the ID token's email claim
  for every login. Claude reads `.claude.json` for the computer's login only.
- The emails are read again when the accounts change, when a harness becomes ready, and when a sign-in completes.

### Sessions, agents and the orchestrator

- Every session row carries a nullable `accountId`. Null means the computer's login.
  - Agents and the orchestrator are sessions, so their account is their session's.
  - Forks inherit the parent's account.
  - Scheduled runs use the computer's login.
- The 2.0 app starts no plain session. Its sessions come from Sesori: the orchestrator and its agents.
- Orchestrator:
  - `POST /sesori/setup` and `POST /sesori/profiles` take an optional `accountId`. The app sends none, so the
    orchestrator starts on the computer's login.
  - The profile remembers the orchestrator's account, so a recreated orchestrator never silently switches.
- Agents:
  - The `create_agent` MCP tool takes an optional `account`. Without one, the agent uses the computer's login.
  - An unknown account returns "That harness has no such account. Its accounts: Work (account: work)." (or "...; it
    has no added accounts.") and creates no agent.
  - The `set_agent_model` MCP tool takes an optional `account` (an account id) or `computer_login: true`, alone or
    with a model, and switches the agent's account the way `POST /agents/:id/account` does. An unknown account is
    refused the same way, before the model or account changes; both together are an argument error.
  - `list_harnesses` lists each harness's accounts as `; accounts: Work (account: work), ...`.
- Harness moves (`POST /agents/:id/harness`, for an agent or the orchestrator):
  - The request takes an optional `accountId` on the destination harness. With one, the new session runs on that
    account; without one (`null` or omitted, as older apps send and `set_agent_model` does without `account`), on
    the destination harness's computer login.
  - An account the destination harness doesn't have returns 404 and moves nothing.
  - An account removed while the new session is created leaves the session on the computer's login, and the move
    still completes.
  - Moving the orchestrator stores its new harness and the session's resolved account on the profile in the same
    transaction as the move, so a recreated orchestrator keeps them.
- Labels: a session on an added account shows "Codex (Work)":
  - in the phone session header subtitle;
  - in the desktop title detail;
  - on the agent page's AI chip, as "Codex · <model> · <effort> · Work".
  The computer's login adds no label.
- Switching an account, when the bridge sets `SesoriAgentList.supportsSetAccount`:
  - For an agent, the AI sheet from its page's AI chip lists the harness's accounts as chips and applies a pick on
    its own harness at once; on another harness the pick goes with the switch. Every harness shows the row, "This
    computer's login" alone when it has no added accounts. For the orchestrator, Settings' "Sesori's AI" row opens
    the same sheet, on phone and desktop ([Sesori MCP](sesori-mcp.md)). In Sesori's chat, its Account pill in the
    orbits picker and the Account row at the top of its model picker open the chooser below.
  - The orchestrator's chooser lists "This computer's login" and each added account as "Codex (Work)". The current one is highlighted.
    Picking it again just closes the chooser.
  - The bridge checks that the account belongs to the session's harness, stops the running turn, releases the
    session's process and stores the account. For the orchestrator it also writes the profile's account.
  - The result shows as a toast. Each 409 refusal has its own message: `turnNotStopped`, `moveInProgress`,
    `processKept`, and `unknown` (refused). A second tap while a switch is in flight answers "busy".
- Claude Code launch:
  - Each process on an account gets the account's token as `CLAUDE_CODE_OAUTH_TOKEN`. The computer's login is never
    touched.
  - An idle process whose account changed is replaced on its next prompt. A process with a turn in progress is kept.
  - The details are in [Claude Code authentication](claude-code-authentication.md).
- Codex launch:
  - Each account runs its own stdio `codex app-server` with `CODEX_HOME=<plugin state>/accounts/<id>/home`.
    `CODEX_SQLITE_HOME` keeps an explicit value from the bridge environment, and falls back to the shared home.
  - Before each account sign-in and server start, the shared home gets `sessions/`, `archived_sessions/`,
    `thread-writer-locks/`, `session_index.jsonl` (and its `.lock`) and `config.toml` when missing. The account home
    then links each shared entry it doesn't have yet, such as `sessions/`, skills and `config.toml`, so rollouts land
    in the shared `sessions/`.
  - Some entries are never linked:
    - entries each account keeps for itself: `auth.json`, `auth.json.lock`, `auth.lock`, `secrets/`,
      `.credentials.json`, `models_cache.json`, `cloud-config-bundle-cache.json`;
    - install and daemon state: `packages/`, `app-server-daemon/`, `version.json`;
    - SQLite files and their sidecars (`*.sqlite`, `-wal`, `-shm`, `-journal`).
  - A thread is resident on one server at a time. A switched or removed account moves its thread to the right server on
    its next turn.
  - Every thread the bridge starts, resumes or forks sets `thread_unload_delay_secs = 0`. A switch unsubscribes the
    thread on its old server and waits, up to 5 s, for `thread/closed`, so the first prompt sent right after the switch
    runs on the new server, in both directions, never refused as open in another Codex app.
  - Removing an account deletes only its `auth.json` and keeps the home. No `thread/delete` is sent to an account server.

## Regression Levels

| Level | Additional coverage |
|---|---|
| L1 Smoke | Automated:<br>- **Shared:** wire round-trips with and without every account field (v1.16.0 payload fixtures).<br>- **Bridge:** the Drift migration; the account routes, session count and `POST /agents/:id/account` with their 404 and 409 answers; removal order and fallback to the computer's login; computer sign-in again and its deferred restart.<br>- **Claude plugin:** a fake `claude` recording the launch environment per account.<br>- **Codex plugin:** account homes built in temporary folders, and a fake app-server recording which server each thread request reaches.<br>- **App:** the account email refresh; the client settings, chooser, chip and label widget tests; the agent and session cubits' switch outcomes. |
| L2 Routine | Headless bridge in the L3 sandbox (`l3-sandbox.sh`, `check` all PASS, models pinned to 9router):<br>- **Claude:** with a fake stored default login and one added account holding a fake `sk-ant-oat01-` token, a capture server sees the account token on account sessions and the default credential on others. The sandbox credential files stay byte-identical.<br>- **Codex:** with a fake shared `.codex` and `--with-api-key` logins, an account home's server runs a turn, the shared `auth.json` stays byte-identical, the rollout lands in the shared `sessions/`, and removal keeps the home.<br>- **Emails:** fake ID tokens and `.claude.json` show their emails in the management snapshot. |
| L3 Release | Client end to end on a headless iOS simulator against the sandbox bridge with fixture logins:<br>- the Accounts section with emails;<br>- the add sheet up to the sign-in sheet;<br>- remove with its count;<br>- the agent's AI chip, Settings' "Sesori's AI" row and the orchestrator's Account entry switching and toasting;<br>- a harness move with an added account landing on that account;<br>- the "Codex (Work)" labels. |
| L4 Extended | A Windows bridge shows the unavailable note. An older bridge shows no account UI. An older app against this bridge works on the computer's login. A switch while a turn runs. A removal while an account's turn runs. A sign-in again racing removal. |
| L5 Full | Owner check with real accounts:<br>- a real Claude account (`claude setup-token`) and a real Codex account (device login), each running a turn beside the computer's login;<br>- the default login and other terminal sessions stay untouched;<br>- a Codex account still works after its access token expires.<br>Client end to end. |

## Exploration Guidance

- Vary which login a new agent starts on, then switch it while idle and while a turn runs.
- Remove an account that has agents on it and check that they run on the computer's login on their next turn.
- Sign the computer's login in again while the harness is busy, and check that the success sheet names the restart.
- Try a Codex login without an ID token (API key) and a Claude account: neither shows an email.

## Failure Signals

- Account UI on a harness without the capability, on an older bridge, or no Windows note on a Windows bridge.
- A session on an account that runs with the computer's login, or the reverse (capture server or rollout location).
- A changed byte in the computer's Claude credentials or the shared Codex `auth.json`.
- A tap on an account control that does nothing.
- A removed account whose sessions still fail auth, or whose Codex home was deleted.
- A token, an authorization URL or a pasted code in logs, errors or SSE.

## Known Limitations

- A computer login is still required for Claude Code before accounts can be added. It is the default account and the
  fallback.
- The app has no plain new-session account picker, because the 2.0 app creates no plain session. Plain sessions cannot
  switch accounts. Scheduled runs use the computer's login.
- Claude accounts added with `setup-token` keep no email.
- A Codex login kept in the keychain shows no email and stays in the keychain after removal.
- Accounts are not offered on Windows. There is no renaming, no per-account usage, and no automatic switch on a quota.
- The real `claude setup-token` output and a real Codex token expiry are verified only by the owner check (L5).

## Sources

- Bridge app:
  - `bridge/app/lib/src/services/harness_account_service.dart`
  - `bridge/app/lib/src/repositories/harness_account_repository.dart`
  - `bridge/app/lib/src/listeners/harness_accounts_listener.dart`
  - `bridge/app/lib/src/services/plugin_lifecycle_service.dart`
  - `bridge/app/lib/src/routing/harness_account_handlers.dart`
  - `bridge/app/lib/src/services/sesori_agent_service.dart`
- Plugins:
  - `bridge/sesori_plugin_claude/lib/src/api/claude_account_token_storage.dart`
  - `bridge/sesori_plugin_claude/lib/src/repositories/claude_account_token_repository.dart`
  - `bridge/sesori_plugin_codex/lib/src/repositories/codex_account_home_repository.dart`
  - `bridge/sesori_plugin_codex/lib/src/services/codex_account_server_service.dart`
- Shared: `shared/sesori_shared/lib/src/models/sesori/plugin_management.dart`
- Client:
  - `client/module_app_ui/lib/src/features/settings/harness_settings_detail_view.dart`
  - `client/module_app_ui/lib/src/features/sesori/sesori_agent_account_sheet.dart`
  - the agent and session detail cubits in `client/module_core`
- Plan: `.plan/completed/harness-accounts/PLAN.md`
