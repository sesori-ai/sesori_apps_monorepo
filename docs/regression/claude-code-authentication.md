# Claude Code Authentication

## Capability

Signing the bridge machine's Claude Code CLI into a claude.ai subscription account from the phone or desktop app. The
bridge drives the official `claude auth login --claudeai`: the user opens the sign-in page from the app and approves
access, and the page leads back to Sesori. When that isn't possible, the user pastes the code the page shows. Sesori
never performs the token exchange, never reads or writes the CLI's credential store, and never sets
`ANTHROPIC_API_KEY`.

On macOS and Linux bridges, Sesori can also add Claude Code accounts next to the computer's login. An added account
signs in through `claude setup-token` and keeps its token in Sesori. Sessions on that account get the token as
`CLAUDE_CODE_OAUTH_TOKEN`; the computer's login is never touched.

## Required Behavior

- Claude advertises authentication for the PATH binary and an explicit `bin` override alike. The app offers
  `Log in`, on "This computer's login", only while setup reports authentication required. The setup hint reads "Log in
  from Sesori, or run `claude auth login` on this machine.", so older apps keep a working instruction; an app that
  offers `Log in` doesn't show it.
- Setup reports authentication required whenever `claude auth status` says logged out, even with a custom
  `ANTHROPIC_BASE_URL`: without credentials the CLI sends no request, gateway or not, and gateway credentials
  (`ANTHROPIC_AUTH_TOKEN`, `ANTHROPIC_API_KEY`, `apiKeyHelper`) already report logged in. The base URL only shapes
  turn-time failures. It is read from `env` in `$CLAUDE_CONFIG_DIR/settings.json` (else `~/.claude/settings.json`),
  which overrides the bridge environment as it does for the CLI; `https://api.anthropic.com` and empty values do not
  count. A gateway auth failure at turn time stops the harness and reports setup unavailable, not authentication
  required, so the app offers no `Log in`. Its hint tells the user to check the gateway's credentials and
  configuration, then refresh setup, and never includes the URL, which can carry credentials. A first-party auth
  failure (no custom base URL) is checked first, see
  [plugin setup and lifecycle](plugin-setup-and-lifecycle.md#a-refused-sign-in-is-checked-again); a confirmed one
  reports authentication required with the login hint. After a gateway failure nothing re-inspects setup on its own.
  Either block also clears when the user refreshes setup (Check setup in harness settings, on the chat's blocked
  notice, or on the new-session notice, where Claude Code stays in the harness picker while blocked), logs in
  (first-party only), or enables or restarts the harness or bridge. The base-URL
  lookup happens only when a turn fails authentication, and it reads only that key; no other settings value is read or
  logged.
- A login spawns `claude auth login --claudeai` through the host process service in the plugin state directory, which
  the bridge creates first: a computer that never ran Claude Code from Sesori has none. The
  bridge environment is inherited unchanged except `BROWSER`: `true`, which the CLI treats as "no browser", or our
  script for a sign-in through the browser (below). `HOME` is
  never overridden, so the credential lands where sessions already read it. The login spawn uses its own process
  factory and never reports into session health.
- Through the browser, on macOS and Linux bridges, when the app passes the page's return on (`acceptsBrowserReturn`):
  - `BROWSER` names a small script in the state directory, readable and writable by its owner only. The CLI starts it
    with the sign-in address, and it hands the address to the bridge over a local connection with a one-time key. The
    script itself holds nothing of the sign-in. The address stays in memory: never in a log, error, file, SSE
    event or message.
  - An HTTPS address with one state and a `http://localhost:<port>` return becomes a browser challenge. When none
    arrives within five seconds after the printed URL, the same attempt goes on with a code, without a new CLI.
  - The bridge passes on only a return with this sign-in's exact address and state, once, directly to the CLI's
    listener; any other is refused before the CLI sees it, because a wrong state ends its sign-in.
  - `auth login` exits by itself after a refused return. `setup-token` keeps running, so without a token within
    15 seconds the return counts as refused, and the app goes on with a code.
  - "Use a code instead" and older apps get the pasted code, as before.
- Otherwise the first `https://` token on a stdout line becomes the pasted-code challenge. ANSI CSI and OSC 8 escapes
  are removed first, and lines split across output chunks still parse. A token over 16384 characters or without a
  host fails the start at once. No URL within 90 seconds, or a CLI exit first, also fails the start.
- A start the computer answers with an error reads "Claude Code sign-in failed on your computer. Try again.", with the
  details in the bridge log only. The app says "Check your connection and try again." only when the request itself
  could not get through.
- A pasted code must be exactly `code#state`: both parts non-empty, no whitespace, at most 512 characters. A valid
  code reaches the CLI's stdin as exactly one line. Any other shape stops the CLI and ends the operation with a
  failure, while the submission itself succeeds. The bridge accepts one submission per operation.
- Exit 0 completes the operation. A non-zero exit, or the ten-minute overall budget measured from spawn, fails it.
  Cancel and bridge shutdown settle it as cancelled. An exit counts once both output pipes close, so output written
  just before the exit still reaches the log. Every outcome stops the CLI (graceful signal, forced after five seconds),
  waits for it to exit, and stops reading its pipes; no budget timer outlives the operation. The bridge then
  re-inspects setup, which alone decides readiness.
- Remote failures carry only the bridge's generic text. Local bridge logs keep the cause (exit code, budget, rejected
  shape), the stack, and the last 20 stderr lines with escapes stripped and every `https://` token replaced by
  `<url>`. The authorization URL, its state, and the pasted code never appear in logs, errors, analytics, SSE replay,
  or persistence.
