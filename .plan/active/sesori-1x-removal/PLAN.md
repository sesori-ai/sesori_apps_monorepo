# Sesori 1.x removal

Remove the 1.x code and contracts that Sesori 2.0 kept alive only for v1.16 apps, bridges older than 2.0 and
pre-pivot state. [CLEANUP.md](CLEANUP.md) is the source ledger: every entry says what the code is, where it lives and
why it was kept. The pivot that produced it is in `.plan/completed/sesori-pivot/` (its `PLAN.md` "Later phases", its
`TRACKER.md` and `V1-FEATURE-AUDIT.md`, where the user's per-feature answers live).

This plan is rough on purpose. Each phase below is a what-and-why; it becomes its own detailed plan or plan step,
with steps, PR boundaries and a verification matrix, when it starts.

## Rules carried over from the pivot

- No 1.x feature is removed without the user's explicit yes for that feature (2026-12-09). The audit records which
  features are already approved; a removal PR for anything else can be built but merges only after the user says yes.
- Wire contracts a v1.16 app or an older bridge still uses stay until that side is rare enough, which the phase that
  removes them states and checks first (app version share for v1.16 apps, bridge version share for old bridges).
- Removals keep what 2.0 reuses: the send-to-session summary-and-merge backend (for `merge_agent` and `move_agent`),
  the 1.x model/effort picker code (moved, not deleted, for Sesori's composer), and the hidden command picker (23).
- Regression docs that name a removed item are updated in the same PR.

## Phases

1. **Dead client code with no wire impact.** Only what nothing in 2.0 reads: the session-list plumbing with no
   production caller, unread-session display, the leftover l10n strings, assets and analytics enum values, desktop
   flags and routes the ledger lists. Two ledger items look dead but are not, so they go only after their readers
   move: the project inventory and catalog rescan still feed the computer status (Sesori's home, the desktop shell,
   the onboarding analytics) until a lean computer-status source replaces them, and the session launch plumbing
   still feeds `SessionDetailCubit` until the 1.x session page goes. Why first: client-only, no version gate, and it
   shrinks the code later phases have to reason about.
2. **Approved feature removals that had no pivot step.** The pivot's "Later phases" item 4 lists them by audit
   number: approval mode for Sesori sessions (30, done: Sesori's composer no longer shows the shield), session
   question pages (32), PR tracking other than the PR monitor (46), the YOLO setting (56, removed only in the same
   verified change that lands its replacement: auto mode or auto-approve per harness, with refusals routed to the
   phone), the warm-harness toggle (57, done: warm-up always runs; its wire stays for v1.16 apps) and 67. CLEANUP.md
   records each one's state. Check each against `main` first, since steps 25–31
   may have taken part of one. Why: the user already said yes, and some still show in 2.0 screens.
3. **Bridge routes, fields and events kept for v1.16 apps.** Session, project, folder, fork, search, scheduled-task
   and profile-less PR-watch routes, the `session.unseen_changed` event, session metadata generation, push paths for
   user-visible sessions, wire fields such as `autoMerged`, and the request-side `COMPATIBILITY` defaults that
   let this bridge read v1.16 apps' requests. Why: each costs upkeep on every bridge change, but
   removing one breaks v1.16 apps, so this waits for their share to drop.
4. **Client fallbacks for bridges older than 2.0.** Response-side only: `COMPATIBILITY` defaults on models the app
   decodes from an older bridge, the per-feature older-bridge results, notices and strings, and nullable
   `checkIns`. Why: the 2.0 app gates old bridges behind the update page, so these matter only to the 1.x session
   page that still opens from a notification; they go when that page goes. `bridgeKind`'s default is separate: the
   update gate reads it for every outdated bridge, so it stays until pre-1.9.1 bridges no longer need update
   instructions. Request-side defaults that let a newer bridge read requests from v1.16 apps are not part
   of this phase: they belong with phase 3 and wait on v1.16 app share, not bridge share.
5. **1.x end of support.** The 1.x task runner and task adoption, the outside-session Sesori tool groups (`tasks`,
   `pages`/`send_page`, 1.x `wake_ups`, the toggle-based grant), the 1.x routes (70) and the reporting mapping for
   `first_session_run`. Why: these keep 1.x apps and computers without a profile working, so they go only when 1.x
   support ends.

## Verification

Each phase's own plan records its matrix. The floor: the touched packages' analyze, format and tests; an L3 run on a
headless iOS simulator for any phase that changes what a screen shows; and, for phases 3–5, a check that the 2.0 app
and the then-current minimum bridge still work end to end, with the cut-off version stated.

## Open questions

- When phases 3–5 may start: the version-share thresholds are the user's call, asked when phase 3 is planned.
