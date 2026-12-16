# Antigravity Isolated Profiles

## Status and scope

Registered local-runtime profile behavior. Activation adds no database change; managed installation remains separate.
[Personal authentication](antigravity-personal-authentication.md) covers the login operation and its budgets.

## Required behavior

- The profile is `<plugin state>/profile`, passed to every Antigravity process as `--gemini-dir`. `1.5.29` ignores
  `GEMINI_HOME`, so the flag is the only way to keep the CLI out of `~/.gemini`. Login, live, replay and validation
  processes share it. The hidden catalog-discovery session uses `<plugin state>/profile/discovery` as its cwd; that
  directory need not exist.
- Inert inspection checks only `<plugin state>/profile/antigravity-cli/antigravity-oauth-token` existence. Presence is
  a readiness hint, never proof of valid authentication. No token contents, ambient credentials, or Google history
  are read, copied, parsed, or deleted.
- Preparation creates the profile directory and, on POSIX, hardens it to `700`; permission failure blocks launch.
  POSIX `chmod` resolves through the sanitized environment's PATH rather than assuming `/bin/chmod`. No settings file
  is written.
- The environment builder filters the host environment case-insensitively: Google/Gemini/GCloud/CloudSDK/AGY/
  Antigravity, Python overrides, BROWSER, Electron Node mode, and GCP project/location overrides do not survive.
  Normal PATH, HOME, proxy and other runtime variables remain. It adds `AGY_CLI_FORCE_FILE_TOKEN_STORAGE=1` (token in
  the profile, not the OS keychain) and `AGY_CLI_DISABLE_AUTO_UPDATE=1`. Every process is spawned with
  `includeParentEnvironment: false`, and the profile's injected command executor does the same, so no OS or
  host-factory inheritance restores filtered variables.
- Because HOME is kept, the CLI still reads `$HOME/.config/antigravity/credential-user-scope` from the real home,
  outside the isolated profile. Sesori neither reads nor writes that file.
- Every composed Antigravity stderr interceptor uses the plugin mapper before logging: Google OAuth and loopback URLs
  with queries, state/code/token/PKCE/secret assignments and bearer values are consumed. Bare endpoint mentions and
  DNS/TLS/proxy/HTTP errors without payloads remain visible, alongside paths, stack frames, permission failures and
  non-secret auth lifecycle messages. Shared ACP bounds complete/partial lines; consumed bytes and over-limit payloads
  never enter logs.

## Failure signals

- A process launched without `--gemini-dir`, or writing to `~/.gemini`.
- Missing `700`, ignored `chmod` errors, or token contents read during inspection.
- Parent inheritance reintroduces filtered credentials; login/live/replay/probe use different profile policy.
- OAuth-bearing stderr escapes in split/unterminated lines, or the implementation drains all useful diagnostics.

## Coverage and evidence

- `antigravity_profile_service_test.dart`: inert token-presence inspection, directory creation with `700` (and no
  `chmod` on Windows), credential/profile/browser alias filtering without mutating the host environment, expired
  budget and surfaced permission failures.
- `antigravity_release_and_launch_test.dart`: live and login arguments carry the same `--gemini-dir`.
- `antigravity_stderr_mapper_test.dart`: selective OAuth consumption, retained diagnostics, byte-split CRLF/EOF,
  sanitized bounds.
- Live `1.5.29` checks confirmed that `GEMINI_HOME` is ignored and `--gemini-dir` moves the profile, and that the token
  lands at `antigravity-cli/antigravity-oauth-token` under it. Windows/Linux native execution is not claimed. Pinned
  agent updates require rechecking the token path, stderr shapes and environment variables.
