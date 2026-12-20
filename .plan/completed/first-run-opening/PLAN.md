# Sesori 2.0 first run: the calmer opening, phase 1

## Goal

Make Sesori's first turn in a new user's chat calm and easy to follow. The
Halo ring is the one focal point, centred above the text. Sesori's lines arrive
one at a time while the ring "speaks". The user gets one question at a time,
then one concrete thing to do, and the composer comes last. Once the user acts,
the ring docks into the header. Light and dark, with reduced motion respected,
on phone and desktop.

This builds on the first-run-halo plan (phase 1, steps 1–9 merged). That plan
left one seam: no first-run screen renders Sesori's first message. The opening
lives in the chat the hand-off opens, so it drops into that seam without
changing any first-run screen's role.

Design source (outside the repo): the first-run proposal, round 4 (state
frames, reveal storyboards and clips, light, dark and reduced motion). The
prototype is `client/app/lib/proto_first_run/opening_v4_main.dart` on the
branch `proposal/first-run-opening-calm`. Use it as a reference to port from,
never merge it. The smoother speaking motion and the no-AI state mocks are on
`proposal/first-run-no-ai-state`, which is also never merged.

## Decisions (final, 2026-12-17)

- **Build the opening** as round 4 mocks it: the ring centred at 80 pt above the
  text, one sentence at a time, then one primary action with "Other ideas"
  behind a quiet control, then the composer. The words are plain ("unfinished
  changes from yesterday", "a helper"), not "CI failing on main" or "pull
  requests".
- **"Learn from your past sessions?" stays in the opening.** The user chose
  this against our recommendation to move it after the first helper reports,
  so it is settled. Today the bridge's first-run guidance asks it as a question
  page. The opening shows that page as one inline card with one-tap answers, in
  the order the orchestrator asks it.
- **The ring docks into the header, small (26 pt),** as soon as the user acts:
  a tap on the offer or on any answer, or a first message. The chat gets its
  full height back.
- **Smoother speaking motion before release.** Round 4's motion pulses once
  per word (about 7 times a second) and bends the ring with a fast five-lobe
  wave. The user called it "very jarring". The replacement is a damped
  envelope: it rises over 0.4 s as a line starts, sways slowly (about one swell
  a second, ±15 %) while the line streams, and settles over 0.7 s after it. The
  wave keeps only the two broad lobes at half the depth and turns 2.5 times
  slower, and the glow lifts about half as much. Its PR shows a before/after
  clip. These values are the proposal on branch
  `proposal/first-run-no-ai-state` and only a starting point: step 2 waits for
  the user's answer on question page `question-page-c01d6fb7e27da51eeeaab882fe41f67b`
  (yes, yes with tweaks, or no) and builds what that answer says.
- **OpenCode's free-tier wording** ("Free models. No account needed.") is
  checked against opencode.ai again before the step that ships it.
  first-run-halo checked it on 2026-12-17. Recheck within a week of release,
  and change the copy only if OpenCode changed.
- **The seam holds:** no first-run screen (connect, picker, getting ready)
  shows Sesori's first message. The picker already says "Hi, I'm Sesori.", so
  the orchestrator's opening does not greet again. It starts with what it
  found.
- **No-AI state keeps what ships:** the layout main has had since
  first-run-halo step 8 ("A5, round 5": best pick on the left; OpenCode above
  an "Other options" card on the right, which opens a bottom sheet on the phone
  and a menu on desktop). Round 4's two equal cards are not built. A note from
  the user on the round-4 review page may still change details; step 7 folds
  it in if one comes.

## Current behaviour (origin/main d80426cca8)

- **Picker:** `SesoriFirstRunView`
  (`client/module_app_ui/lib/src/features/sesori/sesori_first_run_view.dart`)
  shows the ring at rest (60 pt), "Hi, I'm Sesori.", two lines naming the
  computer, then one of four layouts chosen by `SesoriFirstRunChoice`
  (`client/module_core/lib/src/cubits/sesori_home/sesori_first_run_choice.dart`):
  nothing ready, installed but signed out, one ready, several ready. "Other
  options" is `_OtherOptionsCard` / `_OtherOptionsLine` →
  `showPregoBottomSheet` (phone) or a menu (desktop). Getting ready keeps the
  ring waiting. All of it renders at once, with no paced reveal.
- **Hand-off:** `FirstRunHandOff` (`client/app/lib/features/sesori/first_run_hand_off.dart`)
  settles `PregoHaloField` into the chat surface when `SesoriHomeSurface` turns
  from `firstRun` into `chat`. Desktop has a plain page.
- **Chat:** `_SesoriChatShell` in
  `client/app/lib/features/sesori/sesori_home_screen.dart` puts
  `SesoriHomeHeader` (`module_app_ui/.../sesori/sesori_home_chrome.dart`,
  "Sesori · ‹profile› ▾" via `_ProfileTitle`) over the orchestrator's session,
  built by `SesoriChatSession` (`client/app/lib/features/session_detail/session_detail_screen.dart`)
  with no header of its own. Desktop: `_SesoriChat` and `_SesoriToolbar` in
  `client/desktop/lib/features/sesori/desktop_sesori_screen.dart`. The empty
  transcript and the composer come from `session_detail_loaded_view.dart`
  (`showEmptyState`) and `session_detail_message_list.dart`. There is no ring
  in the chat.
- **First turn content:** `SesoriSetupService._firstRunGuidance`
  (`bridge/app/lib/src/services/sesori_setup_service.dart`) tells the new
  orchestrator to file one single-choice question page ("Learn from my past
  sessions" / "Start fresh") before it reads anything. On "Start fresh" it
  follows "How you work" (it asks what the user works on). The page shows up
  only in the Inbox tab (badge) and its sheet, not in the chat.
- **Ring:** `PregoPresence` (`client/module_prego/lib/components/presence/prego_presence.dart`,
  shader `client/module_prego/shaders/prego_presence.frag`) has the phases
  resting, waiting and arrived, and no speaking input. The first-run-halo plan
  left "speaking" for the opening on purpose.

## Steps

Titles use `<emoji> [first-run-opening] <description> [step x/9]`.

1. 🌱 **Plan.** This file and the tracker. No code.
2. 🌿 **The ring speaks, in Prego.** Waits for the user's motion answer on
   question page `question-page-c01d6fb7e27da51eeeaab882fe41f67b`. The values
   below are the proposal from `proposal/first-run-no-ai-state`, a starting
   point that the answer may tweak or reject. `PregoPresence` gains a
   `speaking` bool.
   The widget eases one 0..1 level towards it with one more
   `AnimationController` (0.4 s up, 0.7 s down, `PregoMotion` curves), and the
   shader adds the slow ±15 % sway. `prego_presence.frag` gets one `uVoice`
   uniform and takes the wave, line width and glow values from the decision
   above. It works at any `diameter`. At 26 pt it drops the wave and keeps only
   the glow lift, so a docked ring never wobbles. Reduced motion: no speaking
   motion at all, and the still frame stays. Design catalog gets "Presence →
   Speaking" (with the docked size) and its manifest entry, plus the
   `PregoMotion` token entries (durations and curves) that first-run-halo
   step 2 promised and never shipped; today the tokens appear only inside
   the Halo field preview. Widget tests: the
   level eases and stops ticking once settled, and reduced motion keeps it
   still. The PR carries the before/after clip from the proposal branch, plus
   the same clip from the real widget. Touches `module_prego`, `design_catalog`
   and `docs/regression/design-catalog.md`.
3. ⚙️ **The opening in Sesori's chat: layout and pacing (phone and desktop).**
   - **Whether the opening shows: one persisted flag per chat, plus "the
     chat already has a user message".** Counting page answers from the
     transcript doesn't work: an answer arrives as an assistant-side
     `SesoriNoticePagesAnswered` row, and `userMessagesBeforeOldest` counts
     only user messages, so a chat answered only by taps would open again. The
     simpler fix in the real code is a device-local flag, set the moment the
     user acts:
     - `SesoriOpeningRepository` (`client/module_core/lib/src/repositories/sesori_opening_repository.dart`),
       a copy of the `OpenSesoriProfileStore` pattern on `PersisterRepository`,
       with a `SesoriOpeningDoneKey(sessionId)` `BoolPersistenceKey` in
       `client/module_core/lib/src/foundation/persistence/persistence_keys.dart`;
     - `SesoriOpeningCubit` (`client/module_core/lib/src/cubits/sesori_home/sesori_opening_cubit.dart`),
       one per orchestrator chat. Its states are `unknown` (reading the
       flag), `opening` and `done`. `markDone()` writes the flag and flips to
       `done`. Every client-side action calls it: the user's first send from
       the composer, and any tap on a one-tap card (step 5);
     - the opening shows only while the cubit says `opening` **and**
       `SessionDetailState` has no user message, through a new read-only
       getter `hasUserMessage` (a loaded user message, or
       `userMessagesBeforeOldest > 0`). The second condition keeps chats that
       existed before this ships from opening again after the update.

     Accepted limit: the flag is per device, so a chat answered only by taps
     on one device can show the opening once on another. That device's first
     tap or send ends it.
   - **`streamsAssistantText`**, a second read-only getter on
     `SessionDetailState`
     (`client/module_core/lib/src/cubits/session_detail/session_detail_state.dart`):
     busy, and the streaming text isn't empty.
   - **A new `SesoriOpening`** (`module_app_ui/.../sesori/sesori_opening.dart`)
     shows while the opening is on. It lays out an 80 pt slot, centred above
     Sesori's lines, that the ring flies from in step 4. Until step 4 lands,
     the slot draws the ring itself, with `speaking` set to
     `streamsAssistantText`.
   - **Assistant text rows** fade and lift in one at a time (`PregoStagger`
     timing, `gentle`). Under reduced motion they use a 0.3 s fade with no
     lift. The "Sesori now runs on ‹harness›" divider stays as it is.
   - **The composer** fades in when the first turn goes idle, or when the first
     one-tap card shows, whichever comes first. A tap on the composer area
     before then focuses it at once, so no tap is swallowed.

   Files: `session_detail_state.dart` (getters and unit tests),
   `sesori_opening_repository.dart`, `persistence_keys.dart`,
   `sesori_opening_cubit.dart` (unit tests), the new view,
   `session_detail_loaded_view.dart` (only to let the opening own the empty
   state and the composer entrance in the Sesori chat), l10n, and widget tests
   per state.
4. ⚙️ **The ring flies to the header and docks (phone and desktop).** One ring
   per shell, above both the header and the transcript, so the flight is one
   widget with no hand-over:
   - **Phone:** `_SesoriChatShell` (`sesori_home_screen.dart`), with the
     docked slot leading `SesoriHomeHeader` before `_ProfileTitle`
     (`sesori_home_chrome.dart`).
   - **Desktop:** `DesktopSesoriView` around its `PregoTopBarOverlay`, with the
     slot before `_ProfileSwitcher` in `_SesoriToolbar`. The centred position is
     the chat column's centre, not the page's, because the side panel shares
     the row.
   - **How the opening reports:** `SesoriOpening` reports its slot through a
     new field on `SesoriChatActions`, which both shells already pass in. The
     report carries the session id and a `LayerLink`
     (`CompositedTransformTarget` on the 80 pt slot).
   - **What the host shows:** the ring only on the Chat tab, and only for the
     reporting session, so the cross-fade between two profiles' chats never
     shows two rings. Until that session's transcript has loaded, the host is
     in a third "unknown" state that draws no ring, so a return visit doesn't
     flash or fly.
   - **The flight:** it starts on a client-side trigger: `SesoriOpeningCubit`
     turning `done` on the user's first send or first one-tap card tap. It
     never waits for the bridge's "Your answers went to Sesori" notice, which
     can arrive only when the turn ends. The ring moves to the header at 26 pt
     over `PregoMotion.slow` (900 ms) with `PregoMotion.standardCurve`. After
     that it stays docked, at rest. Reduced motion: it fades out and fades in
     docked.

   Files: `sesori_home_screen.dart`, `sesori_home_chrome.dart`,
   `desktop_sesori_screen.dart`, `sesori_chat_actions.dart` and
   `sesori_opening.dart`. Tests: widget tests for the host states, and a layout
   test for the docked header at 1.5× and 2× text and at the desktop window's
   minimum width.
5. ⚙️ **One-tap card for the opening's own questions.** Only two pages become
   cards: the past-sessions question and the first offer. Every other page,
   contextual approvals included (for example moving an agent, with their
   intro and Reject), keeps today's Inbox path untouched. The client
   recognises the two pages by an explicit marker the bridge sets, not by
   their shape:
   - **Wire field (small):** `SesoriInboxPage` (`shared/sesori_shared/lib/src/models/sesori/sesori_inbox.dart`)
     gains `SesoriOpeningPage? opening`, a new enum with `pastSessions`,
     `offer` and `unknown` (`@JsonKey(unknownEnumValue: SesoriOpeningPage.unknown)`;
     never `@Default`). Null means an ordinary page. Older bridges omit it,
     which decodes as null. Regenerated in this step.
   - **Matching:** an exhaustive `switch` on `opening`. `pastSessions` and
     `offer` render the card. `null` keeps the Inbox path. `unknown` keeps the
     Inbox path and reports through `loge` to Sentry. No `else` or default
     branch.
   - The card shows while the chat has no user-typed message
     (`!hasUserMessage`), independent of the opening flag, because the offer
     page arrives after the first answer has docked the ring. It sits at the
     end of the transcript and shows the question, then its body (at most
     three short sentences, as the guidance already asks), then its options:
   - the first option is the one filled button (step 6 puts the suggested
     choice first);
   - any other options sit behind a quiet "Other ideas" disclosure that opens
     in place as rows.

   Wiring:
   - `SesoriChatActions` gains a `createPendingPageCubit({pageId})` factory.
     Both shells already build one: the phone's `_openPage` and the desktop's
     `createPendingPageCubit`.
   - The card creates its `PendingPageCubit` when it shows. That cubit's
     `InboxQuestionPageSource.lookup` opens the page on the bridge.
   - Until the cubit reaches `PageEditing`, the button shows loading. A tap is
     `setChoice` then `submit`.
   - A failure or a changed page shows on the card with a retry, so no tap goes
     unanswered.
   - Any tap also calls `SesoriOpeningCubit.markDone()`, which docks the ring
     (step 4).
   - Once the page settles, the card goes. The bridge's own "Your answers went
     to Sesori" row follows as it does today.

   Data comes from `InboxCubit` for the open profile. There is no new
   endpoint and no client persistence. A marked page that isn't one
   single-choice question is a bridge bug: it is reported and shown through the
   Inbox. Files: `sesori_inbox.dart` (plus generated files),
   `sesori_opening.dart` (the card), `sesori_chat_actions.dart`, both shells'
   wiring, l10n, and tests (including a contextual approval page that stays
   out of the chat).
6. 🌿 **First-turn guidance in the round-4 voice (bridge).** Rewrite
   `_firstRunGuidance` so the orchestrator's first turn is:
   1. one short line on what it found (the ready AI tools, and the project
      folders by name with their git state only), with no greeting, since the
      picker already greeted;
   2. the past-sessions question page, unchanged in substance (same choices,
      same untrusted-history rule, read nothing before the answer). The
      suggested choice comes first: "Learn from my past sessions" for the first
      profile, "Start fresh" for a later one;
   3. after the answer (and after the scan when the user chose it), one
      concrete offer in plain words, filed as a one-tap page whose first option
      is the offer and whose other two or three options are the other ideas.

   The bridge sets the step-5 marker:
   - `file_question_page` (`bridge/app/lib/src/routing/sesori_mcp/groups/inbox/inbox_tool.dart`)
     takes an optional `opening` argument, `past_sessions` or `offer`. Only
     the profile's orchestrator may pass it. Any other value is refused with
     the tool's usual error.
   - It is stored in one new nullable column on `sesori_question_pages`
     (`bridge/app/lib/src/api/database/tables/sesori_question_pages_table.dart`,
     with a schema migration and its test), and sent as `SesoriInboxPage.opening`.
   - The guidance tells the orchestrator to pass it for exactly these two
     pages.

   Plain-words rules go in the guidance: no "CI", "PR", "main branch" or
   "agent". Say "a helper" instead. With no projects found, the offer is "Show
   me an example". Files: `sesori_setup_service.dart` and
   `bridge/app/test/bridge/services/sesori_setup_service_test.dart` (the
   guidance text per case: first profile, later profile, no stores), the
   inbox tool, the table and the migration, with their tests. Bridge only. It
   merges after step 5, so a marked page never reaches an app that can't show
   it as a card.
6c. 🌿 **Ask for file access early; fall back to the projects the AI tools
   know.** The user's answer on step 6's question page: keep the home scan,
   but ask for file access early, and without it use the projects the AI
   tools know instead of a partial or failing scan. On macOS a walk of
   Desktop, Documents, Downloads or iCloud Drive raises one privacy prompt per
   folder for the responsible app (Sesori.app when the desktop app runs the
   bridge, the terminal when it runs standalone), and the prompt holds the
   process until answered; only Full Disk Access lifts every gate, and it can
   be checked without a prompt by opening the system TCC database. Linux and
   Windows have no gate.
   - Bridge: `HomeFolderAccessRepository` over `FilesystemApi` is that
     silent check (always open off macOS). `SesoriSetupService` checks it when
     it starts a profile's orchestrator: open keeps the home scan as built;
     gated has the bridge list the folders itself (`OutsideSessionService.recentFolders`,
     paths only, never titles, which can hold a past prompt), with git state
     only where `KnownProjectFolderRepository` resolves a folder, links
     followed, outside the gated folders and off removable or network
     volumes, and never in a repository that holds one (a home folder kept
     in git); `git status -- .` checks only that folder, and a git failure
     names it alone; Sesori looks nowhere else and never mentions access. `BridgeDiagnostics` uses the same
     check instead of listing Desktop, Documents and Downloads at startup,
     which raised those prompts with no context.
   - Desktop: on macOS, while Full Disk Access is missing and not put away,
     the picker (`SesoriFirstRunView.fileAccess`) shows one line under the
     choices with Open System Settings and Not now, through the existing
     `FileAccessCubit`, only when the first run is confirmed to be this Mac's
     own bridge; the docked Full Disk Access card stays away on the first run. The phone has no ask, since access is given on the computer.
   - The line's wording waits on the user's pick on a review page; the PR
     ships the recommended one, swappable in `sesoriFirstRunFileAccess`.
   No wire change. Tests: the probe, the guidance per case, the picker's ask
   and the desktop wiring.
7. 🌿 **The picker paced like the opening, and the no-AI layout.** The picker
   (`SesoriFirstRunView`) reveals the same way: ring, then "Hi, I'm Sesori.",
   then the computer line, then the choices, through `PregoStagger`. The ring
   grows to 80 pt to match the opening. The no-AI layout stays as it ships
   (A5, round 5). This step doesn't wait on the review page. If the user's note
   on it asks for a change, that change goes into this step.

   Recheck the OpenCode wording at opencode.ai first (decision above). Files:
   `sesori_first_run_view.dart`, l10n, `sesori_first_run_view_test.dart`.
8. 🌱 **Regression docs.** Reconcile `docs/regression/sesori-home-and-first-run.md`
   (opening, docking, one-tap card, paced picker),
   `docs/regression/sesori-questions-and-todos.md` (the inline card) and
   `docs/regression/design-catalog.md` (Presence → Speaking) with what shipped.
   This waits for first-run-halo's retirement PR (branch
   `chore/first-run-halo-verify`), which is reconciling the same files.
9. 🌱 **Verify and retire.** Run the matrix below, record it in the tracker,
   and move the plan to `.plan/completed/first-run-opening/`.

Order: 2 → 3 → 4 → 5 → 6 to merge. Step 2 waits for the motion answer on
question page `question-page-c01d6fb7e27da51eeeaab882fe41f67b`. Step 6 can be
written beside 2–5 but merges only after 5. Step 7 doesn't wait on the review
page and can run beside 3–6. Step 8 needs first-run-halo retired and 2–7
merged.

## Verification

Highest level: L3 Release for `sesori-home-and-first-run.md` (a real
sandboxed bridge with a dev account and a fresh profile, so the first turn is
the orchestrator's own), L2 for `design-catalog.md` and the bridge guidance
tests.

Matrix for step 9, headless iOS simulator only (`xcrun simctl boot`, never
Simulator.app; device per the sesori-local-testing skill), with fixture or
dev-account data:

| Cell | Light | Dark | Reduced motion |
| --- | --- | --- | --- |
| Picker paced reveal, nothing ready (shipped no-AI layout) | ✓ | ✓ | ✓ |
| Picker: signed out, one ready, several ready, "Other options" sheet | ✓ | ✓ | |
| Hand-off into the opening: ring centred, lines one at a time, ring speaking | ✓ | ✓ | ✓ |
| Past-sessions one-tap card: "Start fresh" and "Learn from my past sessions" | ✓ | ✓ | |
| Offer one-tap card, "Other ideas" opened, a pick answered | ✓ | ✓ | |
| A contextual approval page (for example moving an agent) stays in the Inbox, not the chat | ✓ | | |
| A chat answered only by taps does not reopen the opening on return | ✓ | | |
| Ring docks into the header on the first action, then stays docked on return | ✓ | ✓ | ✓ |
| Typing before the composer has faded in (no swallowed tap) | ✓ | | |
| No projects found: "Show me an example" offer | ✓ | | |

Each step also runs its own widget or bridge tests, analyze and format. Any
step that moves something includes a short simulator recording.

Accepted reduction (user, 2026-12-20): the plan closes with four Home L3 cells
only partly checked, each covered by its own PR's tests, with nothing failing in
what ran (recorded in TRACKER.md, "Step 9 matrix gaps"):
- the seven other production harness plugins, which the sandbox can't install or
  pin to the local test model;
- a 1.x bridge's update page, since no 1.x build was made;
- a failed load, which has no injection hook in the simulator walk;
- live badges from another device, which need a second signed-in client.

## Complexity budget

- Step 2: one more `AnimationController` in `PregoPresence` (the speaking
  level) and one shader uniform. No timers.
- Step 3: two derived getters on `SessionDetailState`, plus one persisted
  bool per orchestrator chat (`SesoriOpeningDoneKey`) behind
  `SesoriOpeningRepository`, and a three-state `SesoriOpeningCubit`. This is the
  simplest correct signal: the transcript can't tell a tap-only chat apart.
- Step 4: one ring host per chat shell, driven by `SesoriOpeningCubit`, with
  one `LayerLink` and one animation for the flight.
- Step 5: one `PendingPageCubit` per shown card, made by an existing factory.
  It reads `InboxCubit`, and the only new wire field is the optional
  `opening` marker.
- Step 6: guidance text, one optional tool argument and one nullable column.
- Deliberately not added:
  - an app-authored "found" line, which needs the bridge to report git state
    (see Later);
  - a stream of "speaking" events from the bridge, since the streaming state
    already exists;
  - a per-word voice signal;
  - any synced or bridge-side "opening done" state (the device-local flag is
    enough);
  - a link from a page to the line that announced it;
  - a ring in agent chats.

## Cleanup assessment

- Step 5 makes the Inbox-only path for one-tap pages redundant inside the
  chat. The Inbox still lists them as pending pages, which is correct, so
  there is nothing to remove.
- Step 7 removes the picker's all-at-once entrance. If round 4's layout wins,
  it also removes `_OtherOptionsCard`.
- Wire and data changes, all small: step 5 adds the optional
  `SesoriInboxPage.opening`; step 6 adds one nullable column and a migration
  on the bridge; step 3 adds one client preference key.

## Plan review

Reviewed with `architecture-plan-review` (sub-agent, 2026-12-19). Its eight
findings are all applied as plan text, and no locked decision changed:

- the opening and speaking checks moved into `SessionDetailState` getters,
  with older pages counted;
- an answered page counts as the user acting;
- the one-tap card has its own condition, so the offer still shows after
  docking;
- the desktop ring host is `DesktopSesoriView`, next to `_ProfileSwitcher`;
- the ring host has slot, tab and session rules, and step 3 is split into
  steps 3 and 4;
- the merge order is 2 → 3 → 4 → 5 → 6;
- the answer wiring through `PendingPageCubit` is spelled out;
- the suggested choice comes first.

## Risks

- **Model latency.** The opening's first line depends on the orchestrator's
  first turn, which can take several seconds. The ring speaks only while text
  streams. Until then it rests, centred, under the "Sesori now runs on
  ‹harness›" divider, which already says something is happening.
- **Guidance drift.** A model may still greet, use jargon or skip the one-tap
  offer. Step 6's tests pin the guidance text, and step 9's L3 cells check one
  real first turn per theme. A missed one-tap offer degrades to a plain
  message, and the composer is there.
- **Desktop toolbar width.** Docking needs a slot in `_SesoriToolbar` that
  also fits the panel toggle and the profile switcher at narrow widths. Step 4
  checks it at the window's minimum width.
- **Evidence level.** The jarring motion is the user's direct feedback
  (observed). Swallowed taps before the composer appears are an ordinary,
  reachable flow, hence the focus-on-tap rule. No safeguard here targets a
  theoretical interleaving.

## Later (rough)

- An instant "found" line written by the app from data the bridge reports
  (ready tools, project names and git state), so the opening starts without
  waiting for the model.
- Presence everywhere: the docked ring shows thinking, waiting on you and done,
  and the desktop sidebar gets one too.
- The offline-while-opening state from round 4 (the ring goes back to a dim
  listening comet, with "I'll carry on right here when it's back"), if the
  existing connection banner proves not calm enough.
