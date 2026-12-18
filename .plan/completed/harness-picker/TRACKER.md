# harness-picker tracker

Agent page control placement: the user picked A (chip under the name), 2026-12-17.

| Step | Title | Depends on | Status |
|---|---|---|---|
| 1 | 🌱 [harness-picker] Plan Sesori's and agents' AI picker [step 1/10] | — | ships in step 2's PR; architecture review passed with fixes, all applied |
| 2 | 🚧 [harness-picker] Move Sesori to another harness (bridge) [step 2/10] | 1 | merged in PR #3405; the other-device signal and the capability moved to step 6 (review); compile-only app switch arm added |
| 3 | 🚧 [harness-picker] Summary hand-off on every harness move (bridge) [step 3/10] | 2 | merged in PR #3407; summary is a side question to the old session (Claude Code, Codex), transcript file always, per-move message holds (see PLAN "As built") |
| 4 | ⚙️ [harness-picker] One AI sheet: harness, model, effort and account [step 4/10] | 2 | merged in PR #3409; account is an inline chip row, not ModelPicker's account entry (that entry stacks a chooser sheet); `AgentHarnessSwitchOutcome` added for step 5's mapping; the catalog-default rule moved into `SessionSelectionCalculator.catalogDefault`; review moved the sheet's state into a sheet-scoped `SesoriAiCubit` (callbacks unchanged); composer wiring not in scope (#3406 merged) |
| 5 | ⚙️ [harness-picker] Agent page opens the AI sheet [step 5/10] | 4 | merged in PR #3413; the AI chip always shows, and a tap on a retired agent or an older bridge says why it changes nothing; accounts load for every listed harness; the account moved from the header subtitle into the chip; composer not wired (not in this step) |
| 6 | ⚙️ [harness-picker] Sesori's AI in Settings, phone and desktop [step 6/10] | 4 | merged in PR #3422; Settings reads and writes Sesori's AI through step 5's `SesoriAiWriteService.of(target: <Sesori's agent id>)`, the agent page's queue; `loadAi` finds the orchestrator through its profile; an older bridge (`supportsOrchestratorHarness` false) answers the row's tap with the update line; desktop's section sits on the General tab; it also added a per-member `sessionNumber` (one higher per move, schema v57, against the plan's "no new persistence") so the newest chat wins over a stale report |
| 7 | 🌿 [harness-picker] Check-ins and Skills in desktop Settings [step 7/10] | 6 | merged in PR #3424; both open inside the General tab with Back, each with its own `SesoriSettingsCubit` as on the phone; an agent row there opens the agent page inside the window, its bar kept clear of the window's close (its session closes the window and opens through `RouteDispatcher`, as a notification does); the section's Check-ins and Skills callbacks became required |
| 8 | 🌿 [harness-picker] "Moved to X" card with the earlier conversation [step 8/10] | 2 | merged in PR #3426; the whole card opens the earlier conversation read-only (chevron, as the other opening cards), with "Earlier conversation" as its body; the old session is opened in the chat's own project, where the move keeps it |
| 9 | 🌱 [harness-picker] Reconcile regression docs [step 9/10] | 2-8 | merged in PR #3427; `sesori-mcp.md` (orchestrator on the model and harness routes, `accountId`, `sessionNumber`, the move notice), `harness-accounts.md`, `sesori-home-and-first-run.md`, `session-turns.md` ("Moved to X" card) and `session-sending.md`; `session-creation-and-options.md` and `side-questions.md` were already current |
| 10 | 🌿 [harness-picker] Verify the matrix and retire the plan [step 10/10] | 9 | in this PR; every cell passed (below); plan moved to `.plan/completed/`; budget corrected for `session_number` (v57); no 1.x leftovers for CLEANUP.md |

## Verification results

Run 2026-12-18 on main `367526d08f`, slot 1. The bridge ran from source under `env -i` in an `l3-sandbox.sh` HOME
(check all PASS). Claude Code had every alias pinned, Codex used a `ninerouter` provider with a one-model catalog, and
OpenCode used a `router` provider, all on 9router `test-oai`. The client was the iOS simulator `sesori-dev-1`,
headless, driven by an untracked integration test. Shots are on `pr-media` under `harness-picker-10/`.

| Cell | Result | Evidence |
|---|---|---|
| Claude Code → Codex, orchestrator | PASS | Settings row read `Claude Code · sonnet`, the sheet showed the Codex footer, and Switch landed in `ses_4b06…` (sessionNumber 2). The row then read `Codex · test-oai · Medium` and the chat showed "Moved to Codex". Earlier conversation opened read-only, with no composer. The old Claude session wrote a 1827-character summary, which was in Codex's notice. Asked from the composer, Codex answered the seeded codeword `HP10-KIWI` |
| Codex → OpenCode, agent, mid-turn | PASS (on retry) | Agent page, AI chip, then OpenCode. The footer read "Its running turn stops." during a `sleep 180` turn. The turn stopped (the shell process ended) and the move landed. The old session wrote a 1763-character summary, which was in OpenCode's notice with the seeded codeword. Run with Beta (Claude Code → OpenCode). Alpha's Codex → OpenCode move got a 509-character summary from Codex. The first tries hit the 409 below |
| Old harness signed out | PASS (as built) | The bridge restarted with no Claude Code credentials, so `claude` read `signInRequired`. Moving the agent Claude Code → Codex from the agent page worked. The side question failed with 503 (plugin unavailable), so the notice gave the transcript path alone. As built in step 3, the summary comes from the old session, never the new harness |
| Compress failure (forced) | PASS | OpenCode → Codex: the hand-off logged `harnessUnsupported`, and the notice read "Your earlier conversation could not be summarised. Its full transcript is at …". The agent called `get_brief` first |
| Same harness | PASS | Effort High, then Low, from the sheet on Sesori's current harness. Each applied at once, closed the sheet and updated the row, and the session stayed `ses_4b06…`. Codex's next turn ran with effort `low`. No account pick: the sandbox had no added accounts |
| Bridge restart during a move | PASS | The bridge got SIGTERM right after `POST /agents/:id/harness` answered (Codex → Claude Code). The move had committed: the roster showed claude `ses_29d2…`, sessionNumber 6. The summary and the notice were dropped at shutdown. After the restart, the agent's notice went out without a summary but with the transcript path, and Sesori answered the next message (`PONG-AFTER-RESTART`) |
| Two clients | PASS | The simulator sat on Sesori's Codex chat while the orchestrator moved to Claude Code through the bridge's route. The simulator followed to the new session and showed "Moved to Claude Code" with no action. One simulator was used: the route stood in for the first client |
| Bridge unit and handler tests | PASS | `sesori_agent_repository`, `sesori_agent_service`, `session_notice_service`, `harness_handoff_service`, `sesori_message_service` and `sesori_message_hold_tracker` tests: 165 passed. Client: `sesori_ai_sheet_test` (23) and desktop `desktop_settings_screens_test` (44) passed |

### Finding: the first move into a folder OpenCode has not opened fails

- Repro: move an agent to OpenCode, from the AI sheet or `POST /agents/:id/harness`, while OpenCode has not yet
  loaded the agent's folder. Use a provider from config, such as a custom OpenAI-compatible one.
- Result: the bridge stops the running turn, then the move fails. `createSession` gets
  `selectModel failed with status 409: OpenCode no longer offers the selected model or variant`, and the sheet stays
  open.
- A retry succeeds, because the failed try loaded the folder. It happened 3 times out of 3 on folders OpenCode had
  not opened.
- Cause: on OpenCode 2.5.1, the first `/api/model` for a new folder returns `[]`, and `/api/provider` lists only the
  built-in `opencode` provider. The config provider shows up about 3 s later; a probe saw this 3 times out of 3.
  `OpenCodeV2Repository.getProviders` assumes the model route waits for the folder to load. `_validateModel` then
  refuses the model.
- Not fixed here. The fix needs a choice: wait for the folder to load before validating, or validate before stopping
  the turn.
