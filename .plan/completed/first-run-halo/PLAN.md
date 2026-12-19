# Sesori 2.0 first run in Halo, phase 1

## Goal

Make the first five minutes calm, clear and working for non-programmers: a
Halo-styled first run (splash, sign-in, connect your computer, pick an AI,
getting ready, hand-off into the chat), with Sesori's presence shown as the
Halo ring, in light and dark, with reduced motion respected. Keep and improve
every pairing tool main already has, because pairing is the biggest drop in
the funnel (GA4, new users 2026-11-01 to 2026-12-12: Android 576 signed in →
138 paired, iOS 303 → 97).

Design source (outside the repo): the first-run proposal, rounds 1–3, with
storyboards for the ring in light, dark and reduced motion. The prototype on
branch `proposal/first-run` is a reference to port from, never to merge.

## Decisions (final)

- **Presence: Halo ring**, a fragment shader (no Rive, no paid motion work),
  light and dark, with reduced motion holding a still frame in every phase.
- **A1:** the Halo connect screen keeps main's share sheet ("Send link to my
  computer"), "Copy link", the "Prefer the terminal?" commands, "Why is this
  needed?" and "Need help?". The link is `https://sesori.com/desktop/`
  (`BridgeInstall.desktopDownloadUrl`), never `sesori.com/download`. One line
  for Windows: use the terminal command.
- **A2:** the sign-in says plainly that Sesori runs on the user's Mac, Linux or
  Windows computer with an AI tool they have, and that they connect it next.
- **A3: "Not at your computer? Email me the link"** is in phase 1: an
  auth-server endpoint that sends one email to the account's own address, the
  client button with an inline confirmation, and a `desktop_link_emailed`
  analytics event.
- **A4:** the connect screen shows "Signed in as ‹email› with ‹provider›", and
  after about 2 minutes of listening a quiet "Still waiting?" checklist.
- **A5, as amended:** when no AI is ready on the computer, show two suggestions
  side by side and don't funnel to one tool: (a) best experience, Claude Code
  or Codex; (b) free, OpenCode with free models. Each keeps the phone-side
  install or set-up path that exists today.
