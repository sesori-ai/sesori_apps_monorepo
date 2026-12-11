# Competitor Ideas Tracker

No prompts, transcripts, paths or ids here. Aggregate evidence only.

| Step | Status | PR | Notes |
| --- | --- | --- | --- |
| 1/7 Plan | Merged | #3219 | n/a |
| 2/7 Deflate SSE events for apps that ask | Merged | #3220 | Live check on a sandboxed bridge with the iOS simulator app: one streamed Sesori chat turn, 231 events, 61,266 B of JSON deflated to 41,232 B (32.7% smaller; 28.3% on the wire with the 41 B AEAD overhead per frame). The benchmark tools pass `deflateEvents: false` to keep their old shape. |
| 3/7 Muse Code ACP harness package | In review | #3222 | **D3: skip `authenticate`.** Recorded live on Muse 1.4.28, logged out, in an isolated HOME: `authenticate muse-login` mints a device code at Meta and fails after 1.4 s (-32603 `url_elicitation_unsupported`, no browser); `session/new` fails at once (-32000 `auth_required`). So `AcpPlugin.authenticatesOnConnect` (new, default true) is off for Muse, and the `session/new` refusal (catalog probe and live `createSession`) maps to the typed local-login failure with the `muse login` hint. Step 4 still needs a setup-time login check. Review round 1 also made Muse, Copilot and Oh My Pi default to the session's selected reasoning level, and stopped Muse and Copilot dropping published reasoning levels while a refresh runs. **Synthesized fixtures:** there was no Muse account, so the logged-in `authenticate`, `session/new` model and effort frames are synthesized (marked in the fixture file); step 7 re-records them live and checks that Muse reports model and effort options. **Deviations from the Copilot template:** no `session/close` in Muse 1.4.28, so the probe ends its session by stopping its process (a later process doesn't list it); Muse's ACP `mode` is an approval posture (`allowAll`, `promptUnmatched`, `onRequest`, `denyUnmatched`), so it isn't offered as an agent and sessions keep Muse's default `onRequest`; no approval-registry subclass and no form elicitation, since Muse showed no form use; no skills flag; `manage-settings` is the hidden selection command. **For step 4:** Muse keeps its state under `$XDG_DATA_HOME/muse` (`~/.local/share/muse`); `muse acp --no-session-log` changes the default mode, so don't use it. |
| 4/7 Muse Code runtime setup and managed install | Not started | | |
| 5/7 Activate and brand Muse Code | Not started | | |
| 6/7 Regression docs | Not started | | |
| 7/7 Verify and retire | Not started | | |
