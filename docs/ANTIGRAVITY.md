# Google Antigravity in Sesori

Sesori integrates Google's **official proprietary Antigravity CLI** through its ACP mode (`antigravity acp`), not
`agy -p` or a community adapter.
Read [Google's terms](https://antigravity.google/terms) and
[Antigravity documentation](https://antigravity.google/docs/)
before downloading or authenticating. Installing the runtime does not grant Google service access.

## Runtime and platform requirements

| Item | Supported contract |
|---|---|
| ACP registry package | `1.5.29` |
| Exact runtime identity | `1.5.29` (`antigravity --version` and ACP `agentInfo.version`) |
| Bridge hosts | macOS x64/arm64; Linux x64/arm64; Windows x64/arm64 |
| Authentication | Personal Google OAuth (`oauth-personal`) only |

Business/Enterprise OAuth, Gemini API keys and Agent Platform authentication are not exposed by this integration.
The [pinned release facts](../bridge/sesori_plugin_antigravity/lib/src/foundation/antigravity_release.dart) contain the
six official download URLs, checksums and file sizes. Only the exact current version passes validation. An explicit
binary path remains authoritative, so replace that binary rather than expecting managed fallback.

## Install or supply the runtime

### Managed installation

1. Start your bridge and connect a current Sesori mobile or desktop client.
2. Open harness settings, then **Antigravity**. The overview download icon opens detail; it does not start a download.
3. Review the setup guidance and Google links before choosing the explicit installation button.
4. Wait for completion, then log in when requested. Installation alone does not sign you in.

The bridge downloads directly from Google's `storage.googleapis.com/antigravity-public` bucket and checks the pinned
digest. macOS and Linux ship a `.tar.gz` whose only entry is the `antigravity` binary; Windows ships a bare `.exe`.
The binary is placed at `<stateDir>/antigravity/1.5.29/antigravity` (`antigravity.exe` on Windows) and made executable
on POSIX. No system extractor beyond `tar` is needed. It then validates using an isolated **initialize-only** ACP
process before placement.
Validation creates no session and initiates no OAuth. Disposable validation state is cleaned up before a
successful result. Archive listing and extraction each have a conservative two-minute command limit, not a guarantee
of total installation duration.

A first installation requires an explicit action. Existing Sesori-managed installations may upgrade on bridge start.
Pre-placement rejection or abort preserves retained supported prior packages; this is not arbitrary post-placement
rollback. There is no client pause/cancel-install command. See the
[managed installation contract](regression/plugin-runtime-installation.md) for shared failure and upgrade behavior.

### Manual installation

Download the official `1.5.29` asset for the bridge host (the URLs are in the pinned release facts), extract the
`antigravity` binary on macOS/Linux, make it executable, and start with
`sesori-bridge --antigravity-bin <path-to-antigravity>`. The explicit path is authoritative: Sesori does not silently
fall back from it, and managed Install/upgrade is disabled while it is configured.
Without an override, only the Sesori-managed binary is used. PATH is never searched, because an `antigravity` there is
usually the Antigravity IDE launcher, and Google's own CLI install updates itself away from the pin.

## Personal Google login, including a remote bridge

Sesori account login pairs your devices; Antigravity login is a separate Google authorization for the harness.

1. Start login from Antigravity's harness settings in a mobile or desktop client.
2. The bridge runs `antigravity acp --login --gemini-dir <stateDir>/profile`. The CLI prints a Google sign-in URL
   (`accounts.google.com`, redirecting to `antigravity.google/oauth-callback`) and waits for a code on stdin. On its
   own the CLI also opens that URL in the bridge host's browser; the bridge sets `SSH_CONNECTION` for this process
   only, which makes the CLI take its SSH path and just print the URL. (`antigravity login --no-browser` does the
   same but rejects `--gemini-dir`, so it can't sign in the isolated profile.) A browser opens only where the user
   taps "Open Browser".
3. Sesori shows that URL in the same pasted-code sheet as the Claude setup-token login (wire type `pastedCode`, which
   predates app 1.16.0, so no app update is needed). Sign in with your personal Google account in any browser.
4. Paste the authorization code shown after approval into Sesori. The bridge writes it to the CLI's stdin. (The CLI
   also accepts the landing page's full URL, but Sesori's code field takes at most 512 characters without spaces.)
5. When the CLI exits 0, the bridge re-inspects setup, which reports ready once the token file exists. A non-zero exit
   (for example a failed token exchange) fails with "Antigravity login could not be completed."

The bridge accepts only an `https://accounts.google.com` URL. The URL must appear within 90 seconds and the whole login
must finish within 10 minutes. Cancelling (or closing the pasted-code input) stops the CLI, gracefully first and by
force after 5 seconds. CLI output is logged only with URLs and credential fields removed. Do not post sign-in URLs or
codes to chat, issues, screenshots or logs. A headless bridge needs no browser of its own; the browser runs wherever the
client is.

Upgrading from the earlier `1.5.2` pin requires a fresh login, and conversations made with `1.5.2` are not migrated.

## Profile, approvals and sessions

- **Isolation:** login and live execution share a plugin-owned `<stateDir>/profile` (mode `700`), passed as
  `--gemini-dir` because `1.5.29` ignores `GEMINI_HOME`. Live sessions run
  `antigravity acp --process-per-session --gemini-dir <stateDir>/profile`. Runtime processes get a copy of the bridge
  environment with Google, Gemini, Antigravity, browser and Python variables removed and parent inheritance disabled,
  plus `AGY_CLI_FORCE_FILE_TOKEN_STORAGE=1` (token in the profile, not the OS keychain) and
  `AGY_CLI_DISABLE_AUTO_UPDATE=1`. The CLI still reads `$HOME/.config/antigravity/credential-user-scope` from the real
  home. Setup inspection resolves the binary, runs it once with a bounded `--version` probe that must print exactly
  `1.5.29`, and checks that `<stateDir>/profile/antigravity-cli/antigravity-oauth-token` exists; until it does, setup
  reports sign-in required. It does not read token contents, initialize ACP, mutate the profile or validate a login.
  Connecting never calls ACP `authenticate`; a signed-out CLI refuses `session/new` with `-32000`.
- **Supervision:** prompts use mode `default`, never `auto_edit` or `yolo`. Ordinary permissions offer only
  safe advertised once-kind choices. Persistent approvals and every warning-bearing choice are excluded independently.
  Supported single-choice questions retain the provider's options; malformed or ambiguous requests cancel, not guess.
- **Models:** one primary agent is exposed. Before the first chat, Sesori discovers the account catalog through one
  retained no-prompt native session whose cwd is `<stateDir>/profile/discovery` (the directory need not exist). Reuse
  performs no ACP work; refresh resumes that same session, and restart recovers it through standard `session/list`. The
  artifact remains in Google's profile because the runtime has no delete capability, but Sesori hides its cwd from
  list, project and import results. Exact paired `-high`/`-medium`/`-low` IDs and matching label suffixes become
  variants of one picker model; ambiguous or future shapes stay separate. Dispatch always sends the exact native ID,
  while live and replay metadata records the normalized model and variant. Failed refresh retains the last-good catalog.
  Gemini, Claude and GPT models advertised by the account share this Antigravity provider. Google's `1.2.1` ACP
  server filtered non-Gemini models before sending the catalog. From `1.3.0`, those models are enabled only for
  recognized client identities (as of `1.5.2`: JetBrains, JetBrains Air, Android Studio, Android Performance Analyzer,
  Zed, Xcode and T3 Code). Sesori therefore sends the explicitly approved compatibility identity `clientInfo.name: zed`,
  with title `Sesori Bridge (Zed compatibility)`, consistently for live, replay, login and validation connections.
  This is a plugin-owned compatibility choice, not a Google-supported Sesori client identity. Account entitlements
  still determine the advertised models; Sesori does not fabricate models or read the private model-list endpoint.
  Managed installations upgrade through the existing installer; an explicit binary must be replaced with `1.5.29`
  under the exact-version policy.
- **History:** replay uses ACP load; live continuation prefers advertised resume. Both use the same normalized updates.
  Import finds sessions only through standard `session/list`; Sesori reads no profile files for session metadata and
  never parses private Google SQLite/brain content. Normal catalog reads use Sesori's database.
- **Images and tools:** prompt and returned image content use the shared bounded attachment path. Provider-local image
  filenames are metadata only: Sesori does not open or fetch them. Model/account rejection remains visible. Tool
  output is bounded and normalized consistently for equivalent live/replay source envelopes; a nonzero exit note is not
  an ACP protocol failure.
- **Sub-agents:** Antigravity can delegate internally, but its official ACP projection exposes that work only as generic
  parent-local tool calls. It supplies no trustworthy child identity or lifecycle, and live versus replayed invocation
  status disagrees. Sesori therefore does not show Antigravity inline subtask tiles or child transcripts and cannot
  offer sub-agent-scoped stop. Normal turn-wide cancellation still applies.
- **Sesori's tools:** user sessions get Sesori's MCP server, so Sesori and its agents can run on Antigravity. Each user
  session also names it under `_meta.antigravity.eagerMcpServers`, so no lazy MCP config read asks an extra
  permission. The hidden catalog-discovery session gets neither. Antigravity still asks its own permission per tool
  call. Sesori's and its agents' sessions always run in YOLO, so the bridge approves those requests by session, not by
  tool name. A tool call titled `sesori_bridge_<tool>`, where `<tool>` is exactly one of Sesori's tool names, is
  marked as Sesori's, only for transcript display. The title names no server, so a user or repository server named
  `sesori_bridge`, or one whose name and tool join into such a title, is marked too. The mark grants nothing. See [harness capabilities](HARNESS_CAPABILITIES.md) for the live
  evidence.
- **Deletion:** the runtime advertises `session/close` but no delete. Deleting in Sesori closes a resident session,
  removes Sesori's catalog and transcript data and retains a tombstone against re-import; it does not erase Google's
  conversation/profile files.
- **Presentation:** shared harness settings and chooser surfaces show **Antigravity** with Google's official full-colour
  mark in light and dark themes. Older clients without the bundled artwork use their generic plug fallback.

## Verification status and further contracts

Implementation is not a claim of completed cross-platform end-to-end verification. All six official `1.5.29` assets
were downloaded and their sha256 and sizes pinned. Live `1.5.29` checks showed: `antigravity --version` prints bare
`1.5.29`; initialize returns `agentInfo` `{name: "Antigravity ACP Server", version: "1.5.29"}`, protocol version `1`,
`loadSession`, session `list`/`resume`/`close`/`fork`, `auth.logout`, and auth methods `oauth-personal`,
`gemini-api-key` and `agent-platform`; an unauthenticated `session/new` returns `-32000`; `acp --login` prints the
sign-in URL and paste prompt described above and exits non-zero on a rejected code; `GEMINI_HOME` is ignored, so
`--gemini-dir` is required. `1.5.29` still honours `_meta.antigravity.eagerMcpServers`.
Automated tests verify the compatibility identity on live/replay/login/probe requests and exact dispatch of synthetic
mixed-provider catalogs. Packaged model-selection source from `1.2.1` through `1.5.2` establishes the upstream filtering
and client-identity gate; it does not prove an authenticated account's catalog or model execution.

The earlier bounded authenticated ACP probe against package `1.0.0` verified only the generic sub-agent projection
described above; that observation was not rerun since.
Native Linux/Windows installation, authenticated discovery-session creation/resume, full ordinary
session/image/history flows and the final cumulative L1–L5 matrix remain unverified. Missing test infrastructure is a
blocked result, not a pass.

The implementation plan was retired under the owner's
[explicitly accepted verification reduction](../.plan/completed/antigravity-harness/PLAN.md).
The recorded gaps remain unverified; retirement is not a full L5 sign-off.

- [Capability matrix and per-harness login support](HARNESS_CAPABILITIES.md)
- [Architecture and ownership](ARCHITECTURE.md#antigravity-boundaries)
- [Runtime activation and setup](regression/antigravity-descriptor-and-setup.md)
- [Personal authentication](regression/antigravity-personal-authentication.md)
- [Regression catalog](regression/README.md)
