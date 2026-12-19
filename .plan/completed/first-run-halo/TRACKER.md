# First run in Halo, phase 1: tracker

| Step | Status | PR | Notes |
| --- | --- | --- | --- |
| 1/10 Plan and Halo ring presence | Done | #3399 | Presence ported from the round-3 prototype, ring only. Review round 1: the ring also pauses while scrolled out of its nearest scrollable; `PregoStagger` deferred to step 5; step 4 spells out the persisted `AuthUser.email`. The shader loads once per app and is kept, so a presence on the next screen draws from its first frame. Package-own tests use the unprefixed shader key (`PregoPresence.debugShaderAsset`). |
| 2/10 Halo field and motion tokens | Done | #3402 | Field inputs are `arrived` (flares once), `settled` (1.4 s into `bgSurface1`/`bgSecondary`, then no frames) and `presenceAt` (the ring's light spill from the prototype, not in the original step text). Under reduced motion the settle still dissolves. `PregoStagger` moved to step 5. Package-own tests use the unprefixed shader key (`PregoHaloField.debugShaderAsset`). |
| 3/10 Chips C | Done | #3406 | Tune control opens a flat options menu (Model row, Mode row); Model opens the orbits on an eligible touch catalog, else the model list; Mode opens the agent list. Sesori chat comes from `SesoriAgentsService.sesoriChatMatch` (unknown until profiles load, so no Mode flash) through `SessionDetailLoadedX.modeChoices`. The ⚡ pill now always shows when the model has fast mode. The orbits press-slide hand-off from the old chip was removed with it. |
| 4/10 Auth server: email me the desktop link | Done | sesori_auth_server#150 | `POST /desktop-link/email` (no body; 200 `{email}`, 409 `account_email_missing`, 429 `quota_exceeded` after 3 per account per UTC day, 502 `bad_gateway`) and `desktop_link_emailed` in the closed schema. Merged 2026-12-19, auto-deploys. |
| 5/10 Splash and sign-in in Halo | Done | #3410 | `PregoStagger` (label 120, headline 240, body 480, actions 680 ms, each a `gentle` emphasized fade-up) lands here with a catalog entry. Splash: ring, "Sesori", "Your agents, in one conversation" (round 3 prototype). Sign-in: "Welcome to Sesori", "Your computer's AI, / in your pocket.", A2 body. The desktop brand panel uses the same pitch. `SesoriBackgroundWidget` and its `bkg_webp` assets are retired (no users left). Native launch screen (coordinator decision): plain Halo field colour on iOS (regenerated with `flutter_native_splash`) and Android (hand-kept launch theme, `values-night` added, icon and overlay image removed); the 1.x launch PNGs, Android monogram drawables and the unused constraintlayout dependency are gone. Review round: platform `android:windowSplashScreenAnimatedIcon` on API 31+, `android:windowBackground` on the launch theme, appcompat declared directly (dropping constraintlayout had removed it), and the splash retry panel flows below the branding in a scroll view when space is short. Android cold launch checked on an API 36 emulator, light and dark. |
| 6/10 Connect screen in Halo | Done | #3412 | `ConnectArrivalHold` delays the home leaving `connectSetup` by 1.6 s (arrived ring, field flare, light haptic). The account comes from `SettingsCubit`, provided lazily on `SesoriHomeScreen`. The field sits behind the home Scaffold while the connect screen shows. The rotation stale-visibility case does not reproduce here (ring at the top), so `PregoPresence` is unchanged. `ConnectionGraphic` and its assets retired. Desktop has no connect screen, so no desktop renders. |
| 7/10 Email me the link in the app | Done | #3446 | "Email me the link" under "Copy link"; each answer inline under the button (sent names the address; no email, daily limit and couldn't send each say why). Matches status and error together; any other answer shows "Couldn't send" and goes to failure reporting. Its own small `DesktopLinkEmailCubit` on the button, not `ProjectListCubit`. `desktop_link_emailed` is phone-only, so the desktop contract test checks its name against the server schema separately. |
| 8/10 Picker and getting ready in Halo | Done | #3411 | Round-5 layout (see plan, "A5, round 5"). Which tool goes where is `SesoriFirstRunChoice` in `module_core` (unit-tested), not in the view. Every Set up, Sign in and Install opens the existing harness settings list, not a per-harness page (desktop has no deep link yet). Follow-up 44e5bef2a3: Install, Sign in and Set up now open that tool's own settings page; the best pick's Set up still opens the list. Privacy note and a Settings link stay under the choices. |
| 9/10 Hand-off into the chat | Done | #3419 | Phone only: `FirstRunHandOff` (app) hosts the field behind the first run and the chat it opens; the chat fades in over the last 40 % of the field's 1.4 s settle, also under reduced motion. Also fixes the phone first run's doubled status-bar inset (the banner's SafeArea plus the view's own). Desktop keeps a plain page (round-5 desktop mocks are flat, and its toolbar band is opaque). |
| 10/10 Verify and retire | In review | (PR pending) | Matrix below, all on a fully local stack: auth server (origin/master, fake email sender, throwaway keys and Mongo), relay and a sandboxed bridge from this branch; no production account. Regression docs reconciled. The plan's step 2 "catalog entries" for `PregoMotion` never shipped (the tokens appear only inside the Halo field preview); left as is. |

## Step 10 verification matrix (2026-12-19)

Headless iOS simulator (slot 2, iOS 27.1, iPhone Duo form factor), driven by a
throwaway integration test (not committed) against a local auth server with a
fake email sender, a local relay and a sandboxed bridge signed in to a
throwaway local account. Light and dark are the simulator's appearance.
Reduced motion is Flutter's `disableAnimations` set through the test binding:
the simulator's own Reduce Motion default did not reach the app, so the iOS
Settings toggle itself was not exercised.

| Cell | Light | Dark | Reduced motion | How |
| --- | --- | --- | --- | --- |
| Splash → sign-in, A2 copy | Pass | Pass | Pass | Recorded from cold launch; A2 copy on screen |
| Never-paired connect: waiting, A1 tools, share sheet, copy link | Pass | Pass | Pass | Fresh account with no bridges; "Signed in as ‹email› with Email"; Copy link put `https://sesori.com/desktop/` on the clipboard; share sheet opened with the desktop page (light) |
| Arrival when a sandboxed bridge with a dev account signs in | Pass | Pass | Pass | Bridge started while listening; "Connected" ~1 s later, then the picker ~2 s after |
| "Still waiting?" after ~2 min | Pass | | | Appeared 120 s after the connect screen, under the Windows line |
| Email me the link, local auth server + fake sender, and the capped case | Pass | | | Three taps: "Email sent" each, three emails captured by the fake sender; fourth: "Daily limit reached". Server tests: 14/14 route and content, 149/149 analytics schema |
| Picker with ready AIs, and the no-AI-ready two suggestions | Pass | Pass | | No tool on PATH: best pick + OpenCode + Other options; OpenCode on PATH: single "Use OpenCode" card |
| Getting ready → hand-off into the chat without a flash | Pass | Pass | Pass | Recorded; field settles into the chat surface, no light frame in dark |
| Chips C: Sesori chat (Model only), OpenCode agent session (Model + Mode) | Pass | Pass | | Options menu: Sesori chat Model row only; OpenCode session Model and Mode rows |

Widget suites re-run on the branch: app `test/features/{sesori,login,splash}`
(127), module_app_ui `test/features/sesori` (244), module_prego (589), all
passing.