- **A5, round 5 (replaces the two side-by-side suggestions):** with no tool
  ready, the left card is the best pick, "Claude Code or Codex", and the only
  filled button; the right column holds OpenCode ("Free models, no account
  needed", checked against opencode.ai on 2026-12-17) above "Other options"
  (real harness marks and "N more AI tools"). "Other options" opens a bottom
  sheet on the phone and an anchored menu on desktop, never a page, and lists
  each tool as Ready, "Installed · needs sign-in" [Sign in] or "Not installed"
  [Install] through its existing set-up path. An installed but signed-out tool
  takes the left card with Sign in; one ready tool gets a single "Use ‹tool›"
  card with the alternatives behind a quiet "Other options" line; several ready
  get a pick list with one preselected, then "Use ‹tool›". Getting ready shows
  the presence ring waiting instead of a spinner.
- **Chips, option C:** Model sits behind one small tune control. Sesori's own
  chat never shows Mode (it runs as Build). Agent sessions on a harness with
  more than one selectable agent keep Mode as a second row behind the same
  control, defaulting to the first selectable agent as today.
- **Non-programmers first.** Copy avoids "bridge", "relay" and CLI wording on
  first-run screens. Desktop launch-at-login stays silent (no new UI).
- **Out of scope: the opening turn** (Sesori's first message and starter
  chips). Another design is being mocked. Phase 1 leaves a clean seam for it:
  the first-run screens never render Sesori's first message. The hand-off ends
  in the regular Sesori chat, so a later opening changes only the bridge's
  first-run prompt and adds one-tap cards inside the chat transcript, without
  touching any first-run screen.

## Current behaviour (origin/main 7f8445a966)

- Splash (`client/app/lib/features/splash/splash_screen.dart`) and sign-in
  (`client/app/lib/features/login/login_screen.dart`): illustrated landscape,
  "Welcome to Sesori", no word about needing a computer.
- Connect (`client/app/lib/features/sesori/onboarding/onboarding_view.dart` and
  friends): static `ConnectionGraphic`, "Waiting for your computer…", the
  desktop card with share sheet and copy link, terminal commands. Pairing is
  implicit (same account) and has no arrival moment.
- Picker (`client/module_app_ui/lib/src/features/sesori/sesori_first_run_view.dart`):
  alphabetical, not-installed rows first, no brand marks; "Getting everything
  ready…" is a bare spinner.
- Composer: model and Mode chips always visible (`agent_model_buttons.dart`).
- Desktop: the login brand panel keeps the 1.x tagline
  (`client/desktop/lib/features/login/login_brand_panel.dart`).

## Overlap: `launch-straight-to-chat`

A parallel PR (branch `feat/launch-straight-to-chat`) removes the full-screen
"Waiting for your computer…" gate for paired users and moves loading and
offline states into the chat. It touches the phone onboarding folder
(`onboarding_view.dart`, `bridge_offline_view.dart`, the disconnected slivers,
renamed to `connect_setup_slivers.dart`), `sesori_home_screen.dart`, the
desktop Sesori screen, a new `SesoriHomeSurface` in `module_core`, and the
shared `module_app_ui` l10n files. Steps marked **after LSTC** start only once
that PR has merged, and branch from the `main` that contains it.

## Steps

Titles use `<emoji> [first-run-halo] <description> [step x/10]`.

1. 🌿 **Plan, and the Halo ring presence in Prego.** `PregoPresence`
   (`module_prego/lib/components/presence/`) drawn by
   `module_prego/shaders/prego_presence.frag`, with phases resting, waiting and
   arrived; presence colour tokens (`presenceAzure`, `presenceCyan`,
   `presenceViolet` on `PregoColorsX`, light and dark); reduced-motion still
   frame; stops under a hidden route; decorative for screen readers. Design
   catalog "Presence → Phases" and manifest entry. Widget tests. Touches only
   `module_prego`, `design_catalog`, `docs/regression/design-catalog.md` and
   this plan.
2. 🌿 **Halo field and motion tokens in Prego.** `PregoHaloField`: the
   background shader (ink navy veil and grain in dark, cool paper wash in
   light), an `arrived` input that flares the veil once for arrivals, a
   `presenceAt` input where the ring's light spills onto the field, and a
   `settled` input that eases it exactly into a target surface colour
   (`bgSurface1` dark, `bgSecondary` light) so the hand-off has no flash, then
   stops drawing frames; reduced motion freezes it to a still frame.
   `PregoMotion` tokens (quick 200, standard 360, gentle 600, slow
   900 ms; emphasized, standard and exit curves); `PregoPresence` moves its
   curve onto the token. Catalog entries and tests. `module_prego` only. The
   paced label → headline → body → actions entrance (`PregoStagger`) is not
   built here: it arrives with its first consumer, the splash and sign-in in
   step 5.
3. 🌱 **Chips C.** One tune control in the composer opens a sheet with a Model
   row, plus a Mode row only for non-Sesori sessions with more than one
   selectable agent. Sesori's chat never shows Mode: `SessionDetailCubit`
   resolves the selectable agents (empty for the Sesori chat), so the widget
   only renders what it gets. Files:
   `module_app_ui/.../session_detail/widgets/agent_model_buttons.dart` and the
   composer row it sits in. Independent of LSTC, but rebase if
   `session_detail_body.dart` conflicts. Updates
   `docs/regression/session-creation-and-options.md`.
4. ⚙️ **Auth server: email me the desktop link** (repo `sesori_auth_server`,
   base `master`). An authenticated route that sends one email to the
   signed-in account's own address (no address in the request): the desktop
   link, the terminal commands per OS, and "Sign in with ‹provider› as you did
   on your phone". Rate-limited per account (a small daily cap); returns the
   address it sent to, for the inline confirmation. A send client for the
   email provider already used for webhooks (Resend), behind the existing
   config pattern; no drip, no list. Adds `desktop_link_emailed` to the auth
   server's closed analytics schema. The account email is not on the client
   today (`AuthUser` in `sesori_shared` has id, provider, provider user id and
   an optional username), so the server also returns the account's email as
   an optional `email` on the user object it already sends (sign-in responses
   and `/auth/me`). Tests with a fake sender.

   **`AuthUser.email` and what it touches.** The monorepo half (`AuthUser`
   gains `required String? email`, regenerated) lands in step 6's PR, which
   first shows it. `TokenStorageService.saveUser` writes `jsonEncode(user.toJson())`
   to secure storage and `getUser` restores it with `AuthUser.fromJson`
   (`client/module_auth/lib/src/storage/token_storage_service.dart`), so the
   email is stored with the account on mobile and desktop. That is intended:
   it is the user's own address, kept in the same encrypted store as the
   tokens and cleared with them on sign-out, and it lets the connect screen
   name the account after a restart without a network call. Stored shapes:
   - old: `{"id": "…", "provider": "google", "providerUserId": "…", "providerUsername": "…" | null}`
   - new: the same plus `"email": "…" | null`.

   Compatibility checks, each a test in step 6's PR (bridge, mobile and
   desktop share `AuthUser` and `module_auth`):
   - new app, old stored user without `email`: decodes, `email` is null, the
     screen reads "Signed in with ‹provider›", and the next sign-in or
     `/auth/me` fills it in;
   - new app, new user with an email: `toJson` → `fromJson` round trip keeps it;
   - new app, old server (no `email` in responses): null, as above;
   - old app or old bridge, new server: the extra key is ignored (these models
     don't use `disallowUnrecognizedKeys`), checked by decoding a new-server
     `/auth/me` fixture with the current bridge `AuthMeResponse`;
   - downgrade, old app reading a new stored user: the extra key is ignored,
     so sign-in state survives.

   Deploying and
   adding the provider's API key and sending domain to the production env is
   the owner's job; the client step only ships after that deploy.
5. 🌿 **Splash and sign-in in Halo (after LSTC).** Halo field plus presence
   (resting) on the splash and sign-in, with the A2 copy. The desktop login
   brand panel drops the 1.x tagline for the 2.0 line. Files: `splash_screen.dart`,
   `login_screen.dart`, `login_brand_panel.dart`, l10n. Updates
   `docs/regression/account-and-onboarding.md`.
6. ⚙️ **Connect screen in Halo (after LSTC).** The never-paired connect screen
   in Halo: label, two-tone headline, presence waiting → arrived (with a light
   haptic) when the computer connects, then the next screen. A1 tools restyled
   (share sheet primary, copy link to `sesori.com/desktop/`, Windows line,
   terminal commands, why and help). A4: "Signed in as ‹email› with
   ‹provider›" from `AuthUser` (through the module_core cubit that already
   exposes it, never a `module_auth` type in the shell); without an email
   (server not yet deployed) it reads "Signed in with ‹provider›". The
   "Still waiting?" checklist appears after about 2 minutes of waiting (one
   timer in the view). Arrival is driven by the existing home state after LSTC
   (the never-paired surface turning into the first-run surface), with no new
   listener in the view. Files: the onboarding
   folder as it is after LSTC, `bridge_install.dart`, l10n. Updates
   `account-and-onboarding.md`. Verification: a retained scroll child that
   changes size without scrolling (for example rotation, 740→360 px tall at
   y=430) can leave the ring's visibility stale until the next scroll. Check
   this on the connect screen. If it reproduces, rerun the post-frame
   visibility check on metrics changes (`didChangeMetrics` / a size change).
