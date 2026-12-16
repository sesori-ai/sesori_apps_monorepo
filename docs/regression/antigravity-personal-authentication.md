# Antigravity Personal Authentication

## Status and scope

Registered personal-login operation for the pinned Antigravity CLI `1.5.29`. Login runs the CLI's own
`antigravity acp --login` on the bridge and uses the shared pasted-code flow (wire type `pastedCode`, the same sheet as
[Claude Code authentication](claude-code-authentication.md)), which predates app 1.16.0, so no app change is needed.
Synthetic verification must never execute real Google OAuth or inspect ambient credentials/token contents.

## Required behavior

- The operation prepares the isolated profile (`<stateDir>/profile`, mode `700`) and resolves the runtime (explicit
  `bin`, else managed) within one preparation budget and abort signal. No usable runtime fails the login.
- The bridge spawns `antigravity acp --login --gemini-dir <stateDir>/profile` with the prepared environment and parent
  inheritance disabled. The CLI prints "Open this link in a browser to log in with Google:", the sign-in URL on its own
  line, then "Then paste the authorization code, or the full URL of the page you land on, and press Enter:".
- The first stdout line starting with `https://` is the sign-in URL. It must be `https` on host `accounts.google.com`
  (its redirect is `antigravity.google/oauth-callback`); anything else fails. The URL must appear within 90 seconds, and
  a CLI exit before it fails the login.
- The URL becomes one `PluginAuthenticationPastedCodeChallenge`. The user signs in in any browser and pastes the code
  or landing-page URL; the bridge writes it to the CLI's stdin as one line. One submission per operation.
- Exit 0 within 10 minutes of the start completes the login; the bridge then re-inspects setup, which reports ready
  only once `<stateDir>/profile/antigravity-cli/antigravity-oauth-token` exists. A non-zero exit (for example
  `couldn't log in: token exchange failed`), timeout or any other failure emits
  "Antigravity login could not be completed." Closing stdin makes the CLI report the login cancelled.
- Cancellation or disposal stops the CLI gracefully, forces it after 5 seconds, waits for its exit and stops reading
  its pipes. An in-flight spawn is awaited, so a cancelled login leaves no process behind.
- Both pipes are drained until they close. Failure logs carry only the last 20 output lines with URLs removed; stderr of
  live processes is filtered by the stderr mapper, which drops OAuth URLs and credential fields.
- Live ACP connections never call `authenticate` (`authenticatesOnConnect` is false). A signed-out CLI refuses
  `session/new` with `-32000`.
- Only personal Google OAuth is offered; `gemini-api-key` and `agent-platform` are not exposed.

## Failure signals and coverage

- Any ambient credential access, a sign-in URL or code in logs, acceptance of a non-Google URL, a live login process
  after cancellation, or success reported on a non-zero exit is a regression.
- `antigravity_authentication_composer_test.dart`: full composition with real temporary runtime files and a fake
  login process; challenge URL, pasted-code delivery and exit-0 completion, rejected code, exit before a URL,
  refused non-Google URL, and cancellation stopping the CLI.
- `antigravity_stderr_mapper_test.dart`: OAuth URLs and credential fields are consumed before logging.
- `antigravity_release_and_launch_test.dart`: exact `acp --login --gemini-dir` and live
  `acp --process-per-session --gemini-dir` arguments.
- Real Google sign-in through a client remains a manual check.