- "Sign in again" on "This computer's login" runs the same login while the harness is ready (the descriptor declares
  `signInAgain`). Claude is not restarted: each new CLI process reads the computer's login, so the new login applies
  from the next process spawn.
- Added accounts (macOS and Linux only; the descriptor advertises the accounts capability there). The shared account
  rules (settings, removal, agent switching, labels) are in [harness accounts](harness-accounts.md):
  - The sign-in runs `claude setup-token` in a pseudo-terminal (`/usr/bin/script`), because it prints nothing on plain
    pipes. The URL and code follow the rules above, and the code is written first, with Enter sent as a separate CR
    200 ms later.
  - The token is read by its `sk-ant-oat01-` or `sk-ant-oat02-` prefix after the URL; an unknown
    form fails the sign-in. A token the terminal wraps is joined across following lines of token characters. The sign-in completes on the next other line, or when output closes,
    without waiting for the CLI to exit.
  - Before storing the token, the bridge runs `claude auth status` with it. Unless the reported auth method is
    `oauth_token`, an API key, gateway token, `apiKeyHelper` or cloud provider would win. Nothing is stored, and the
    app shows a fixed explanation naming the setting to remove.
  - The token is stored owner-only (0600 file in a 0700 directory) in the Claude plugin's store, never in the
    bridge's settings file, and never logged. Signing an account in again replaces its token under the same id.
  - Before an account session launches, the bridge reads the project's `.claude/settings.json` and
    `.claude/settings.local.json` in the session's directory. If either sets `apiKeyHelper`, `env.ANTHROPIC_API_KEY`
    or `env.ANTHROPIC_AUTH_TOKEN`, nothing launches. A new session's first prompt is refused with that reason, and a
    later turn fails with a row saying the project sets its own Claude key. A missing file counts as not set; an
    unreadable or malformed one fails the launch with an error naming only the file and the kind, never its contents. Computer-login sessions skip this
    check.
  - A session on an account launches with the token in its environment. If the token is missing, the launch fails
    with a hint to sign the account in again. An idle process whose account was signed in again, or switched, is
    replaced on its next prompt, side question or start. A process with a turn in progress is kept.
  - On macOS an account's token is read from its file, and from the Mac's keychain when there is no file. This version
    only writes the file. While the keychain is locked and there is no file, queued work waits: the chat shows "This
    Mac's keychain is locked, so Claude Code can't use this account right now. Unlock the Mac. Waiting work then
    continues by itself." The bridge looks again every 30 seconds, and each waiting message goes out once. A Stop or
    cancelling the message ends the wait at once. A new session's first prompt, an edit, a side question and a start
    are refused with the reason instead. A process already on the account goes on.
  - The weekly allowance is the computer login's: an added account's rate-limit events and turns never update it,
    and its processes are never asked for usage.
  - A turn rejected with 401 on an added account fails only that turn. Its failed row asks to sign the account in
    again; the harness keeps running for the computer's login and other accounts.
  - An added account shows no email, because `setup-token` keeps none. The computer's login shows the
    `oauthAccount.emailAddress` from `.claude.json`; see the account email rules in
    [plugin setup and lifecycle](plugin-setup-and-lifecycle.md).
  - Removing an account deletes its token first, then stops its processes. A running turn ends as failed, with a row
    saying its account was removed.
- The shared sheet opens the sign-in page only on an explicit tap and keeps the anti-phishing guidance; see
  [plugin setup and lifecycle](plugin-setup-and-lifecycle.md).

## Regression Levels

