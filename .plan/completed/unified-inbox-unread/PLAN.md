# Unified Inbox: unread, snooze, unread badge

Slug: `unified-inbox-unread`. PR titles: `<emoji> [unified-inbox-unread] <description> [step <x>/3]`.

Phase 1 (one Inbox tab, To-do-style rows, priority sections and bar) is done: `.plan/completed/unified-inbox/`.

## Goal

The Inbox tells the user what they have not looked at yet, and lets them put an item away until later.

- An unread item shows a red dot on its type glyph and a bold title. Opening it marks it read.
- The Inbox tab badge counts unread items instead of waiting ones.
- A long-press (phone) or right-click (desktop) menu offers "Mark as unread" and "Remind me": In 1 hour, Tomorrow
  (9:00 local), Next week (Monday 9:00 local).
- A snoozed item sits in a folded "Snoozed · N" group until its time, then comes back unread.
- Read and snooze state live on the bridge, so phone and desktop agree.

## Decisions (user, final)

- Unread: red dot on the type glyph plus a bold title. Red is reserved for unread; urgent stays orange.
- Opening an item marks it read. Read state syncs through the bridge.
- Badge: the Inbox tab counts unread items.
- Menu: long-press on the phone, right-click on desktop, through the existing `PregoContextMenu`. It has no submenus,
  so "Remind me" is a section label over its three entries. Items: "Mark as unread"; "Remind me": In 1 hour,
  Tomorrow (9:00 local), Next week (Monday 9:00 local).
- Snoozed: a folded "Snoozed · N" group styled like Closed, between Whenever and Answered/Closed. Each row says
  "Back in 1h" / "Back tomorrow 9:00" / "Back Mon 9:00". When the time is up, the item comes back unread.
- Approvals stay pinned and unchanged: no dot, no menu, no snooze.
- When a snooze ends, the phone gets a push, "Reminder: <title>", once per item and whatever its priority, under
  the same notification settings as a new item (decided 2026-12-16).
- Reference mocks (may be gone): `/tmp/priority-cue-mocks/inbox-bar_*`, `inbox-menu_*`, `inbox-snoozed_*`.

## Decisions (engineering, this plan)

- **Read is its own column.** A page's `openedAt` is the lock that stops Sesori adding questions, not a read flag.
  `readAt` is separate, so "Mark as unread" never undoes the lock. Opening a page sets both.
- **Migration:** every existing page and To-do is marked read at the migration time, except approval To-dos. Marking
  the existing open items unread would flood the badge on upgrade; approvals stay unread because they wait on the user
  and the badge counted them before.
