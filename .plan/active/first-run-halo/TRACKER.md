# First run in Halo, phase 1: tracker

| Step | Status | PR | Notes |
| --- | --- | --- | --- |
| 1/10 Plan and Halo ring presence | In review | #3399 | Presence ported from the round-3 prototype, ring only. Review round 1: the ring also pauses while scrolled out of its nearest scrollable; `PregoStagger` deferred to step 5; step 4 spells out the persisted `AuthUser.email`. The shader loads once per app and is kept, so a presence on the next screen draws from its first frame. Package-own tests use the unprefixed shader key (`PregoPresence.debugShaderAsset`). |
| 2/10 Halo field and motion tokens | In review | #3402 | Field inputs are `arrived` (flares once), `settled` (1.4 s into `bgSurface1`/`bgSecondary`, then no frames) and `presenceAt` (the ring's light spill from the prototype, not in the original step text). Under reduced motion the settle still dissolves. `PregoStagger` moved to step 5. Package-own tests use the unprefixed shader key (`PregoHaloField.debugShaderAsset`). |
| 3/10 Chips C | In review | #3406 | Tune control opens a flat options menu (Model row, Mode row); Model opens the orbits on an eligible touch catalog, else the model list; Mode opens the agent list. Sesori chat comes from `SesoriAgentsService.sesoriChatMatch` (unknown until profiles load, so no Mode flash) through `SessionDetailLoadedX.modeChoices`. The ⚡ pill now always shows when the model has fast mode. The orbits press-slide hand-off from the old chip was removed with it. |
| 4/10 Auth server: email me the desktop link | Not started | | sesori_auth_server, base `master`; owner deploys and adds the email provider key. |
| 5/10 Splash and sign-in in Halo | In review | #3410 | `PregoStagger` (label 120, headline 240, body 480, actions 680 ms, each a `gentle` emphasized fade-up) lands here with a catalog entry. Splash: ring, "Sesori", "Your agents, in one conversation" (round 3 prototype). Sign-in: "Welcome to Sesori", "Your computer's AI, / in your pocket.", A2 body. The desktop brand panel uses the same pitch. `SesoriBackgroundWidget` and its `bkg_webp` assets are retired (no users left). Native launch screen (coordinator decision): plain Halo field colour on iOS (regenerated with `flutter_native_splash`) and Android (hand-kept launch theme, `values-night` added, icon and overlay image removed); the 1.x launch PNGs, Android monogram drawables and the unused constraintlayout dependency are gone. Android checked with `aapt2 compile` only. |
| 6/10 Connect screen in Halo | Waiting on LSTC | | |
| 7/10 Email me the link in the app | Waiting on 4 (deployed) and 6 | | |
| 8/10 Picker and getting ready in Halo | Waiting on LSTC | | |
| 9/10 Hand-off into the chat | Waiting on LSTC | | |
| 10/10 Verify and retire | Not started | | |
