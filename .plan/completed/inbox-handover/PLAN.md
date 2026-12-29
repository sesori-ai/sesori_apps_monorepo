# Inbox: refine a page, answer part of it, and nothing falls through

Slug: `inbox-handover`. Status: built, 29 Dec 2026. Steps 1 (#3730), 2 (#3733), 3 (#3734), 4 (#3735), 5 (#3741) and
6 (#3746) are merged; step 7 is the pull request that retires this plan and lists what the live checks showed. Step 5 was
split in two, so the count went from 6 to 7; merged titles keep their "/6".

## Goal

- Say something that affects a whole question page without submitting it, like "Refine" on To-dos.
- Send some answers and keep the page. What was sent folds away, and the page comes back with only what still matters.
- A question with a note counts as answered (done in #3712).
- Two steps for every action on a To-do or page (submit, done, refine, reject): the user acts, then the agent has to
  settle it: close it, or change it and give it back.

## What happens today

- **Submit** with gaps closes the page. There is no way to talk about the page as a whole except Reject.
- **Refine** exists only on To-dos.
- **The gap:** the bridge makes sure an answer *reaches* Sesori, also across a restart. After that nothing checks that
  anyone acted on it. If the agent forgets, or loses it in a compaction, nobody notices.

## How it works after phase 1

Three states the user sees:

| State | Meaning |
|---|---|
| **Waiting for you** | As today. |
| **With Sesori** | You acted. It left your list and count at once. Nothing more for you to do. |
| **Answered / Closed** | Settled, with one line on what Sesori did. |

An item With Sesori ends as closed, or comes back to "Waiting for you", marked Updated.

### For the user

1. **Refine** sits left in the page's bottom bar, always in reach. It opens a sheet for one message about the whole
   page. Only the message is sent. Answers picked so far stay on the page, for every question that doesn't change.
2. **One main button.** "Submit" when everything is answered, "Send 4 of 13 answers" when only some are. With nothing
   answered, a tap jumps to the first question and says why.
3. **"Submit and skip the rest"** in the "…" menu closes the page without the other answers. It replaces today's
   "Submit anyway?" question.
4. **"With Sesori · 2"**, a folded list between the waiting and the closed items, for pages and To-dos. Opening one shows
   what you sent, read-only.
5. **A page that comes back** shows one line on what changed, "4 answers sent · Show", and marks changed questions.
6. **Closed items** show "What Sesori did".

### For the agents

- **One owner per item:** the agent it was filed for, otherwise Sesori.
- **It becomes a work item on the owner's list, by itself,** the way a duty already adds one. So it shows up in the
  brief after a compaction, in the list the user can see, and in the wake-ups for idle agents, without a second system.
- **Two ways to settle it:**
  - complete that work item, with a required line on what was done or which work item carries it on. The user reads this
    line. One call can complete several.
  - change the page or To-do (`update_question_page`, `update_todo`). That gives it back and completes the work item.
- **The work item shows the live page or To-do and everything the user sent** (`get_work_item` reads the inbox row), so an
  agent can still act after a compaction.
- The item can't be deleted, only settled. If the owner retires, is merged or moves to another profile, it goes to the
  Sesori of the profile the page belongs to.
- **Left lying:** an idle agent is woken as for any open work, and Sesori hears about it when that doesn't help. The
  check-in names every item unsettled for 6 hours, Sesori's own included.
- **An agent may change its own tagged page or To-do, but only while it is With Sesori.** Not pages that hold public text or ask for
  approval of exact wording: those go through Sesori. The bridge can't see which pages these
  are, so this is a rule in the tool's text. Everything else about filing and changing stays Sesori's.
- An answered question can't come back under its old id. To ask again, the agent uses a new one.

### Rules worth fixing now

- **Work that waits on a page or To-do** opens when the user acts, as today: on Submit, Done and Reject. Refine and a
  partial answer don't open it, because the page comes back. If the agent closes the page after a partial answer, the
  wait ends then.
- **The bridge settles by itself** what it also carries out itself: approvals, Approve/Reject pages, MCP sign-ins
  that succeeded, issue reports and notifications. No agent has to confirm those. A sign-in the user rejects goes to
  the owner like any other To-do.
- **Pages an agent's own tool shows** in its chat (Claude Code's questions, for example) keep one Submit. The tool waits
  for exactly one reply.
- **Approve/Reject pages** get neither Refine nor partial answers. The app now learns which pages these are, so the
  "left" counter no longer counts a note alone there.
- **Secrets** in a partial answer go into the secret store exactly as on Submit, never into the page.
- **Snooze** ends when the user acts.

### Older versions

- **Older app, new bridge:** a page With Sesori still looks like a waiting one. Submitting it works as today and closes
  it. Closed items look as today, without the line. Its badge may differ from its list until it updates.
- **New app, older bridge:** the page behaves as today: Submit, the question about gaps, no Refine.
- **Items settled before the update** count as handled. No work items appear for them. A To-do sent to refine before the
  update and not answered yet becomes With Sesori at the bridge's first start with step 3, so somebody owns it.
- **2.0.1 app, page given back after a full Submit:** it can show twice until the app reloads its list.

## Technical outline

- **Stored, on both inbox tables (schema 64, step 1):** `handed_over_at` (set = With Sesori, cleared by settling) and
  `result` (the line). Statuses and their checks stay: a page With Sesori after Refine is still `pending`.
- **Stored later:** pages also get `sent_parts` (each sent question with its answer, without images) and `refine_note`,
  in the step that first writes them. The To-dos sent to refine before the update become With Sesori in step 3: until
  then they stay `open`, so today's apps keep showing them and `update_todo` keeps answering them.
- **Work item:** one new field, `inboxItemId`, next to the existing `dutyId`. The inbox row is the truth.
- **One transaction** writes the inbox row and the work item, for handing over and for settling. Its name is shortened and
  cleaned first, so it can never refuse the user's answer. The repair at start only covers profiles that had no Sesori
  when the user acted, and looks for an existing item first.
- **Finishing** an item sets `settled_at` to that moment, so it lands on top of Answered or Closed.
- **Giving back** a submitted, done or rejected item needs one reopen write: status back to `pending`/`open`, answers to
  `sent_parts`, outcome, `settled_at`, `notified_at` and `handed_over_at` cleared.
- **Closing** after a partial answer: `answered` with the sent parts. After Refine only: `withdrawn`, with the line as the
  reason; items that waited on it are told as for any withdrawn page.
- **Owner changes:** retiring and moving hand these items to the profile's Sesori inside the same transaction. A merge
  then never copies them.
- **Every other end settles the item too:** withdrawn, dismissed, an older app's Submit, an MCP sign-in that succeeds.
- **Queries:** everything that reads `pending` or `open` as "waiting for the user" leaves handed-over rows out (lists,
  counts, unread, snooze, changing an unopened page). Handed-over rows get a query of their own, also for the check-in.
  Until step 3 hands over a row that is still `pending` or `open`, those queries need no change. Step 2 needs the
  handed-over rows for the app: the settled list sends only the newest ones.
- **Notices:** the existing answer notices and the relay stay and name the work item. The unsent-notice query also takes
  handed-over `pending` pages, so a refine request survives a crash. The text "leave your item blocked" changes.
- **Wire:** page and To-do get `handedOverAt` and `result`. The page gets `sentParts`, `refineNote` and `replyMode`
  (`parts`, `decision`, unknown; missing means an older bridge). One new route, `POST /inbox/page/return`, carries the
  revision, the answers (none for Refine) and the note. It refuses a changed page as today, and one already handed over.
- **Settling refreshes open apps,** which today happens only when a count changes.
- **Push:** the existing announcement, sent only when a change clears `handed_over_at`.

**Complexity budget.** New stored parts: the four fields above and one on the work item. New in memory: none.
Not added: a new page status, a second list or timer for unsettled items, a new settle tool, a history of every round.

**Clean-up in the same PRs:** the "Submit with N unanswered?" sheet and its texts for these pages, the "Refining" tag in
the waiting list (kept for older bridges), and the wording that a To-do's question only goes to Sesori.

## Phase 1: the pull requests

The app learns the new state before anything uses it for Refine, so no step shows a refined page as still waiting.

1. `🚧 [inbox-handover] Keep every answer on the agent's list until it is settled [step 1/6]`
   Bridge and shared: stored state, work item, settling, owner changes, for Submit, Done and Reject. Brings this plan.
2. `🌿 [inbox-handover] Show what is with Sesori and what it did [step 2/6]`
   App: folded list, read-only view, closed line, for pages and To-dos.
3. `⚙️ [inbox-handover] Give a page or To-do back to the user [step 3/6]`
   Bridge: To-do Refine as a handover, reopening, the one notification, the check-in's line.
4. `⚙️ [inbox-handover] Take a refine request or part of the answers for a page [step 4/6]`
   Bridge and shared: route, sent parts, `replyMode`.
5. `⚙️ [inbox-handover] Show a page that came back and follow its changes [step 5/7]`
   App: returned page, live update of an open page, pages With Sesori, the note rule on Approve/Reject pages.
6. `⚙️ [inbox-handover] Refine a question page or send part of it [step 6/7]`
   App: bottom bar, sheet, menu, the texts for a refused send.
7. `🌿 [inbox-handover] Run the checks and retire the plan [step 7/7]`

Each updates the regression docs it touches: `sesori-questions-and-todos.md`, `questions-and-permissions.md`,
`sesori-mcp.md`, and the work list's part.

## Checks (full level, headless iOS simulator plus desktop in the virtual Mac)

All ran on 29 Dec 2026. The phone rows used a build of this step's code from before its last rebase onto main and the
desktop rows the pull request's first head (3915dc19). Both used a scripted model unless a row says otherwise.

| Flow | iPhone | Desktop |
|---|---|---|
| Refine a half-answered page; it comes back; the picked answers are still there | passed | passed |
| Send some answers; the page returns with the rest; Submit closes it | passed | passed |
| Submit and skip the rest; Reject; To-do Done, Reject, Refine | passed | |
| Agent settles with a line; the line shows on the closed item | passed | passed |
| Bridge restarted between the user's action and the settling: exactly one work item | passed, also killed right after the tap | |
| Agent ignores it: woken, then Sesori is told, then the check-in names it | passed, on a build with shorter times | |
| Tagged agent retired while it holds an item | passed | |
| An agent gives an item back, live | passed | |
| The page changes while the Refine sheet or the menu is open: nothing is sent | passed | |
| A page answered on another device shows the answers sent | passed for picks and the closing note; a widget test covers typed text | |
| 2.0.1 app with the new bridge, new app with the 2.0.1 bridge | passed | |

Claude Code and Codex each ran once with a real model: both changed the page after Refine, gave the rest back after part of
the answers, and settled the submitted page with a line.

## Decided

- **A page or To-do that comes back notifies the phone once,** only when it waits for the user again, and only for the
  priorities they already allow to notify. A change nobody asked for stays silent. Built in step 3.

## Known limits, accepted

- While an item is With Sesori, the user can't take it back themselves. They tell Sesori in the chat.
- Two devices on the same page: the first action wins, as today.
- A partial answer that reaches an agent on a usage limit waits until the limit resets, as any message does.

## Later, rough

- **Take it back:** pull an item back from Sesori to correct a tap.
- **Live progress:** show on the item that the agent is working on it right now.
- **Every round:** read back all earlier versions and messages of a page that went back and forth.
- **Refine for agents' own question pages,** if their tools ever accept something other than one final reply.
