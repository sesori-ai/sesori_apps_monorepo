# harness-picker tracker

Agent page control placement: the user picked A (chip under the name), 2026-12-17.

| Step | Title | Depends on | Status |
|---|---|---|---|
| 1 | 🌱 [harness-picker] Plan Sesori's and agents' AI picker [step 1/10] | — | ships in step 2's PR; architecture review passed with fixes, all applied |
| 2 | 🚧 [harness-picker] Move Sesori to another harness (bridge) [step 2/10] | 1 | in PR #3405; the other-device signal and the capability moved to step 6 (review); compile-only app switch arm added |
| 3 | 🚧 [harness-picker] Summary hand-off on every harness move (bridge) [step 3/10] | 2 | merged in PR #3407; summary is a side question to the old session (Claude Code, Codex), transcript file always, per-move message holds (see PLAN "As built") |
| 4 | ⚙️ [harness-picker] One AI sheet: harness, model, effort and account [step 4/10] | 2 | in PR #3409; account is an inline chip row, not ModelPicker's account entry (that entry stacks a chooser sheet); `AgentHarnessSwitchOutcome` added for step 5's mapping; the catalog-default rule moved into `SessionSelectionCalculator.catalogDefault`; review moved the sheet's state into a sheet-scoped `SesoriAiCubit` (callbacks unchanged); composer wiring not in scope (#3406 merged) |
| 5 | ⚙️ [harness-picker] Agent page opens the AI sheet [step 5/10] | 4 | in PR #3413; the AI chip always shows, and a tap on a retired agent or an older bridge says why it changes nothing; accounts load for every listed harness; the account moved from the header subtitle into the chip; composer not wired (not in this step) |
| 6 | ⚙️ [harness-picker] Sesori's AI in Settings, phone and desktop [step 6/10] | 4 | in PR; Settings reads and writes Sesori's AI through step 5's `SesoriAiWriteService.of(target: <Sesori's agent id>)`, the agent page's queue; `loadAi` finds the orchestrator through its profile; an older bridge (`supportsOrchestratorHarness` false) answers the row's tap with the update line; desktop's section sits on the General tab |
| 7 | 🌿 [harness-picker] Check-ins and Skills in desktop Settings [step 7/10] | 6 | merged in PR #3424; both open inside the General tab with Back, each with its own `SesoriSettingsCubit` as on the phone; an agent row there opens the agent page inside the window, its bar kept clear of the window's close (its session closes the window and opens through `RouteDispatcher`, as a notification does); the section's Check-ins and Skills callbacks became required |
| 8 | 🌿 [harness-picker] "Moved to X" card with the earlier conversation [step 8/10] | 2 | in PR; the whole card opens the earlier conversation read-only (chevron, as the other opening cards), with "Earlier conversation" as its body; the old session is opened in the chat's own project, where the move keeps it |
| 9 | 🌱 [harness-picker] Reconcile regression docs [step 9/10] | 2-8 | not started |
| 10 | 🌿 [harness-picker] Verify the matrix and retire the plan [step 10/10] | 9 | not started |
