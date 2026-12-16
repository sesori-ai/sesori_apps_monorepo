# harness-accounts tracker

Q3–Q7 decided 2026-12-14. Q2 (picker placement) in [QUESTIONS.md](QUESTIONS.md) is moot: the 2.0 app creates no plain session. Q1 is moot:
step 5 replaced the Codex `chatgptAuthTokens` design with one `CODEX_HOME` per account. Follow-up decisions (scheduled tasks deferred, remembered
account in step 2, re-sign-in keeps the account id) recorded in step 1c.

| Step | Title | Depends on | Status |
|---|---|---|---|
| 1 | 🌿 [harness-accounts] Plan multiple harness accounts [step 1/10] | — | merged (#3325), decisions recorded in step 1b |
| 2 | 🚧 [harness-accounts] Account storage, wire fields and routes [step 2/10] | 1 | merged (#3328) |
| 3 | ⚙️ [harness-accounts] Plugin interface for accounts [step 3/10] | 2 | merged (#3332) |
| 4 | 🚧 [harness-accounts] Claude Code accounts through setup-token [step 4/10] | 3 | merged (#3339) |
| 5 | ⚙️ [harness-accounts] Codex account homes and sign-in [step 5/10] | 3 | merged (#3336); replaced the `chatgptAuthTokens` design with per-account `CODEX_HOME` (five rules in PLAN.md); `forgetAccount` gained `stateDirectory`; Codex accounts macOS and Linux only; capability declared in step 6 |
| 6 | 🚧 [harness-accounts] Codex account servers and thread routing [step 6/10] | 5 | merged (#3338); routing map lives in `CodexAccountServerService` (no separate tracker class); account servers stop with the shared connection and, from step 6b, on removal; declares the accounts capability (macOS and Linux) |
| 6b | 🌿 [harness-accounts] Codex stops an account's server on sign-out or removal [step 6b/10] | 4, 6 | merged (#3345); `stopAccountProcesses` moves the account's threads to the shared server, stops its app-server and ends running turns with the account-removed row |
| 7 | ⚙️ [harness-accounts] Accounts in harness settings [step 7/10] | 2 | merged (#3347); "Accounts aren't available on Windows yet." for Claude Code and Codex on a Windows bridge (from the new optional `accountsSupport` field each plugin declares; the name hint comes from `accountDefaultName`; an older bridge omits both and shows no Accounts section); new route `GET /plugin/:id/accounts/:accountId/sessions/count` counts unarchived sessions for the remove dialog (Q4), and an older bridge's 404 shows "Couldn't check…" |
| 8 | ⚙️ [harness-accounts] Account picker for sessions, agents and orchestrator [step 8/10] | 3 | merged as 8a–8d plus two follow-ons: 8a #3346 (orchestrator and agents start on an account: `SesoriSetupRequest.accountId`, `create_agent` `account`, `list_harnesses` accounts), 8b #3367 ("Codex (Work)" labels, "Continue sign-in"), 8c #3366 (switch an agent's or the orchestrator's account, `POST /agents/:id/account`; reverses Q6 A per the user's 2026-12-15 decision), 8d #3370 (account chip, orchestrator Account pill and model-picker row, typed refusals), #3371 ("Sign in again" for this computer's login), #3378 (account email). No plain new-session picker: the 2.0 app creates no plain session, so Q2 is moot |
| 9 | 🌱 [harness-accounts] Reconcile harness and regression docs [step 9/10] | 4–8 | merged (#3379) |
| 10 | 🌿 [harness-accounts] Record the verification matrix [step 10/11] | 9 | merged (#3380); matrix results in PLAN.md section 5; found the step 11 bug; owner check with real accounts pending |
| 11 | ⚙️ [harness-accounts] Release the Codex thread on account switch [step 11/11] | 10 | in review; every bridge thread sets `thread_unload_delay_secs = 0` and a release waits for `thread/closed`, so the first prompt after a switch runs on the new server |
