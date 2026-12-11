# Page 2/4 follow-ups

The sesori-pivot audit (`.plan/completed/sesori-pivot/V1-FEATURE-AUDIT.md`) asked the user about each 1.x chat and
composer feature. The page 2/4 answers (2026-12-09, recorded in `.plan/completed/sesori-pivot/PLAN.md`) left five
"adapt" items that no pivot step built. This plan builds them. Design rule from the user: everything can be done from
the phone.

## Scope

| Item | What the user decided | State on `main` (2026-12-11) | Step |
|------|-----------------------|------------------------------|------|
| 23 | Hide the command picker in Sesori's chat; keep the code | Sesori's composer still shows the `/` action | 1 |
| 28 | Each agent's wake-ups show on its Work tab | The agent page shows none; only a session page's composer chip does | 2 |
| 25b | Stop turn and Pause/Resume on the agent page; a `pause_agent` tool for Sesori; `message_agent` to a paused agent is refused, saying who paused it | Only `pause_self` and `resume_agent` exist; a message to a paused agent waits for the resume | 3 |
| 31 | An MCP sign-in becomes a special To-do that completes the OAuth in the app | The in-app MCP sign-in exists only inside the MCP inventory | 4 |
| 35 | The MCP inventory under Settings › Harnesses | **Already shipped**: Settings › Harnesses › harness › MCP on the phone (`HarnessSettingsDetailView.onShowMcp`, since `fa9717350c`) and in desktop settings | none |

Out of scope: the forms part of 31 (the user is being asked again), and the model and effort picker (22).

## Step 1: raise the plan, and hide the command picker in Sesori's chat (23)

Current behavior: Sesori's chat is a session detail inside `SesoriChatActions`. Its composer is the shared
`SessionDetailComposerControls` → `PromptInput` → `ComposerOptionsAccordion`, whose pill always holds the `/` action
that opens `CommandPicker`. Nothing else opens the picker (no typed `/` trigger, no shortcut).

Change:

- `ComposerOptionsAccordion.onSlashCommandsTap` becomes nullable; null leaves the `/` action out. `openWidth` takes
  `showCommands`, so the pill's measured width stays right.
- `PromptInput.availableCommands` becomes nullable; null means the composer offers no picker.
- `SessionDetailComposerControls` passes null when `SesoriChatActions.maybeOf(context)` is present, the same check
  that already hides the approval chip there.
- The picker, its entry builder and the commands plumbing stay untouched for ordinary sessions and for later reuse.
- `docs/regression/sesori-home-and-first-run.md` says Sesori's composer has no slash action.

Not added: a guard for a composer with no actions at all (no attach, no commands, no side question). Sesori's chat
always offers attach unless the harness takes neither images nor files, which no supported harness does.

Verification: widget tests (the accordion without the action; Sesori's chat versus an ordinary session), module
analyze, and a headless iOS simulator before/after screenshot of Sesori's composer with the pill open.

## Later steps (rough)

2. **Wake-ups on the agent's Work tab (28).** The bridge already keeps wake-ups per session (`SessionWakeUpService`)
   and has a cancel route. Show the agent session's pending wake-ups on its Work tab, cancellable from the phone. Why
   next: cheap, client-heavy, and wake-ups are an agent's rhythm.
3. **Stop, Pause and Resume an agent (25b).** Agent page gets Stop turn (the existing abort route) and Pause/Resume;
   Sesori gets `pause_agent`, reusing `pause_self`'s pause record with who paused it. `message_agent` to a paused agent
   is refused with a message naming who paused it; messages already waiting when it paused still go out on resume.
   Bridge, wire and app, so it may split into bridge and app PRs.
4. **MCP sign-in as a To-do (31).** When an agent's harness reports an MCP server that needs sign-in, a To-do of a new
   kind opens the existing in-app MCP authentication and settles when it succeeds. Needs a new To-do shape on the wire,
   so an older app needs an honest fallback.
5. **Verify and retire.** Run the matrix below and move the plan to `.plan/completed/`.

## Verification matrix

- Every step: touched packages' analyze, format and relevant tests.
- UI steps (1–4): headless iOS simulator check with before/after screenshots, fixture data only.
- Steps 3 and 4: bridge tests for the tools and refusals, and an L3 run on an isolated bridge with the app on a headless
  iOS simulator (pause, refused message, resume; an MCP sign-in To-do completing against a test OAuth MCP server).

## Complexity budget

Step 1 adds no state: one nullable parameter at two widget seams. Later steps decide their own budgets when they start.

## Cleanup

Step 1 makes nothing obsolete: the user asked to keep the picker code.