- **Sesori updates make an item unread again.** Replacing a page's content, adding questions to it, or Sesori changing
  a To-do (including its answer to the user's question) clears `readAt`. A snoozed item stays snoozed; it comes back
  unread at its time.
- **Snooze times are absolute UTC milliseconds chosen by the client**, which knows the user's time zone (9:00 local).
  The bridge only stores and wakes them.
- **Wake-up** runs in the existing 30-second `CheckInTimerListener` pass: `InboxService.resolveDueSnoozes()` clears
  `snoozedUntil` and `readAt` of every due item, sends the counts of each touched profile, and reminds each item
  once through `InboxService.remindedItems`. `InboxPushListener` pushes it through the new-item path
  (`dispatchInboxItem`, category `sesori_inbox`) as urgent, so every device threshold but Off lets it through.
- **Unread count:** waiting pages and open To-dos with no `readAt` and no `snoozedUntil`. Approvals count while open
  (nothing marks them read).
- **Sync:** every read or snooze write sends the existing `sesoriInboxCounts` event, which now carries `unread`; open
  Inbox screens already reload on it. `POST /inbox/page/open` now sends it too, because opening reads the page.
- **The bridge owns the unread count.** `GET /inbox` and `sesoriInboxCounts` both carry `unread` (null from bridges
  before read state). The client never recomputes it, and `unread == null` is how it knows the bridge has no read
  state.
- **Unknown item kinds** (from a newer app) answer 404, like an unknown id: this bridge has no such item.

## Current behavior

- Bridge drift schema v55. `sesori_question_pages` and `sesori_todos` have no read or snooze columns.
- `POST /inbox/page/open` stamps `openedAt` once and sends nothing to other devices. To-dos have no open route.
- `InboxService._emitCounts` sends `sesoriInboxCounts { profileId, questions, todos }` after files, settles,
  updates and withdrawals. Clients badge `questions + todos` (`sesori_home_chrome.dart`, desktop side panel,
  `ProfileSwitcherCubit`) and reload the Inbox on the event.
- `CheckInTimerListener` runs a pass at start and 30 s after each pass: work-item time links, the work loop, check-ins.
- `SesoriInboxPage` / `SesoriInboxTodo` (`shared/.../sesori_inbox.dart`) carry `openedAt`/`updatedAt`, no read state.

## Phase 2

### Step 1/3: bridge and protocol for read and snooze state (this PR raises the plan)

- Schema v56: nullable `read_at` and `snoozed_until` on both tables. Backfill `read_at` with the migration time on
  every page and every non-approval To-do. Schema dump, steps file and a migration test.
- DAOs: set read (`readAt` value or null) and snooze by id; clear due snoozes returning the touched profile ids; count
  unread. Replace/add-sections (pages) and `updateOpen` (To-dos) clear `read_at` in the same write.
- Models: `QuestionPage` and `Todo` gain `readAt` and `snoozedUntil`; the inbox mapper sends them.
- Shared: `SesoriInboxPage` / `SesoriInboxTodo` gain `readAt` and `snoozedUntil` (UTC ms, null = unread / not
  snoozed). `SesoriInbox` and `SesoriSseEvent.sesoriInboxCounts` gain nullable `unread` (null from older bridges). New
  `SesoriInboxItemKind { page, todo, unknown }`, `SetInboxItemReadRequest { kind, id, read }`,
  `SnoozeInboxItemRequest { kind, id, until }`.
- Routes: `POST /inbox/item/read` and `POST /inbox/item/snooze`, 404 for an unknown item or kind.
- Service: `setRead`, `snooze`, `resolveDueSnoozes` (with the reminder push); `openPage` also reads the page and
  sends counts; `InboxCounts` gains `unread`; the orchestrator forwards it and feeds reminders to the push listener. `CheckInTimerListener` calls `resolveDueSnoozes` each pass.
- Client: only the shared constructor changes in test fixtures (`readAt: null, snoozedUntil: null`). No behavior
  change.
- Tests: migration test; `inbox_service_test` (read/unread, opening reads, Sesori updates unread, snooze, due wake,
  unread counts, and the two routes). The listener only adds one call to its existing pass, so it gets no test of
  its own.
- Regression doc: the bridge's read and snooze contract in `docs/regression/sesori-questions-and-todos.md`.
- Complexity: 🚧 (persistence migration, wire contract, timer-driven state change).

### Step 2/3: unread dot, bold title, unread badge, mark read on open

- `module_core`: `InboxCounts` gains `unread`, from the event or from `SesoriInbox.unread` in `loadCounts`; the client
  never recomputes it. The badge (phone tab, desktop side panel) shows `unread`; with an older
  bridge (`unread == null`) it keeps `questions + todos`, the rows show no unread cues and the app sends no read
  calls. The profile switcher keeps the profile list's open count: other profiles' counts come from the bridge's
  profile list, which has no unread count, so a switcher badge on unread would need a wire change for little value.
- Repository/API: `setRead({kind, id, read})`. Opening an unread To-do detail calls it with `read: true`; approvals
  never do, so they stay counted while they wait. A page calls `POST /inbox/page/open` whenever it is unopened or
  unread: that route locks a first-opened page and reads it, and works on older bridges too.
- Rows: a red dot on the type glyph and a bold title for an unread waiting row; approvals unchanged; settled rows
  never show unread. The red is Prego's `fgErrorPrimary`, which already differs per brightness; `PregoGroupedRow`
  gains an optional `iconDot` colour for it.
- Tests: cubit (unread counts, mark read on open), views (dot and bold per state), shells (badge source).
  Fixture screenshots, dark and light, phone and desktop.
- Complexity: ⚙️.

### Step 3/3: the menu, the Snoozed group, verify and retire

- `SesoriInboxView` rows (not approvals, not settled) open a `PregoContextMenu` on long-press / right-click: "Mark as
  unread" (only for a read row) and a "Remind me" section with In 1 hour, Tomorrow (next 9:00 local after now's
  date), Next week (next Monday 9:00 local). Times are computed in `module_core` from an injected clock.
- `InboxLoaded` splits snoozed items out of the priority groups into a folded "Snoozed · N" group, styled like
  Closed, between Whenever and Answered/Closed; rows say "Back in 1h" / "Back tomorrow 9:00" / "Back Mon 9:00".
- Analytics: consider one closed event for snooze choice per the add-analytics skill; skip if it answers no product
  question.
- Extend `docs/regression/sesori-questions-and-todos.md` (step 1 added the bridge contract) with the app's read
  cues, badge, menu and Snoozed group (step 2 adds its own part), run the verification
  below, record it in `TRACKER.md`, and move the plan to `.plan/completed/unified-inbox-unread/`.