7. 🌿 **"Email me the link" (after steps 4 deployed and 6).** Secondary action
   on the connect screen; inline confirmation names the address; a refused or
   capped send says why (no swallowed tap). `DesktopLinkEmailApi` (on
   `AuthenticatedHttpApiClient`) → `DesktopLinkEmailRepository` → a small
   `DesktopLinkEmailService` that sends and, on the server's success, reports
   the new closed `ProductAnalyticsEvent.desktopLinkEmailed` through
   `ProductAnalyticsService`. The connect view's cubit calls the service; the
   project-inventory service keeps only its existing link events.
8. ⚙️ **Meet Sesori picker and getting ready in Halo (after LSTC).** Ready AIs
   first with `PregoBrandLogo`, laid out per "A5, round 5" above (the four
   cases and "Other options"), each tool through its existing install or
   set-up path. Getting ready shows the presence
   waiting instead of a bare spinner. Files: `sesori_first_run_view.dart`, the
   phone and desktop home surfaces as they are after LSTC, l10n. Updates
   `docs/regression/sesori-home-and-first-run.md`.
9. 🌿 **Hand-off into the chat (after LSTC).** When the first chat opens, the
   field settles into the chat's own surface colour and the presence fades,
   so the chat appears without a flash in either theme. Owner: the first-run
   surface in the home screen hosts the field above both the first-run view
   and the chat, and the trigger is the existing home state switching from
   first run to chat (no new stream). No first message is rendered by
   first-run code (the opening seam above).
