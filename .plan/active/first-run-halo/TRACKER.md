# First run in Halo, phase 1: tracker

| Step | Status | PR | Notes |
| --- | --- | --- | --- |
| 1/10 Plan and Halo ring presence | In review | #3399 | Presence ported from the round-3 prototype, ring only. Review round 1: the ring also pauses while scrolled out of its nearest scrollable; `PregoStagger` deferred to step 5; step 4 spells out the persisted `AuthUser.email`. The shader loads once per app and is kept, so a presence on the next screen draws from its first frame. Package-own tests use the unprefixed shader key (`PregoPresence.debugShaderAsset`). |
| 2/10 Halo field and motion tokens | Not started | | |
| 3/10 Chips C | Not started | | |
| 4/10 Auth server: email me the desktop link | Not started | | sesori_auth_server, base `master`; owner deploys and adds the email provider key. |
| 5/10 Splash and sign-in in Halo | Waiting on LSTC | | |
| 6/10 Connect screen in Halo | Waiting on LSTC | | |
| 7/10 Email me the link in the app | Waiting on 4 (deployed) and 6 | | |
| 8/10 Picker and getting ready in Halo | Waiting on LSTC | | |
| 9/10 Hand-off into the chat | Waiting on LSTC | | |
| 10/10 Verify and retire | Not started | | |