- Complexity: ⚙️.
- As built:
  - Snoozed rows say a clock time ("Back at 15:30", "Back tomorrow 9:00", "Back Mon 9:00", "Back Jan 4 9:00")
    rather than "Back in 1h": a relative time goes stale without a ticking rebuild.
  - Snoozed rows keep the menu, without Mark as unread, so a snooze can be moved. The Snoozed fold is stored per
    profile like Answered and Closed (a third `InboxSettledSection`).
  - The cubit takes a `ClockProvider`; `InboxSnoozeChoice.until` is a pure function of it.
  - A refused change rolls back only if the row still shows it, then reloads, so a failed reload can't leave it wrong.
  - Analytics: none. A snooze choice answers no open product question yet.
  - One change per item at a time: a second one while the first is on its way is refused with a message. A failed
    change rolls back only its own field (`readAt` or `snoozedUntil`), by item id, so the automatic read on opening
    an item, which runs outside that guard, can't leave an unsaved snooze shown. Mark as unread waits for that read (same busy message), so its rollback
    can't restore a stale stamp; a snooze goes ahead. A menu choice re-checks that its item still waits, and says so if not.
  - Paging ("Show older") takes `InboxPagedSection` (Answered, Closed), so Snoozed can't be paged; the stored fold
    keys stay on `InboxSettledSection`.
  - The simulator test opens the same row's menu twice. A pushed menu route cancels the finger that opened it; the
    live test binding drops that framework cancel unless `shouldPropagateDevicePointerEvents` is on, which left the
    row's long-press recognizer stuck and ignored every later press. A real device delivers the cancel, so the
    app needed no change.

## Verification

- L2 automated: bridge `inbox_service_test` (service and routes), `sesori_inbox_read_state_migration_test`; client `inbox_cubit_test`, `inbox_repository_test`, `sesori_inbox_views_test`,
  `sesori_home_screen_test`, `desktop_sesori_screen_test`. `dart analyze --fatal-infos` / `flutter analyze` on every
  touched package.
- L4 (step 3): a local bridge (sesori-local-testing slots) with the app on a headless iOS simulator, fixture data:
  open an item (dot clears, badge drops), mark as unread, snooze "In 1 hour" with a shortened bridge clock or a
  hand-set `snoozed_until` in the past (comes back unread within 30 s), a second client (desktop widget test or a
  second simulator) sees the same read state after the counts event.
- Matrix: iOS simulator phone (rows, badge, menu by long-press, Snoozed group); desktop panel (right-click menu,
  badge, Snoozed group) through widget tests and captures.

## Cleanup assessment

- `openedAt` stays: it is the add-questions lock, not read state.
- `InboxCounts.questions` / `todos` stay on the wire for older apps and as the fallback badge with older bridges.
- No other obsolete code found: step 1 adds state and routes only.

## Complexity budget

- Persistent: two nullable columns per table (`read_at`, `snoozed_until`). Both are needed: read state must sync
  across devices, and a snooze must survive a bridge restart.
- In memory: none. The wake-up reuses the existing 30-second pass; no new timer, registry or queue.
- Wire: two optional item fields, one optional count, two request models, two routes.
- Deliberately not added: a per-device read state, an unsnooze route (not in the menu), re-reading or unsnoozing on settle (settled items never show unread or snoozed), guards against
  snoozing approvals or settled items (no UI offers it).

## Risks

- Upgrade: existing items show read. New items, Sesori's updates and items Sesori files after the upgrade are unread.
- A newer app on an older bridge gets no `unread` and no `readAt`: the badge keeps the waiting count and rows show no
  unread cues (step 2). An older app on a newer bridge ignores the new fields; its page opens still mark pages read.
- A snooze wakes up to 30 s late (the pass interval). Accepted.

## Review

- Architecture review (implementation of step 1 and this plan), 2026-12-16: approved with findings. Applied: the
  bridge sends `SesoriInbox.unread`, so the client never recomputes unread and can tell an older bridge; approvals
  never mark read on open; pages read through `POST /inbox/page/open`; unknown kinds answer 404; test and doc
  bookkeeping aligned with this plan.

## Later phases (rough; each becomes its own plan when it starts)

### Phase 3: linked items

- Chips "Waiting on: …" and "Unblocks: …" between a To-do and a page.
- No link exists today: only work items carry `waiting_on`, stored in `sesori_tool_session_records`. This needs a
  link model filed by Sesori and a decision on who owns it.
- Revisit merging Answered and Closed into one time-ordered history across the two cursors.
