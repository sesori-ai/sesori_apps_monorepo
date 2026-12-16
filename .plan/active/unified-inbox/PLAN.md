# Unified Inbox

Slug: `unified-inbox`. PR titles: `<emoji> [unified-inbox] <description> [step <x>/3]`.

## Goal

One **Inbox** tab replaces the separate Questions and To-dos tabs. Every waiting item is a flat To-do-style row, and
priority reads from coloured section headers and a leading bar instead of a chip on each row.

- Phone bottom bar: Chat · Inbox · PRs (PRs only once the profile has watched a pull request, as today).
- Desktop side panel: Inbox · Calendar · Agents (· PRs, as today).

## Decisions (user, final)

- **One tab** on both surfaces.
- **Rows**: every item uses today's To-do row: flat row, title, one-line summary, chips, chevron. Question pages become
  such rows. Their one-tap answers leave the list: the page itself answers, as it already does. A small glyph marks
  the kind: `TablerRegular.help` for a page, `TablerRegular.checklist` for a To-do.
- **Approvals** stay pinned on top as cards, unchanged.
- **Priority, "Bar" variant** (step 2):
  - Each section has a coloured header on a soft tinted band: the level colour at about 14% alpha.
  - Each row has a 3px leading bar in its level colour and no priority chip.
  - Urgent is orange. Dark: `fgWarningPrimary`. Light: `smallWarningText` for text, `pointerWarningFill` for shapes.
  - High is blue. Dark: `borderBrand`. Light: `textBrandSecondary` for text, `fgBrandPrimary` for shapes.
  - Normal: plain neutral header, no bar. Whenever: grey header, rows dimmed to about 75%.
  - Urgent is never red: red is reserved for unread.
- Reference mocks: `/tmp/priority-cue-mocks/inbox-bar_*.png`, and the local, unmerged branch `mock/priority-cue`
  (commit 76777235d7, files `sesori_inbox_mock_unified.dart` and `sesori_inbox_views.dart`). Reuse their ideas only;
  production code gets no mock switches.

## Current behavior

- `client/module_app_ui/lib/src/features/sesori/sesori_inbox_views.dart` has `SesoriQuestionsView`, a list of
  `_QuestionCard`s with one-tap answers through `InboxCubit.quickAnswer`, and `SesoriTodosView`, approvals pinned on
  top and flat `_TodoRow`s below. Each list ends with its own folded settled section: Answered (pages) and Closed
  (To-dos), each paging older items through its own cursor.
- `InboxCubit` (`module_core`) already loads both lists in one `InboxLoaded`. It sorts `waitingPages` and `openTodos`
  by priority, then oldest first.
- Phone: `SesoriTab { chat, questions, todos, pullRequests }` in `sesori_home_chrome.dart`, with one `_TabPage` per
  tab in `client/app/lib/features/sesori/sesori_home_screen.dart`.
- Desktop: `DesktopSidePanelTab { questions, todos, calendar, agents, pullRequests }` in `module_desktop_core`, stored
  in `DesktopSidePanelLayout` JSON with `unknownEnumValue` falling back to the first tab. The To-dos tab hosts a
  nested `Navigator`, so a To-do opens over the list beside the chat. When the window is too narrow for the panel, the
  palette and chat cards show the Questions or To-dos list in a sheet (`showSesoriQuestions` / `showSesoriTodos`).
- Badges: `InboxCounts { questions, todos }` from the `sesoriInboxCounts` SSE event.

## Phase 1: client only

No wire, bridge or database change in any step.

### Step 1/3: one Inbox tab with To-do-style rows (this PR raises the plan)

- `module_core`: add `InboxOpenItem` (sealed: `InboxOpenPage`, `InboxOpenTodo`) and `InboxLoaded.openItems`. These
  are the waiting pages and the non-approval open To-dos in one list, sorted by the cubit's existing urgency order. The
  comparator moves to `inbox_state.dart`, so the cubit and the getter share it.
- `module_app_ui`:
  - `SesoriQuestionsView` and `SesoriTodosView` become one `SesoriInboxView`, and `showSesoriQuestions` and
    `showSesoriTodos` become one `showSesoriInbox`.
  - The list holds the approvals heading and cards, then an "Questions and To-dos" heading (only under approvals), the
    open rows, then the two existing folded sections: Answered for pages and Closed for To-dos. Each keeps its own
    Show older.
  - A page row reuses the To-do row: glyph, title, a summary, then chips: priority, "from <agent>", Updated. The
    summary is the one question's title when it differs from the page title; otherwise, for a one-question choice
    page, "Answer: A / B"; otherwise the question count.
  - `_QuestionCard` and `_InboxCard` go, and so do their unused strings.
- Phone: `SesoriTab { chat, inbox, pullRequests }`, with an inbox icon and a badge of `questions + todos`.
- Desktop: `DesktopSidePanelTab { inbox, calendar, agents, pullRequests }`. A stored `questions` or `todos` falls back
  to `inbox` through the existing `unknownEnumValue`, so no migration is needed. The Inbox tab keeps the To-dos tab's
  nested navigator. The palette's Questions and To-dos entries become one Inbox entry, and the narrow-window sheet
  becomes one Inbox sheet.
