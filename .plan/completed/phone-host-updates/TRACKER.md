# phone-host-updates tracker

| Step | Status | PR |
| --- | --- | --- |
| 1 Raise the plan | Merged; all questions decided | #3497 |
| 2 Bridge | Merged (step 3 folded in) | #3500 |
| 3 Desktop | Merged in step 2's PR | #3500 |
| 4 Phone | Merged | #3503 |
| 4b Linux systemd restart | Merged | #3505 |
| 5 Regression docs | Merged | #3508 |
| 6 Verify and retire | PR open; every cell passes; step 5 doc corrections folded in | step 6 PR |

## Verification results

| Cell | Result | Date (UTC) |
| --- | --- | --- |
| Service, backends, mappings, timeout, gate | Pass: step 2 tests, green in #3500 and on main | 2026-12-20 |
| Desktop check answer, availability before `ready` | Pass: step 3 tests, green in #3500 | 2026-12-20 |
| Row states, taps, toasts, precedence | Pass: step 4 and 4b tests, green in #3503 and #3505 | 2026-12-20 |
| CLI: check installs a newer release | Pass. Managed 1.15.0 build (main with `bridgeVersion` lowered, uncommitted) in the sandbox HOME, `SESORI_NO_UPDATE` set: the row went Check for updates → Checking → "Sesori Bridge 1.16.0 installed · Restart the bridge on that computer to finish". The install root then held the 1.16.0 binary, manifest 1.16.0 and an `appliedPendingActivation` 1.15.0 → 1.16.0 record; the tap opened the restart-only sheet ([checking](https://github.com/sesori-ai/sesori_apps_monorepo/blob/pr-media/phone-host-updates-verify/install-2-v2.png), [installed](https://github.com/sesori-ai/sesori_apps_monorepo/blob/pr-media/phone-host-updates-verify/install-3-v2.png), [sheet](https://github.com/sesori-ai/sesori_apps_monorepo/blob/pr-media/phone-host-updates-verify/install-4-v2.png)) | 2026-12-20 |
| CLI: up to date, then cannot update | Pass. Managed 2.0.0 build: a check ended "Up to date" ([screenshot](https://github.com/sesori-ai/sesori_apps_monorepo/blob/pr-media/phone-host-updates-verify/up_to_date-3-v2.png)). Source run (`dart run bin/bridge.dart`): "This bridge wasn't set up by the installer…", and the tap opened the manual sheet ([screenshot](https://github.com/sesori-ai/sesori_apps_monorepo/blob/pr-media/phone-host-updates-verify/cannot_update-2-v2.png)) | 2026-12-20 |
| Desktop: check finds an update, restart row takes over | Pass. Main bridge under the new `bridge/app/tool/fake_desktop_control_peer.dart`: the peer got `check_for_updates`, sent `update_availability(2.0.1)` then `update_check_finished(ready)`, and the row became "Restart to update · Sesori Desktop 2.0.1 is ready" ([screenshot](https://github.com/sesori-ai/sesori_apps_monorepo/blob/pr-media/phone-host-updates-verify/desktop_ready-3-v2.png)). With `failed`: "Couldn't update: Sesori Desktop couldn't check for updates" ([screenshot](https://github.com/sesori-ai/sesori_apps_monorepo/blob/pr-media/phone-host-updates-verify/desktop_failed-3-v2.png)) | 2026-12-20 |
| Offline and busy taps | Pass. A tap while checking showed "Already checking for updates"; with the bridge stopped a tap showed "That computer is offline" ([screenshot](https://github.com/sesori-ai/sesori_apps_monorepo/blob/pr-media/phone-host-updates-verify/offline-2-v2.png)) | 2026-12-20 |
| Older bridge | Pass. Source bridge at 59dfce54b3 (before step 2; `GET /host-update` 404): "Update the bridge to check from here", and the tap opened the manual sheet ([screenshot](https://github.com/sesori-ai/sesori_apps_monorepo/blob/pr-media/phone-host-updates-verify/too_old-2-v2.png)) | 2026-12-20 |
| Linux systemd restart | Pass, 6 of 6. Debian 13 systemd container (Docker Desktop, arm64), managed linux-arm64 1.15.0 build as a system service, each case a real install of v1.16.0. `Restart=always`: restartable, 202, exit 0, systemd restarted it (MainPID 171 → 294, NRestarts 1), health 1.15.0 → 1.16.0. `Restart=on-success`: the same (524 → 603). `RemainAfterExit=yes`, `RestartPreventExitStatus=0`, `Restart=no` and a `bash -c` parent (logged "isn't sesori-test.service's main process") each reported `restartable: false` and answered 409, with the bridge left running | 2026-12-20 |

Setup notes for reruns:

- The iOS cells ran on `sesori-dev-1` (headless) with `client/app/integration_test/host_update_sim_test.dart`
  (`--dart-define=HOST_UPDATE_SCENARIO=...`), against bridges in an `l3-sandbox.sh` HOME.
- On macOS give the sandbox HOME as its real path (`/private/tmp/...`). Under `/tmp/...` the executable resolves through
  the symlink, misses the managed path, and the bridge reports `cannot_update(not_managed_install)`.
- A lowered version below 2.0 makes the phone's home show "Update Sesori on this computer"; Settings stays reachable.
- The cells ran on main at a935d81f7d (step 4b). Main since gained #3508 (docs) and fd472c44c9, which only changes a
  shutdown that lands while an install is running; no cell shut down mid-install.
- The bridge shows under the synthetic nickname "Studio Mac" (set on the dev account's bridge record), so no real
  computer name appears in the screenshots.
- `fake_desktop_control_peer.dart` runs only with an `l3-sandbox.sh` HOME and a data dir and token file inside it; see
  its header for the invocation.
- The integration test finds Home by the Settings gear (chat and outdated-bridge homes) or the first-run Settings label,
  checks the signed-in email before acting, cues no screenshot until that check passes, and never prints screen
  contents.
- About 10 unauthenticated GitHub API calls in all.

## Final Disposition

Retired on 2026-12-20. Every step merged and every verification cell passed. Step 6 also folded in two corrections to the
step 5 regression docs: the managed layout the installed/up-to-date cells need, and the Desktop check's failure
semantics.