| Level | Additional coverage |
|---|---|
| L1 Smoke | Automated: the Claude descriptor advertises authentication, and accounts on macOS and Linux; it stores an added account's token owner-only only when `auth status` reports `oauth_token`, and deletes it on removal; sessions launch with an account's token, restart after a re-sign-in or account switch, and a removed account's turn fails with its row; an added account's 401 fails only its turn; an overridden sign-in reaches the app as the fixed explanation; a project that sets its own key launches nothing on an account, refuses a first prompt with the reason (answered as a 409 refusal by the app) and fails a later turn with its row, and a malformed or unreadable project settings file fails the launch without a fake key in it reaching the error, logs or events; logged-out setup maps to authentication required with and without a custom base URL; the base-URL repository tests cover the environment, user settings, a settings override, malformed or unreadable settings, and Anthropic's own URL; a turn auth failure raising login or external-configuration recovery with and without a custom base URL, the bridge runtime mapping external-configuration recovery to blocked unavailable setup that re-inspection clears, and the shared contract and client mapper round-trip the pasted-code challenge and code request. |
| L2 Routine | Automated: scripted CLI output through the Claude service (fragmented OSC 8 URL, exit before and after the challenge, stderr arriving after the reported exit, both budgets, abort while waiting and while submitting, rejected shape failing even when the stopped CLI exits 0, pipes released and no signal sent when the CLI exited while a descendant holds its pipes open, exact stdin bytes, forced stop, spawn failure, logs free of URLs and codes) and spawn wiring (binary, arguments, state directory, `BROWSER`, `HOME`); a sign-in through the browser with the real script and a local listener (the return passed on once and only with its exact address and state, a refused or unanswered return, no usable address going on with a code in the same attempt, an added account's token and its refused return, the one-time key, nothing of the sign-in in logs or files); a fake pasted-code plugin through the bridge runtime gate, lifecycle service, and code route; sheet widget tests on phone and desktop. The [CLI probe](#cli-probe) when the plugin's minimum or target version changes. Live plugin for the probe. |
| L3 Release | A real login from the iOS app and from the macOS desktop app against a macOS arm64 bridge running the real CLI with a real claude.ai account: no host browser opens, the page leads back to Sesori, "Use a code instead" and its pasted code complete too, `claude auth status` reports logged in, the harness becomes ready, and a Claude session starts from Sesori. An explicit cancel mid-flow leaves no `claude auth login` process. Client end to end. |
| L4 Extended | A Linux headless bridge (credentials file), a well-formed wrong code, a budget expiry on the real CLI, an older app against the new bridge (update required), a bridge restart mid-login, an explicit `bin` override, and a supervised desktop bridge whose Keychain write may fall back to the credentials file. Client end to end. |
| L5 Full | A Windows bridge, where a host sign-in tab is an accepted limitation, and the Android app. Client end to end. |

## CLI Probe

Run against the plugin's minimum and target versions whenever either changes. A specific native binary comes from
`https://downloads.claude.ai/claude-code-releases/<version>/manifest.json`, whose `platforms` entries list each
binary with its sha256 checksum. Use a throwaway config directory so no real credential is read or written, and keep
the printed URL and state out of any recorded evidence:

```sh
dir=$(mktemp -d)
printf 'not-a-code\n' | CLAUDE_CONFIG_DIR="$dir" BROWSER=true claude auth login --claudeai
# The CLI keeps listening after stdin ends; stop it with Ctrl+C, then remove "$dir".
```

Expected, as verified on 2.1.221, 2.1.269, 2.1.272, and 2.1.273: no browser opens. Stdout prints
`Opening browser to sign in…`, then `If the browser didn't open, visit: ` with the URL wrapped in an OSC 8 hyperlink,
then `Paste code here if prompted > ` without a newline. The URL is `https://claude.com/cai/oauth/authorize` with
`code=true`, PKCE, `state`, and a `platform.claude.com` redirect. The malformed line prints
`Invalid code. Please make sure the full code was copied.` on stderr and the CLI keeps running. On 2.1.273 a
well-formed wrong code prints `Login failed: …` on stderr and exits 1 within a second.

### Sign-in through the browser

The CLI's documentation doesn't mention `BROWSER` for its sign-in, so check it on every new version, for both commands
and with the same throwaway directory and a made-up code. `$dir/browser.sh` is an executable script that writes its
first argument to `$dir/address`:

```sh
printf '#!/bin/sh\nprintf %%s "$1" > "%s/address"\n' "$dir" > "$dir/browser.sh"; chmod 700 "$dir/browser.sh"
CLAUDE_CONFIG_DIR="$dir" BROWSER="$dir/browser.sh" claude auth login --claudeai   # then: claude setup-token
```

Expected, as verified on 2.1.358: the script is called once, about when the URL is printed. The address is
`https://claude.com/cai/oauth/authorize` with one `state` and `redirect_uri=http://localhost:<port>/callback`. Opening
that return with the right state and a made-up code answers HTTP 200; `auth login` then exits 1, `setup-token` keeps
running. With a wrong state it answers HTTP 400. If the script isn't called or the address differs, Sesori goes on with
a code: nothing breaks, but the way through the browser is gone. Delete `$dir` afterwards; it held the address.

## Exploration Guidance

Vary the entry state: an isolated logged-out config directory or a real expired login. Dismiss the sheet and
continue from the harness row. Background the app while the browser is open. Paste with surrounding whitespace, only
the part before `#`, or a truncated code. Cancel before and after opening the sign-in page. Let the budgets run out,
restart the bridge mid-login, and use an explicit `bin` override.

## Failure Signals

- A host browser tab opening on a macOS or Linux bridge.
- An authorization URL, state, code, token, email, or organization in bridge or client logs, errors, analytics, or
  SSE replay.
- A `claude auth login` process still running after completion, failure, cancel, a budget expiry, or bridge shutdown.
- Success reported while `claude auth status` still reports logged out, or a session that cannot start after a
  completed login, for example because `HOME` or `CLAUDE_CONFIG_DIR` differs between login and sessions.
- No challenge although the CLI printed a URL (parser drift after a CLI upgrade), or a start that outlives the
  90-second URL budget.
- A failed or successful login spawn changing Claude's session health or setup status by itself.
- A bridge that cannot exit promptly after a login ended, for example because a budget timer outlived the operation.
- A code of the wrong shape leaving the sheet waiting instead of ending in failure, or an operation that stays open
  after the CLI rejected a wrong code and exited.
- A failure log whose stderr tail lacks the CLI's last line, such as `Login failed: …` after a wrong code.

## Known Limitations

- A successful return through the browser is unverified for both commands until the owner's live check: only made-up codes
  were used.
- Windows bridges keep the pasted code: `BROWSER` must name a program there, not a script.
- The real `claude setup-token` output after a sign-in is unverified: the token prefix and wrapping, Enter as a
  separate CR, and completion on the line after the token rest on scripted output until the owner's live check.
- Project-level credentials are detected only from `apiKeyHelper`, `env.ANTHROPIC_API_KEY` and
  `env.ANTHROPIC_AUTH_TOKEN` in the project's `.claude/settings.json` and `.claude/settings.local.json`. Other
  precedence sources set inside one project, such as enterprise managed settings, are not checked.
- A computer login is still required before accounts can be added; it is the default account and fallback.

- The computer login is a claude.ai subscription login only. Console, SSO and API key logins are not offered, nor is
  logout.
- A rejected code shape or a wrong code ends the operation; the user starts a new login. Cancel is unavailable until
  the challenge arrives, which the 90-second URL budget bounds.
- Host browser suppression is unverified on Windows bridges, which may open a sign-in tab on the host.
- Remote failures do not distinguish a timeout, a rejected code, or a CLI exit; the cause stays in local bridge logs.
- The wrong-code exit is verified only on 2.1.273; the ten-minute budget bounds other versions.

## Sources

- `bridge/sesori_plugin_claude/lib/src/`: `runtime/claude_plugin_descriptor.dart`,
  `services/claude_authentication_service.dart`, `repositories/claude_authentication_repository.dart`,
  `repositories/parsers/claude_login_output_parser.dart`, `models/claude_pasted_code.dart`,
  `models/claude_browser_challenge.dart`, `api/claude_sign_in_browser_api.dart`, `api/claude_sign_in_return_api.dart`,
  `foundation/claude_login_environment.dart`, `api/claude_process_launch.dart`, `api/claude_account_token_storage.dart`,
  `api/claude_auth_status_api.dart`, `api/claude_project_settings_api.dart`, `repositories/claude_account_token_repository.dart`,
  `repositories/claude_session_process_repository.dart`
- Tests: `bridge/sesori_plugin_claude/test/claude_authentication_service_test.dart`,
  `bridge/sesori_plugin_claude/test/runtime/claude_plugin_descriptor_test.dart`,
  `bridge/sesori_plugin_interface/test/lifecycle/plugin_authentication_test.dart`,
  `bridge/app/test/bridge/runtime/plugin_runtime_test.dart`,
  `bridge/app/test/services/plugin_lifecycle_service_test.dart`,
  `bridge/app/test/bridge/routing/plugin_authentication_handlers_test.dart`,
  `shared/sesori_shared/test/models/plugin_management_contract_test.dart`, the `client/module_core` plugin API,
  repository, service, and cubit suites, and the phone and desktop harness settings screen tests
- Plan: `.plan/completed/claude-code-login/PLAN.md`; added accounts: `.plan/completed/harness-accounts/PLAN.md`