- Chat cards that showed "the Questions tab" or "the To-dos tab" show the Inbox, with the same section unfolded.
- Docs: update `docs/regression/sesori-questions-and-todos.md`, `sesori-home-and-first-run.md` and
  `desktop-cockpit-shell.md` for the single tab and the rows.
- Tests: rewrite the list tests in `sesori_inbox_views_test.dart` for the unified list and page rows, and update the
  phone and desktop shell tests and the home widgets tests for the tab change.
- Complexity: ⚙️ (several layers and both shells, no state machine).

### Step 2/3: priority sections and the leading bar

- Group the open rows under per-priority section headers: "Urgent · N", "High · N", "Normal · N", "Whenever · N".
  An unknown priority joins Normal. The detail page and approval cards keep their priority chip. The headers are coloured on a tinted band; each row gets the 3px bar; Whenever
  rows are dimmed; the priority chip leaves the rows. The "Questions and To-dos" heading goes.
- Colours come from the Prego tokens named under Decisions, per brightness. Keep them in one small helper in the
  views file; don't add a new design-system primitive unless the mock's band and bar turn out to need one.
- Widget tests for grouping, and for the bar and dim per level. Before/after screenshots, dark and light, phone and
  desktop.
- Complexity: 🌿.

### Step 3/3: drop the list's one-tap answer, verify and retire

- Remove `InboxCubit.quickAnswer`, `InboxLoaded.quickAnswers` and their tests and fixtures, which step 1 made
  obsolete. `InboxSend<T>` stays for To-do outcomes. Check `AnalyticsInboxPageSurface.oneTap`: if nothing else emits
  it, drop it per the analytics skill's rules for retiring a value.
- Run the verification below, record it in `TRACKER.md`, and move the plan to `.plan/completed/unified-inbox/`.
- Complexity: 🌿.

## Verification

- L2 automated: `inbox_cubit_test` (open items order), `sesori_inbox_views_test`, `sesori_home_widgets_test`,
  `sesori_home_screen_test` (phone) and `desktop_sesori_screen_test` (desktop). `flutter analyze` on every touched
  module.
- UI: widget tests plus fixture screenshots on a headless iOS simulator (phone) and desktop widget captures, dark and
  light. Nothing else on device: the change is presentation only.
- Matrix: iOS simulator phone (Inbox tab, open a page row, open a To-do row, approvals on top, chat-card fallbacks);
  desktop panel (Inbox tab, To-do opening inside the tab, narrow-window sheet, restored stored tab).

## Cleanup assessment

- Step 1 removes the question card, the card shell, the two separate list views and openers, and their strings.
- Step 3 removes the cubit's quick-answer path, now unused.
- `InboxCounts` keeps `questions` and `todos`, because the bridge sends them separately. Clients sum them; changing
  the wire is not worth it.

## Complexity budget

No new persistent or in-memory mutable state. `InboxOpenItem` is an immutable view over the existing lists. The
desktop's stored tab reuses its existing unknown-value fallback. Deliberately not added: a merged settled history
across pages and To-dos, which would interleave two cursor-paged lists (see Open questions); read state; and snooze.

## Risks

- Desktop's stored tab: an old `questions` or `todos` value opens Inbox. That is the intended outcome.
- Answering is one step slower for one-tap pages: the user opens the page. The user chose this.
- Two settled sections (Answered, Closed) remain under one tab. This is accepted for phase 1 (see Open notes).

## Open notes

- Answered and Closed stay two folded sections for phase 1 (coordinator decision, 2026-12-16); revisit merging them
  into one history in phase 2, where a merged, time-ordered history across two cursors fits the bridge protocol work.

## Later phases (rough; each becomes its own plan when it starts)

### Phase 2: read state, snooze, unread badge

- Bridge schema v56 adds `readAt` and `snoozedUntil` to `sesori_question_pages` and `sesori_todos`. Today a page's
  `openedAt` is a lock, not a read flag, so read state needs its own column.
- Protocol: the item models carry read and snooze state, there are mark read/unread and snooze endpoints, and the
  `sesoriInboxCounts` event counts unread items, all compatible with older peers.
- Bridge: a snoozed item wakes through the check-in timer (`check_in_timer_listener.dart`) and comes back unread.
- Client:
  - An unread item shows a red dot and a bold title, and the Inbox badge counts unread items.
  - A long-press or right-click menu offers "Mark as unread" and "Remind me": In 1 hour, Tomorrow 9:00, or Next week
    Mon 9:00, at 9:00 local.
  - A folded "Snoozed · N" group holds snoozed items.

### Phase 3: linked items

- Chips: "Waiting on: …" and "Unblocks: …" between a To-do and a page. No link exists today: only work items carry
  `waiting_on`, stored in `sesori_tool_session_records`. So this needs a link model filed by Sesori, and a decision on
  who owns it.