10. 🌱 **Verify and retire.** Run the matrix below, record it in the tracker,
    reconcile the regression docs, and move the plan to
    `.plan/completed/first-run-halo/`.

Steps 1–4 can run now and in parallel; 5, 6, 8 and 9 wait for LSTC; 7 waits for
4 (merged and deployed) and 6.

## Verification

Highest level: L3 Release for `account-and-onboarding.md` and
`sesori-home-and-first-run.md`, plus L2 for `design-catalog.md`.

Matrix for step 10, headless iOS simulator only, fixture or dev-account data:

| Cell | Light | Dark | Reduced motion |
| --- | --- | --- | --- |
| Splash → sign-in, A2 copy | ✓ | ✓ | ✓ |
| Never-paired connect: waiting, A1 tools, share sheet, copy link | ✓ | ✓ | ✓ |
| Arrival when a sandboxed bridge with a dev account signs in | ✓ | ✓ | ✓ |
| "Still waiting?" after ~2 min | ✓ | | |
| Email me the link against a local auth server with a fake sender, and the capped case | ✓ | | |
| Picker with ready AIs, and the no-AI-ready two suggestions | ✓ | ✓ | |
| Getting ready → hand-off into the chat without a flash | ✓ | ✓ | ✓ |
| Chips C: Sesori chat (Model only), an OpenCode agent session (Model + Mode) | ✓ | ✓ | |

Each step also runs its own widget tests, analyze and format, and a short
simulator recording for anything that moves.

Accepted reduced coverage: the user accepted closing this plan with the
coverage that step 10 did not run (listed per regression level in
`TRACKER.md`, "Coverage per regression level") on 2026-12-19. The
first-run-opening plan's final step retests only the picker (nothing ready,
signed out, one and several ready, the "Other options" sheet) and the
hand-off into the chat. Splash, sign-in, connect and "Email me the link" are
not run again there.

## Complexity budget

- Step 1: one ticker and four animation controllers inside `PregoPresence`,
  plus one cached compiled shader program per app. No timers, no global
  clocks, nothing persisted.
- Step 6: one 2-minute timer in the connect view for "Still waiting?".
- Step 4: one per-account daily counter on the auth server for the cap.
- Deliberately not added: a presence "speaking", "success" or determinate
  progress state (they belong to the opening), a presence travelling between
  screens (later "presence everywhere"), a live bridge-progress stream, a
  QR code, any drip or reminder email.

## Cleanup assessment

- Step 6 retires `ConnectionGraphic` (`client/app/lib/core/widgets/connection_graphic.dart`)
  if nothing else uses it after the restyle.
- Step 8 removes the old picker's alphabetical ordering and the bare spinner.
- Step 9 removes nothing; launch-to-chat states belong to LSTC.
- No client-bridge wire contract changes. Step 4 adds one auth route and an
  optional `email` on the auth server's user object; with step 6 it also
  enters `AuthUser` and the user record persisted by `TokenStorageService`
  (shapes and checks in step 4).

## Plan review

Reviewed with `architecture-plan-review` (sub-agent): five findings, all
applied as plan text (account email source for A4, owner of the email send,
hand-off owner and trigger, arrival state source, where the Mode decision
lives). No locked decision changed. The step 1 implementation review approved
with no findings.

## Risks

- Shader cost on low-end Android: the ring repaints only its own small layer;
  the field (step 2) is one full-screen shader on first-run screens only, and
  stops under reduced motion and hidden routes.
- Light-mode glow can read muddy; the ring uses deeper pigments in light mode
  (tokens), checked in both themes per step.
- The email step depends on an owner-run deploy and provider set-up; until
  then step 7 stays unmerged rather than shipping a button that fails.
- GA4: the `desktop_link_shared` and `install_command_copied` counts were not
  readable when this plan was written (local `gcloud` auth needs an
  interactive re-login); the A3 decision stands regardless.

## Later (rough)

- The opening turn: Sesori's first message and one-tap cards in the chat, once
  the calmer design is settled. Drops into the seam above; the presence then
  gains speaking and success.
- Presence everywhere: the ring in the chat header and desktop sidebar,
  showing thinking, waiting on you and done.
- Restyle the rest of the app into Halo, one surface at a time.
- A Windows build of Sesori Desktop, sized from the OS split of install
  command copies.
- An "I don't have a computer" path tied to the managed-cloud direction.
