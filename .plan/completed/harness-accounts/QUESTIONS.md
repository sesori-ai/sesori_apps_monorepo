# harness-accounts: open questions

Isolation is already decided (only the login is swapped). Q3–Q7 were decided by the user on 2026-12-14. Q1 is moot
(below). Q2 is moot (2026-12-16).

## Q1. Codex accounts rely on an OpenAI-internal protocol mode. Ship them?

**Status: moot (2026-12-14).** Codex accounts now use one `CODEX_HOME` per account (PLAN.md, Codex path), which relies
only on documented environment variables and Codex's own login and refresh. The text below is kept for the record.

Codex can only swap the login per launch through `chatgptAuthTokens`, which the app-server schema marks
"[UNSTABLE] FOR OPENAI INTERNAL USE ONLY". The bridge also has to refresh tokens with Codex's own client id. It works in
the sandbox, but a Codex update could break it, and OpenAI might object to the refresh.

- **A. Ship Codex accounts in phase 1 behind the plan's design** and fix forward if Codex changes. Steps 5–6 stay in order.
- **B. Claude Code first, Codex after a short real-account trial:** build steps 2–4, 7 and 8 first, run the owner
  check with a real Claude account, then do steps 5–6.
- **C. Claude Code only for now;** drop steps 5–6 and record Codex as not supported.

Recommendation: **B**. Claude's mechanism is documented and stable; Codex's is not, so it should land last and be
tried with a real account before more depends on it.

## Q2. Where does the account picker sit when starting a session?

**Status: moot (2026-12-16).** The 2.0 app creates no plain session, so there is no new-session picker to place.
Sesori's sessions pick their account through `create_agent`, and agents and the orchestrator switch through the chooser
(steps 8a–8d).

- **A. Inside the existing harness/model picker,** as a third row under the harness ("Claude Code · Work account").
- **B. A separate chip next to the model chip,** shown only when the harness has added accounts.
- **C. Only in Settings:** a per-harness default account, no picker per session.

Recommendation: **B**. It stays out of the way for people with one login and makes the choice visible per session.

## Q3. Does the orchestrator get its own account pick?

**Decided (2026-12-14): A.** The orchestrator gets its own account pick.

- **A. Yes:** profile setup and the orchestrator's settings get an account picker, like its harness.
- **B. No:** the orchestrator always uses the harness's default pick (Q5); only agents and sessions pick.

Recommendation: **A**. The orchestrator is the longest-running session and the most likely to burn one account's
quota; letting it run on a separate account is a main use case.

## Q4. What happens to sessions when their account is removed?

**Decided (2026-12-14): A.** Removing an account falls back to the computer's login, and the remove dialog shows the
affected session count.

- **A. Fall back to the computer's login** on their next turn; the remove dialog says how many sessions this affects.
- **B. Block removal** while any non-archived session or agent uses the account.
- **C. Fall back, but mark those sessions** with a one-time notice in the chat.

Recommendation: **A**. Simple, never strands a session, and the dialog makes it explicit.

## Q5. What is the default account for a new session or agent?

**Decided (2026-12-14): B for app-started sessions** (the last pick per harness), and agents use the computer's
login unless the orchestrator names an account.

- **A. The computer's login, always,** unless the user picks another.
- **B. The last account picked for that harness** (remembered per harness on the bridge).
- **C. A default chosen in Settings > Harnesses** per harness.

Recommendation: **B** for sessions started from the app, and **A** for agents the orchestrator creates unless it
names an account. The brief says the computer's login is "only the default", and B keeps that true until the user
picks something else.

## Q6. Can an existing session or agent switch accounts?

**Decided (2026-12-14): A.** No switching an existing session's account in phase 1.

- **A. Not in phase 1:** the account is fixed at creation; switching is a later phase.
- **B. Yes in phase 1, for agents only,** through the existing "change harness" action.
- **C. Yes for every session,** from the session's options.

Recommendation: **A**. Switching needs a respawn path for both harnesses (Codex moves the thread between app-servers);
it is clean to add later and keeps phase 1 small.

## Q7. How is an added account named?

**Decided (2026-12-14): B.** Codex suggests the account email; Claude asks for a name.

- **A. The user types a name** before signing in (required).
- **B. Suggested automatically:** Codex uses the account email from the token; Claude cannot read an email from a
  setup-token, so it asks for a name.
- **C. Numbered** ("Claude Code account 2"), renamable later.

Recommendation: **B**. Codex can show a reliable email; Claude has no way to know which account was used, so it must
ask.
