# Full Disk Access in setup (macOS desktop and command-line bridge), phase 1

## Goal

Give Full Disk Access (FDA) its own screen in the macOS desktop first run, and
frame it as what it is for: **so your agents can work, even when you're on your
phone.** Agents open folders like Desktop, Documents, Downloads and iCloud
Drive as they work. Without FDA, macOS stops them with a privacy prompt on the
Mac, and someone driving the session from the phone can't answer it.

Today the first run asks in one line under the AI picker, framed as "so Sesori
can find all your projects" (step 6c of first-run-opening, #3479). That line
stays until this ships, and this plan replaces it.

## Status

Steps 1 to 4 shipped. Step 5 is partly done: the desktop cells passed in
virtual Macs and C2 in a sandbox, while C3 and parts of P1, P3 and P4 are
not tested (see the results below its matrix). Also not yet seen in a release
build: the step texts that follow the macOS version (#3678). The plan stays
active for those and for phase 2.
Mocks are on the
branch `proposal/full-disk-access-setup`, which is never merged. The terminal
wording is settled (the final short set in step 3), and so is the `Info.plist`
purpose-string wording: the user picked set A, which #3501 shipped.

## Decisions (2026-12-20)

- **D1. Option (b): skippable.** The screen is strongly recommended and has a
  **Not now** skip. It never blocks, which keeps desktop-ux D9's "never
  block". Option (a), required, was declined.
- **D2. Wording: draft 2** ("Keep agents going while you're away"), including
  its skip label **Not now**, its note "You can turn it on later in Settings ›
  Bridge." and its granted state. The skip label is "Not now" everywhere.
- **D3. Remove the step-6c line.** The first-run picker's one-line ask
  (`sesoriFirstRunFileAccess`) goes away in step 2.
- **D4. Unknown skips the screen.** An `unknown` probe result goes straight to
  the picker.
- **D5. Info.plist folder purpose strings are added** in step 2 (decided by
  Sesori). The user picked wording set A, which #3501 shipped.
- **D6. The phone gets the Settings › Bridge row plus a one-time home banner.**
  Both are phase 2.
- **D7. The command-line setup asks too** on macOS, skippable, as its own small
  phase-1 step (step 3). It touches only the bridge, not the installer.

## Decisions (2026-12-27)

- **D8. Keep asking for Full Disk Access.** The user: "no. full system access is
  what I want to request." The idea of asking for three folders instead is
  dropped.
- **D9. The steps follow the macOS version** (`FullDiskAccessSteps`), in the
  setup screen, the docked card, the Settings row and the terminal. On 27.3 and
  later Sesori is never in the list by itself (tested on 27.3.1): the user adds
  it with +, picks "Bypass System Protections" and passes a red warning. Below
  27.3, or when the version can't be read, we don't know whether Sesori is
  listed, so the steps cover both. Remote Login keeps its own switch and text.
  This replaces the step wording quoted further down.

## Prior decisions this builds on

- **desktop-ux D9** (`.plan/completed/desktop-ux/PLAN.md:194-204`, shipped):
  "Ask for Full Disk Access upfront, explain why, never block." It added the
  `FileAccessPermission` capability (`check()` returns granted, denied, unknown
  or unsupported, plus `openSystemSettings()`), a `FileAccessCubit` that
  re-checks when the window gets focus, a home-pane card with Open System
  Settings and Not now (put away for this run only, nothing persisted), and a
  status row under Settings › Bridge › This computer.
- **first-run-opening 6c** (`.plan/completed/first-run-opening/PLAN.md:284-314`,
  shipped in #3479 and #3482): the one-line ask in the picker, and the bridge
  falling back to the projects the AI tools know when FDA is missing.
- **Relationship:** option (b) is D9 **moved into the wizard** as a dedicated
  screen. It keeps "never block". It also keeps the reminder that already
  comes back on every launch, because Not now has only ever lasted one run.
  Option (a) **reverses the user's D9 decision "never block"** for the first
  run.

## Current behaviour (origin/main 324bebabc3)

Desktop:

- Detection is `IoFileAccessPermission`
  (`client/desktop/lib/core/platform/io_file_access_permission.dart:27-40`).
  It opens `/Library/Application Support/com.apple.TCC/TCC.db` read-only.
  Success means granted, EPERM or EACCES means denied, anything else is logged
  and means unknown. Off macOS it returns unsupported. No prompt is raised.
- `openSystemSettings()` launches
  `x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles`
  (same file, `:43-49`).
- `FileAccessCubit`
  (`client/module_desktop_core/lib/src/cubits/file_access/file_access_cubit.dart:12-53`)
  checks once at creation and again on every `WindowHostState.focused`, so a
  grant is **detected live** when the user comes back from System Settings,
  provided the app's own probe sees it without a relaunch. `dismiss()` lasts
  one run (`file_access_state.dart:3-5`, where `showPrompt` means denied and not
  dismissed). The cubit is app-wide and not lazy (`client/desktop/lib/app.dart:89-92`).
- The first run's ask: `desktop_sesori_screen.dart:215-217` (asks only when
  `showPrompt` is true and the window views this Mac's own bridge),
  `:312-321` (passes `fileAccess` to `SesoriFirstRunView`), and
  `sesori_first_run_view.dart:21-24` and `:224-233`, plus the `_FileAccessAsk`
  widget at `:265-313`. The copy is `sesoriFirstRunFileAccess`
  (`app_en.arb:3605`).
- The docked card, `desktop_file_access_card.dart:11-52`, shown at
  `desktop_sesori_screen.dart:431` on every surface except the first run. Its
  copy is at `app_en.arb:10-18`.
- The settings row: `desktop_settings_modal.dart:814-829`. It shows
  granted, denied or unknown, and a tap opens System Settings.
- What the code assumes about relaunching: the card's copy says "restart the
  local bridge after granting access". Nothing restarts automatically, and
  the probe itself assumes the running app sees a grant.

Bridge:

- `HomeFolderAccessRepository.isOpen()`
  (`bridge/app/lib/src/repositories/home_folder_access_repository.dart:44-61`)
  runs the same TCC.db probe **on every call**. It is always open on Linux
  and Windows.
- `SesoriSetupService` checks it when a pick sets up the orchestrator
  (`sesori_setup_service.dart:451`). Without access, the first-run guidance
  lists only the folders of recent outside sessions, outside the gated folders,
  and never walks home.
- The gated-folder guard (#3482): `isBehindGate`, `safeLocalPath` and `mayRead`
  (same file, `:63-77`) keep the bridge's *own* reads (catalog import, known
  project folders, diagnostics) out of Desktop, Documents, Downloads, iCloud
  and `/Volumes` while FDA is missing.
- **Agents are not guarded.** A harness CLI the bridge spawns, such as
  `claude`, `codex` or `opencode`, that touches `~/Documents/x` raises the native
  TCC prompt for the responsible app (Sesori.app when it is supervised, the
  terminal when the bridge runs standalone). The prompt holds that process until
  someone clicks on the Mac. From the phone the session just stalls. This is the
  problem the screen solves.
- The phone already receives the flag: `HealthResponse.filesystemAccessDegraded`
  (`shared/sesori_shared/lib/src/models/sesori/health_response.dart:22-27`) is
  set from `BridgeDiagnostics.checkFilesystemAccess()` **once at bridge
  startup** (`bridge_runtime_runner.dart:860-875`, `health_repository.dart:17`).
  No client UI reads it today; only tests construct it.

Distribution: Developer ID, notarized, stapled DMG, not sandboxed, not on the Mac App Store
(`client/desktop/macos/Runner/Release.entitlements`, desktop-distribution D3).
`Info.plist` has no `NSDesktopFolderUsageDescription`,
`NSDocumentsFolderUsageDescription` or `NSDownloadsFolderUsageDescription`, so
the prompts agents hit show macOS's generic text.

Platforms: only macOS has this gate. Windows has no per-folder consent prompts.
Its nearest feature, Defender Controlled Folder Access, is off by default and
blocks writes silently with a toast instead of holding the process, so a setup
step can't help there. Linux ships as DEB, RPM and AppImage with no
Flatpak or Snap confinement, so it has no gate either. The screen is macOS only:
`FileAccessStatus.unsupported` already marks the other platforms.

## Phase 1: the desktop screen and the command-line ask

Plan steps:

1. 🌱 **Plan.** This file. No code.
2. ✅ ⚙️ **[full-disk-access-setup] Full Disk Access gets its own first-run screen on macOS [step 2/5]** (#3501)
3. ✅ 🌿 **[full-disk-access-setup] The command-line bridge asks for Full Disk Access on macOS [step 3/5]** (#3502).
   Deviations from the text below: over SSH it points at Sharing › Remote Login › Allow full disk access for remote
   users and asks nothing; the terminal text is the final short set (see the account-and-onboarding regression doc);
   auth returns an explicit interactive-login flag; Ctrl+C at the question exits.
4. ✅ 🌱 **[full-disk-access-setup] Regression docs for Full Disk Access in setup [step 4/5]** (#3504)
5. 🌱 **[full-disk-access-setup] Verify and retire [step 5/5]** (partly done; see its results)

Steps 2 and 3 touch different files (client and bridge), so they can run in
parallel.

### Step 2 in detail

**Where it sits.** The desktop first run, which is the "wizard", runs as login
(`AuthGate`), then the picker (`SesoriHomeSurfaceFirstRun`), then "Getting
‹tool› ready", then the opening chat. The new screen goes **before the picker**,
inside the `SesoriHomeSurfaceFirstRun` branch of `desktop_sesori_screen.dart`.
It has to come first, because the pick's setup decides whether Sesori scans home
or only uses what the AI tools know. The screen shows when all of these hold:

- the surface is the first run and no pick is setting up (`setup` is not
  `SesoriFirstRunSettingUp`, matching today's ask, which hides once a pick
  starts), so a late `denied` never replaces "Getting ‹tool› ready";
- the window views this Mac's own bridge (`viewsThisComputer`, the condition
  the ask uses today);
- the status is `denied` and the user hasn't skipped it this run, **or** the
  status turned `granted` after being `denied` this run and the user hasn't
  continued.

`unknown` and `unsupported` go straight to the picker: Sesori never gates on a
probe it can't read. Otherwise the picker shows as today. `unknown` is also
the cubit's state before its first check. Because the cubit is created eagerly
at app start, that check finishes long before the first run appears after
login. If `denied` does arrive while the picker is up and no pick has started,
the screen takes over, which is acceptable and covered by a test.

**Screen content** (see the mocks): an icon tile, a title, a body, a card with
three steps (Open System Settings › Privacy & Security › Full Disk Access; turn
on Sesori; come back here), then the primary **Open System Settings**, the
link **Not now**, and the quiet note "You can turn it on later in Settings ›
Bridge." In the granted state the icon
turns into a success tick, with a title, one line, and **Continue**. It uses the
first-run column (`SesoriFirstRunView.maxWidth`, top-aligned, the same padding)
and the `PregoStagger` reveal, so it reads as the same wizard.

**Files:**

- `client/module_desktop_core/lib/src/cubits/file_access/file_access_state.dart`:
  add `required final bool deniedThisRun`. It is sticky: set once any check
  this run returns `denied`, and never reset for the rest of the run. Add
  `bool get showsSetup => !dismissed && (status == FileAccessStatus.denied || (status == FileAccessStatus.granted && deniedThisRun));`.
  The surface and computer conditions stay in the shell. `showPrompt` is
  unchanged.
- `file_access_cubit.dart`: `refresh()` and `dismiss()` carry `deniedThisRun`
  into every state they emit (the `required` parameter enforces it).
  `refresh()` sets it on `denied`. Not now and Continue both call the existing
  `dismiss()`. No new methods.
- New `client/desktop/lib/features/sesori/desktop_file_access_setup_view.dart`:
  a stateless view taking `granted`, `onOpenSettings`, `onNotNow` and
  `onContinue` (named, required). Desktop only, because only the desktop asks.
- `desktop_sesori_screen.dart`: the first-run branch picks the setup view or
  the picker. It drops the `fileAccess:` argument.
- `client/module_app_ui/lib/src/features/sesori/sesori_first_run_view.dart`:
  **cleanup**, now obsolete: remove `SesoriFileAccessAsk`, the `fileAccess`
  parameter, `_FileAccessAsk` and its `PregoAnimatedSize`. Update
  `client/app/lib/features/sesori/sesori_home_screen.dart:234`.
- `app_en.arb` plus the regenerated localizations: add the new strings
  (`desktopFileAccessSetup*`), remove `sesoriFirstRunFileAccess`, and reword
  `desktopFileAccessDescription` (the docked card) to the agent and phone
  framing, dropping "This is optional". Keep `desktopFileAccessOpenSettings`
  and `desktopFileAccessNotNow`.
- Tests: `file_access_cubit_test.dart` (`deniedThisRun` across denied, then
  granted, then dismiss; unknown never sets it),
  `desktop_sesori_screen_test.dart` (denied first run shows the screen; Not now
  shows the picker and keeps the card away this run; denied then granted shows
  the granted state and Continue leads to the picker; Not now followed by a grant
  keeps the picker, with no granted state; a pick that is setting up keeps
  "Getting ready" even when `denied` arrives; `unknown` followed by `denied`
  before a pick shows the screen; unknown, unsupported and another computer's
  first run go straight to the picker), and
  `sesori_first_run_view_test.dart` (remove the ask cases).

- `client/desktop/macos/Runner/Info.plist`: add `NSDesktopFolderUsageDescription`,
  `NSDocumentsFolderUsageDescription` and `NSDownloadsFolderUsageDescription`
  (D5). These are the texts macOS shows in the prompts that agents still hit
  after Not now. The wording waits on the user's pick (see "Info.plist purpose
  strings" below), and the PR ships the recommended draft.

**Not changed:** the probe, the deep link, the settings row, the bridge, the
wire. There is no new persisted state.

**Relaunching after a grant.** Two different processes are involved:

- The **app's own probe** flips when the window regains focus. If it doesn't
  (macOS sometimes says "Sesori may not be able to access files until it's
  quit"), the screen stays on the ask. macOS's own dialog offers **Quit &
  Reopen**. That goes through the normal quit path, and on reopen the probe
  reads granted, so the picker shows directly with no granted state. That is
  acceptable.
- The **running bridge and the agents it spawns.** `isOpen()` is re-probed per
  call, so a pick's setup sees what the bridge process sees. Whether a bridge
  started before the grant, and its new child processes, see the grant without a
  restart is **unverified**. It is checked in the matrix (cell P3). If they
  don't, a small follow-up has the granted state's Continue restart the local
  bridge. The restart policy goes in a `module_desktop_core` service over the
  existing bridge process control, and the view calls one cubit method, so the
  shell holds no cross-cubit logic. The granted line then says so. The phone's health flag stays stale
  until a bridge restart either way, which only matters for phase 2.

**Analytics:** none new. A Not now or grant funnel needs a decision from the
analytics plan, so it is out of scope.

**Complexity budget:** one new in-memory field (`deniedThisRun`) is justified,
because without it the granted state can't be told from "was always granted".
No persisted fields, timers, subscriptions or wire changes. Deliberately not
added: a skip flag persisted across launches (the card already returns every
launch), a polling timer while System Settings is open (focus re-check is
enough), an in-app relaunch (macOS offers Quit & Reopen), and a bridge
change.

**Size:** about 350 to 450 changed lines, with roughly half of that tests and
the l10n regeneration.

**PR body summary:**

- Complexity: ⚙️, because of a new view, a new cubit field, and removing the
  old ask across two packages.
- Risk: the first-run flow on macOS. A wrong condition could hide the picker
  (that is what the unknown→picker and other-computer cases guard against).
- Expected result: on a Mac without FDA, the first run opens on the FDA screen;
  Not now goes to the picker; a grant shows "You're all set" and then the
  picker. No database or wire change.

### Step 3 in detail: the command-line bridge

**Today.** `sesori-bridge` run in a terminal (standalone; `isSupervised` is
false, `bridge_cli_options.dart:32`) works like this:

- On a first run, or when the stored tokens are invalid,
  `BridgeRuntimeAuthService.ensureAuthenticated()` asks for a login method
  on stdin (`bridge_runtime_auth.dart:24-45`, called at
  `bridge_runtime_runner.dart:610`).
- Startup diagnostics then call the same silent probe,
  `HomeFolderAccessRepository.isOpen()`, opening
  `/Library/Application Support/com.apple.TCC/TCC.db`
  (`bridge_runtime_runner.dart:860-875`, `bridge_diagnostics.dart`).
- Without access, it only writes `Log.w("... the application or terminal
  running the bridge may need Full Disk Access ...")`. There is no ask, nothing
  opens, and the wording isn't the agent framing.
- So **detection already exists** on the command line. Only the message and the
  offer to open System Settings are new.
- There is no Sesori-made service or launchd install: `install.sh` only
  installs `~/.local/share/sesori/bin/sesori-bridge` and a symlink in
  `~/.local/bin`. A service is something a user wraps around it themselves.

**Who needs the grant.** macOS grants FDA to the *responsible* process, so the
answer depends on how the bridge runs:

| How it runs | Gets the grant | Detected by |
|---|---|---|
| In a terminal app (Terminal, iTerm2, Ghostty, the VS Code terminal…) | That terminal app. It must be quit and reopened, then the bridge restarted | stdin and stdout are TTYs, and no `SSH_CONNECTION` |
| Over SSH | `sshd-keygen-wrapper` (`/usr/libexec/sshd-keygen-wrapper`, the Remote Login service) | `SSH_CONNECTION` is set |
| As a user's own launchd agent, `nohup`, or anything without a TTY | The binary itself, `~/.local/share/sesori/bin/sesori-bridge`. It is signed with the Developer ID, so the grant survives updates | stdin is not a TTY |

The probe answers correctly in every case, because it runs inside the process
whose grant matters. Only the instructions differ.

**What it does:**

- **macOS, standalone, `isOpen()` false, interactive (TTY), right after an
  interactive login in this run** (the user is at the keyboard and has just
  answered the login prompt): print the explanation block for the case, then
  `Open System Settings now? [y/N]`.
  - `y` runs `open "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles"`
    through the existing `open` process call (as `login_oauth_service.dart:28`
    does).
  - Enter, anything else, or EOF skips.
  - This is the only wait, and it happens only where a login prompt has just
    waited anyway.
- **Every other macOS standalone start without access** (a restart with
  stored tokens, SSH without a fresh login, no TTY or a service) prints one
  short line, then carries on. No prompt, never a wait.
- **Supervised (desktop) bridges and Linux/Windows:** unchanged. The desktop
  screen owns the desktop case, and `isOpen()` is always true off macOS.

**Files:**

- `bridge/app/lib/src/persistence/bridge_diagnostics.dart`: the case-aware
  text, and returning which case applies.
- A small `FullDiskAccessPromptService` in `bridge/app/lib/src/services/`,
  using the existing `TerminalPromptApi` (`isInteractive`, `readLine`) and a
  System Settings opener in `api/`.
- `bridge_runtime_runner.dart`: calls it after diagnostics, passing whether this
  run logged in interactively.
- Tests for each case: interactive after login with y, with Enter and with EOF;
  a restart; SSH; no TTY; supervised. Each checks the text and that `open` is
  called only on y.

The installer is not touched. Size: about 150 to 250 lines, half of them
tests. Complexity 🌿: one service, no state, no wire change.

### Step 4: regression docs

Update `docs/regression/sesori-home-and-first-run.md:95-104` (the ask becomes a
screen before the picker) and `docs/regression/desktop-bridge-supervision.md:202-204`
(the card's new copy). For step 3, add the command-line ask and the reminder
line to `docs/regression/account-and-onboarding.md`, next to the command-line
login. `projects-and-sessions.md:68` and `sesori-mcp.md:159` are unchanged.

### Step 5: verification matrix

Device checks run only on a headless iOS simulator, and this phase has no phone
change, so it has no simulator cell. A macOS desktop screen can't be shown on
the simulator. The repo's local-testing rules forbid launching a macOS desktop
debug build from an agent because of keychain prompts, and agents must not
change the real TCC settings. So:

| Cell | Level | Who | Check |
|---|---|---|---|
| U1 | L1 | agent | `file_access_cubit_test` cases above |
| W1 | L2 | agent | `desktop_sesori_screen_test` cases above |
| W2 | L2 | agent | Light and dark renders of the screen (ask, Not now, granted) at 1100×780, attached to the PR. These are review images, not CI goldens: the repo has no golden baselines, and macOS and Linux runners render text differently |
| B1 | build | agent | `flutter build macos --release` in the worktree compiles. It is not launched |
| P1 | packaged | user, after merge | Install the signed internal build on a Mac without FDA for Sesori. The first run opens on the screen, and Open System Settings lands on Privacy & Security › Full Disk Access |
| P2 | packaged | user | Turn Sesori on, then come back: the screen shows "Full Disk Access is on" without a relaunch, or else macOS offers Quit & Reopen and the reopened app shows the picker |
| P3 | packaged | user | After P2 with no relaunch, pick a tool and ask the agent from the phone to list `~/Documents`: no prompt appears on the Mac. If one does, apply the bridge-restart fallback in a follow-up and re-run |
| P4 | packaged | user | Not now: the picker shows, the docked card returns after the next launch, and the settings row says "Not granted" |
| C1 | L2 | agent | Step 3's bridge unit tests for each case |
| C2 | L3 | agent | A sandboxed command-line bridge (`env -i`, isolated HOME, the l3-sandbox) run under `sandbox-exec`, which refuses the TCC.db read the way first-run-opening's matrix did, with a fake `open` on PATH. In a TTY after login, `y` calls the fake `open`. With no TTY, it prints one line and doesn't wait |
| C3 | packaged | user | Real Terminal on a Mac without FDA for it: the prompt opens the right pane. After granting and reopening Terminal, the line is gone |

Results so far (2026-12-24 to 2026-12-30; virtual Macs with macOS 27.0 and 27.3.1, system protection on):

| Cell | Result |
|---|---|
| U1, W1, C1 | Pass, automated tests in CI |
| W2 | Done, renders in #3501 |
| B1 | Covered by the signed internal build used for P1 |
| P1 | Partial: the first run opens on the screen, but on 27.3.1 the button lands on Privacy & Security with Full Disk Access in the list, not on the Full Disk Access page itself |
| P2 | Pass: noticed without a relaunch, with macOS's "Later" chosen |
| P3 | Partly: with the grant, agents under the app's own bridge read protected folders (on the user's Mac). Not tested: asking from the phone, with no relaunch after the grant |
| P4 | Partly: the picker shows, and the card returns after an app restart. Not tested: the settings row saying "Not granted" |
| C2 | Pass (2026-12-30, bridge from `9b655b46`, macOS 27.0, own login server, relay and data, a fake `open`): in a terminal after a new login, the explanation and "Open System Settings now? [y/N]" appear. `y` calls `open` with the Full Disk Access address, `n` doesn't. A terminal that is already signed in gets one line and no question. Without a terminal it prints one line and doesn't wait |
| C3 | Not tested. Only the System Settings steps for Terminal were walked through on 27.3.1, not the bridge's question there nor the line being gone afterwards |

P1 to P4 run on the user's Mac after merge, under the rule "merge, then ask the
user to try". They aren't a reduction: an agent can't change TCC, so no
lower level could prove them.

### Cleanup assessment

Phase 1 removes `SesoriFileAccessAsk`, `_FileAccessAsk`,
`sesoriFirstRunFileAccess` and their tests, which the screen makes obsolete.
`HealthResponse.filesystemAccessDegraded` stays: phase 2 uses it.

## Declined: (a), required

Kept for the record. The user picked (b) on 2026-12-20.

- The screen has no Skip. It shows **Check again** (`FileAccessCubit.refresh()`),
  a managed-Mac note, and the Settings link (to switch computers or sign out),
  so nobody is trapped.
- `showsSetup` ignores `dismissed` on the first run.
- `unknown` still goes to the picker, so Sesori never locks a user out on a
  probe it can't read.
- Revocation after setup does **not** block (see the risks below). The card and
  the settings row cover it, as in (b).
- Tests: add "no way past without a grant", and "unknown passes".

## Options and risks

| | (a) Required | (b) Recommended + Skip for now |
|---|---|---|
| Prior decision | **Reverses D9 "never block"** for the first run | Keeps D9; moves it into the wizard |
| App Store / notarization | No issue: Developer ID notarization has no UI review. (If Sesori ever went to the Mac App Store, the sandbox already rules out this host-tool model, per desktop-distribution D3.) | Same |
| Trust | A hard ask for the broadest permission macOS has, before the user has seen any value. Asking for everything before anything can read as a red flag | Explains it and lets the user decide. Lower trust cost |
| Drop-off | Everyone who won't or can't grant leaves at step 2 of the first run | Users who skip still reach the product, with the prompt risk |
| Managed or enterprise Macs | Changing FDA needs an admin password, and MDM can lock it. Standard users **can't** grant it and would be locked out entirely unless the escape hatch is to use another computer | Skip works, and agents hit prompts as today |
| Revocation later | Detected on window focus (desktop). Blocking a running setup mid-use would strand sessions driven from the phone, so even (a) should only show the card and the row then, which makes "required" true only at setup | Card and row, as today |
| Relaunch to take effect | Being stuck on "waiting" because the probe needs a relaunch is a dead end under (a). It needs Quit & Reopen to work, or the user is stuck | A slow grant is harmless: the user can Skip |
| Unknown probe result | Must not block, or a probe bug locks everyone out | Not affected |

**Recommendation: (b).** The prompt problem is real but can be recovered from
(Skip, the reminder, and the later phone row), while (a) loses managed-Mac and
cautious users for good and reverses a settled decision.

## Wording (draft 2 chosen; drafts 1 and 3 kept for the record)

Baseline, as shipped:

- Docked card: title "Full Disk Access"; body "Sesori runs coding agents on
  your behalf. macOS folder prompts can pause them while you're away. Full Disk
  Access lets Sesori and its agents access protected files without those
  prompts. This is optional; restart the local bridge after granting access.";
  buttons "Open System Settings" and "Not now".
- First-run line: "Allow Full Disk Access so Sesori can find all your projects.
  Without it, Sesori starts from the ones your AI tools know."
- Settings row: "Protected files are accessible", "Not granted — folder prompts
  may pause agents", or "Access could not be confirmed".

All drafts share the steps card ("Open System Settings › Privacy & Security ›
Full Disk Access." / "Turn on Sesori. macOS may ask for your password." /
"Come back here. Sesori notices on its own.") and the primary button "Open
System Settings", which is System Settings' own name.

**Draft 1:** says what agents do and why the phone can't help.

- Title: "Let your agents work in any folder"
- Body: "Agents open folders like Desktop, Documents and Downloads as they work.
  Without Full Disk Access, macOS stops them with a prompt on this Mac, and you
  can't answer it from your phone."
- Skip (b): "Skip for now". Note: "Agents may stop at macOS prompts until it's
  on. Sesori will remind you."
- Secondary (a): "Check again"
- Granted: "Full Disk Access is on" / "Your agents can work in any folder, even
  when you're on your phone." / "Continue"

**Draft 2, chosen (D2):** leads with being away.

- Title: "Keep agents going while you're away"
- Body: "When an agent opens a protected folder, macOS asks on this Mac. If
  you're on your phone, nobody can answer, and the agent waits. Full Disk Access
  lets it carry on."
- Skip: "Not now". Note: "You can turn it on later in Settings › Bridge."
- Secondary (a): "I turned it on"
- Granted: "You're all set" / "Agents won't stop for folder prompts any more." /
  "Continue"

**Draft 3:** names the setting first, the plainest.

- Title: "Turn on Full Disk Access"
- Body: "Sesori runs AI agents on this Mac. Full Disk Access lets them open the
  folders your tasks need without macOS pausing them for permission."
- Skip: "Skip". Note: "Without it, agents can pause at macOS prompts."
- Secondary (a): "Check again"
- Granted: "Full Disk Access is on" / "Agents can open any folder without
  stopping to ask." / "Continue"

The managed-Mac note for (a), in every draft: "Can't turn it on? Your
organisation may manage this Mac. Ask your admin, or use Sesori on another
computer."

The drafts make no privacy claim beyond the locked first-run privacy line
(`sesoriFirstRunPrivacy`), so they never imply that nothing leaves the Mac.

## Mocks

These are on `proposal/full-disk-access-setup` (never merged), in
`client/desktop/test/proposal/full_disk_access_setup_mock_test.dart` and
`client/module_app_ui/test/proposal/full_disk_access_phone_row_mock_test.dart`.
They are composed from the real Prego components with the real desktop and
phone themes and fonts. The setup view doesn't exist yet, so it is a faithful
composition, not production code.

## Info.plist purpose strings (wording pending; step 2 ships the recommended set)

These are shown inside macOS's own prompt, under "“Sesori” would like to access
files in your Desktop folder."

- **Set A (recommended):** "An agent you started is working with files in your
  Desktop folder. Turn on Full Disk Access in System Settings so agents don't
  stop here." The same text names Documents and Downloads in the other two.
  It explains why, and points at the lasting fix.
- **Set B:** "Sesori's agents need your Desktop folder for a task you asked
  for." The same for Documents and Downloads. Shorter, with no fix.
- **Set C:** "Lets the agents Sesori runs open files in your Desktop folder."
  The same for Documents and Downloads. Neutral, like a permission label.

## Terminal strings (wording pending; step 3 ships the recommended set)

The `[y/N]` line, and the one-line reminder on starts without the ask.

- **Set A (recommended):** draft 2's framing, naming who gets the grant.
  ```
  Full Disk Access is off for <subject>.
  When an agent opens a folder like Desktop or Documents, macOS asks on this Mac.
  If you're on your phone, nobody can answer, and the agent waits.
  Turn it on in System Settings › Privacy & Security › Full Disk Access, then <restart>.
  Open System Settings now? [y/N]
  ```
  Reminder line: `Full Disk Access is off for <subject>: agents may wait at macOS prompts. See System Settings › Privacy & Security › Full Disk Access.`
  - Terminal: `<subject>` = "your terminal app", `<restart>` = "quit and reopen the terminal and start sesori-bridge again"
  - SSH: `<subject>` = "Remote Login (sshd-keygen-wrapper)", `<restart>` = "start sesori-bridge again"
  - No TTY: `<subject>` = "sesori-bridge (~/.local/share/sesori/bin/sesori-bridge)", `<restart>` = "restart it"
- **Set B:** shorter, in the coordinator's form, with no `[y/N]` (Enter skips, `o` opens):
  `Grant Full Disk Access to <subject> in System Settings › Privacy & Security, so agents don't wait at macOS prompts. Press o to open it, or Enter to skip.`
- **Set C:** print only, with no question at all on any start. It is the
  simplest, but the user has to find the pane themselves.

## Later phases (rough)

- **Phone row: "Full Disk Access is off" on ‹computer›** in Settings › Bridge,
  first in the computer's rows, next to "Restart to update", which is the same
  kind of "do this on your computer" row. It shows a warning dot, and a tap
  opens a sheet of steps to do on the Mac. Nothing opens on the phone. The data
  is already on the wire (`HealthResponse.filesystemAccessDegraded`), which is
  never set off macOS, so no platform check is needed. Mocked on the proposal
  branch.
- **One-time home banner on the phone** (D6): above the home chat on the
  phone, shown once per computer while that computer reports
  `filesystemAccessDegraded`. A tap opens the same steps sheet as the Settings
  row. It is gone for good once tapped or dismissed, or once access is granted.
  The Settings row stays for as long as access is off.
- **Make the health flag live:** read `isOpen()` per health request instead of
  the startup snapshot, so the phone row clears without a bridge restart and
  revocation shows up on the next reconnect. This is a small bridge-only change.
- **Revocation while running:** when an agent hits EPERM in a gated folder, the
  bridge sends one notice into the session ("macOS blocked ~/Documents: Full
  Disk Access is off on ‹computer›"). This needs a review of where agent errors
  surface.
- For a command-line bridge on macOS, the phone row's steps name that case's
  subject (the terminal app, Remote Login, or the binary) instead of Sesori.

## Open questions for the user

Answered 2026-12-20: (b), draft 2, Info.plist strings added, phone row plus a
one-time banner, and the command-line ask. Still pending, on a later page:

1. The Info.plist purpose-string set (A, B or C). We recommend A.
2. The terminal string set (A, B or C). We recommend A.

## Material risks and accepted gaps

- **Relaunch behaviour is unverified** (cell P3). The fallback is known and small.
- The agents' prompts are not intercepted. Phase 1 only makes a grant more
  likely. Evidence level: an ordinary reachable flow (any task in Documents from
  the phone).
- The renders are not CI goldens (see W2).

## Plan review

An architecture plan review (a sub-agent using `architecture-plan-review`) on
2026-12-20 returned "accept with fixes". The fixes are applied: no screen while
a pick sets up, the two meanings of `unknown`, `deniedThisRun` wording, the
restart fallback placed in `module_desktop_core`, and the Skip-then-grant test.
The revised text was not re-reviewed.
