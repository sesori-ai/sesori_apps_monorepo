# Token Growth Metric

Slug: `token-growth-metric`. Phase 1 is planned in detail. Later phases are rough bullets and get their own plan when
they start.

## Goal

Measure Sesori's growth by all the tokens its harnesses process (input, cache reads, cache writes and output) instead
of by messages. Models do more per prompt now, and in 2.0 agents keep working between prompts, so activity can grow
while message counts fall.

Counts only, never content. They travel over the existing product-analytics path and are reported per account per
day. This ships with 2.0, with no 1.x change, and history starts at deploy with no backfill.

## Current behavior

### Which harnesses report usage

Found by reading code and fixtures only. "Inferred" means it came from upstream knowledge, not from this repo. All
paths are under `bridge/`.

| Harness | Fields on the wire | Where it arrives | Status |
| --- | --- | --- | --- |
| OpenCode v2 | input, output, reasoning, cache read, cache write, cost | `sesori_plugin_opencode/lib/src/v2/models/v2_event.dart` `V2SessionStepEnded.tokens` (`TokenUsageInfo`) | Counted per turn since step 7 |
| OpenCode v1 | same | `AssistantMessage.tokens`, `StepFinishPart.tokens` | Typed, then dropped. v1 is being sunset: out of scope |
| Claude Code | per call: input, output, cache creation, cache read; per turn: `result.usage` (main loop only); per process: `modelUsage` (cumulative, includes sub-agents) | `sesori_plugin_claude/lib/src/api/models/claude_stream_message.dart` `ClaudeAssistantMessage.message` (raw map), `ClaudeResultMessage` | `ClaudeResultMessage` usage counted per turn since step 7 |
| Codex | input (includes cached), cached input, cache-write input, output (includes reasoning), reasoning, total; `total` is cumulative per thread, `last` is the latest increment | app-server `thread/tokenUsage/updated` `{threadId, turnId, tokenUsage: {total, last, modelContextWindow}}` (`ThreadTokenUsageUpdatedNotification`, codex `rust-v0.178.0`); rollout `token_count` | Counted per turn since step 7 |
| Grok | `turn_completed.usage`: input, output, cached read, cache creation, reasoning, per-model split | `sesori_plugin_grok/lib/src/api/models/grok_session_notification_dto.dart` `GrokTurnCompleted` | Dropped, only `promptId` is kept |
| Pi | per assistant message: input, output, cache read, cache write, cost | `sesori_plugin_pi/lib/src/api/models/pi_event.dart` `PiMessageEndEvent` (raw) | Dropped |
| OMP and any ACP harness | ACP `usage_update` (context-window running total) and the unstable `PromptResponse.usage` (inferred) | `sesori_plugin_acp/lib/src/acp_plugin.dart` prompt result, `acp_protocol.dart` `AcpPromptResult` | Dropped, only `stopReason` is read |
| Antigravity, Copilot, Cursor, DeepSeek, Hermes, Muse | Nothing seen | ACP (Muse through its in-process ACP adapter) | No fixture or field shows usage. Needs a live capture |

There is no Gemini plugin. Nothing in `sesori_plugin_interface` or `shared/` carries usage: the only token field is
the compaction `freedTokens`.

Granularity and cache semantics differ:

- OpenCode and Pi report per model call, so a turn sums several. OpenCode v2's `session.step.ended` carries that step's
  own tokens, not a running total (the bridge's generated `V2SessionStepEnded`; the `session.next.*` names are in the
  v1 parser's legacy ignore list). OpenCode's input excludes both cache splits, and its output excludes reasoning.
- Claude Code, per the Agent SDK cost-tracking page (code.claude.com/docs/en/agent-sdk/cost-tracking):
  - Assistant frames of one message share an id and repeat identical usage, and their `output_tokens` is a
    placeholder. Per-frame counting is wrong.
  - With streaming input (Sesori runs one long-lived `--input-format stream-json` process per session), each turn
    emits its own `result`. Its `usage` "covers only that turn, and within it only the main agent loop, not any
    subagents it ran".
  - `modelUsage` and `total_cost_usd` "carry the running total for the whole call so far, plus any spend restored
    when the call resumed a session", and they include sub-agents.
  - Success and error results both carry usage, but `error_during_execution` after a crash may zero it.
  - Anthropic's input excludes cache reads and cache writes.
- Codex (`ThreadTokenUsage` in `codex-rs/app-server-protocol/src/protocol/v2/thread.rs` at `rust-v0.178.0`, and
  openai/symphony `elixir/docs/token_accounting.md`):
  - `tokenUsage.total` is the thread's cumulative total, and `tokenUsage.last` is the increment that produced it.
    Neither is the turn total.
  - Each notification names its `turnId`. `turn/completed` carries the final `Turn`, which has no usage.
  - Input includes cached input; the fixture shows 15,502 input with 15,360 cached. Output includes reasoning.
- Grok gives one total per turn. Its input appears to include cache reads (inferred from the fixture's totals).

### How message counts reach /traction/ today

1. The desktop app logs `session_message_sent` and `session_created_with_message`.
   `DesktopProductAnalyticsDeliveryService` (`client/module_desktop_core`) posts each one to the auth server's
   `POST /product-analytics/events`. Mobile sends the same events through Firebase GA4.
2. The auth server (`src/routes/product-analytics.ts`) authenticates the account and validates a closed schema
   (`src/types/product-analytics.ts`). Every param is a closed enum, the body is at most 1 KiB, and the limit is 60
   events a minute per account. It rechecks the account's analytics preference as a backstop, derives the
   pseudonymous `user_key`, and stores the event in Mongo with a TTL.
3. The daily auth export copies events to BigQuery `desktop_product_events`. Params are `STRING` columns, the export
   asserts the exact column order, and raw partitions expire after 90 days.
4. The warehouse (`sesori_analytics_platform`) flattens GA4 and desktop events (`sql/10_events_flattened.sql`) and sums
   them per `user_key` per day into curated `user_activity_daily` (`sql/20_user_activity_daily.sql`). Internal
   accounts and deletion tombstones are excluded. The reporting view `daily_messages` (`sql/50_reporting_views.sql`)
   sums that per day.
5. The website's `.github/workflows/warehouse-sync.yml` reads `daily_messages` at 09:30 UTC and posts it to
   `/api/internal/warehouse` (`src/lib/analytics/warehouse.ts`). `/traction/` (`src/pages/traction.astro`,
   `src/lib/analytics/traction.ts`) shows messages in the last 30 days, the change against the 30 days before, and a
   7-day average chart.

The bridge sends no product analytics today. `docs/regression/analytics.md` says so ("the bridge is excluded"). It does
call the auth server with the account's token, through `SesoriServerApi` (for example `recordFirstSession`).

### What the privacy policy and consent say now

The policy lives in the auth server at `assets/legal/privacy.md` and is served on both privacy URLs.

- Section 3.5 lists "product usage events, including bounded feature outcomes and canonical screen categories" and
  "performance metrics".
- It says events "cannot contain ... coding provider, model, agent, tool, or command names, except that message and
  side-question outcomes carry a pinned identifier of which supported coding harness ... ran the message".
- It says "The Sesori desktop app sends these same account-linked product analytics events directly to Sesori's
  servers ... Each event also carries the operating system ... and the app version."
- Section 14.1: "Turning the control off suppresses account-linked product analytics events immediately on that
  installation and synchronizes the preference for reporting and other supported clients." It also says "Account-linked
  product analytics remains inactive while that preference is unknown." Both become true for the bridge too, because it
  checks the preference itself before every send, so this section doesn't change.

The in-app control is "Basic usage analytics: Share basic feature usage and token counts, never your code or
messages." It is on by default (`user-repo.ts` defaults to `Enabled`). It names token counts since 2.0.3.

Token counts are product usage, so the broad wording covers them. Two sentences would become inaccurate, though: the
harness identifier exception names only message and side-question outcomes, and only the desktop app is named as a
sender. Step 5 fixes both.

## Design

### Route

The bridge sends one event per finished turn, with that turn's token counts, through the same endpoint the desktop app
uses. The warehouse sums them per account per day.

The bridge is the sender, not the apps. In 2.0 agents run while no app is open, and phone users with a CLI bridge have
no desktop app at all. Only the bridge sees every turn.

Rejected:

- **App-side counting.** It misses turns that run with no app open.
- **Daily aggregation on the bridge.** It needs a persisted counter, a flush schedule and restart recovery. The
  warehouse already aggregates per account per day.
- **A new endpoint or a usage collection on the auth server.** The existing route already gives preference gating,
  validation, dedupe, export and deletion.

### Pinned event contract

This is additive to `schemaVersion: 1`.

```json
{
  "schemaVersion": 1,
  "platform": "MACOS",
  "appVersion": "2.0.3",
  "name": "harness_turn_usage",
  "occurredAtMicros": 1797000000000000,
  "params": {
    "harness": "claude_code",
    "input_tokens": "1830",
    "cache_read_tokens": "412000",
    "cache_write_tokens": "9100",
    "output_tokens": "2650"
  }
}
```

| Param | Rule |
| --- | --- |
| `harness` | Required, the existing `ProductAnalyticsHarness` enum |
| `input_tokens` | Required. Input not read from cache and not written to cache. Decimal string `^(0\|[1-9][0-9]{0,9})$` |
| `cache_read_tokens` | Optional, same format. Absent when the harness doesn't split cache reads out; they then stay inside `input_tokens`, so the total is still right |
| `cache_write_tokens` | Optional, same format. Absent when the harness doesn't report cache writes |
| `output_tokens` | Required, same format. Includes reasoning tokens |

- `platform` is the bridge's OS and `appVersion` is `bridgeVersion`. The server's `^\d{1,4}\.\d{1,4}\.\d{1,6}$`
  accepts stable versions only. Only release builds with a stable version send (see the gate under Bridge).
- `occurredAtMicros` is the bridge clock when the usage event arrives, at turn end, which assigns it to a UTC day.
- Counts are strings because params are `STRING` columns end to end. The warehouse casts them.
- The 10-digit cap bounds a single turn far above anything real.
- Absent means "not reported", which is different from 0.
- The privacy boundary comment in `product-analytics.ts` changes from "every parameter is a closed enum" to "a closed
  enum, or a bounded decimal count on `harness_turn_usage`".

The four parts never overlap, so the growth metric is their plain sum:

`tokens = input_tokens + cache_read_tokens + cache_write_tokens + output_tokens` (an absent part adds 0)

They stay separate on the wire and in the warehouse, so the parts stay visible. Harnesses report input differently, so
each plugin splits it before sending:

| Harness | Does its input already include cache? | Sent as input / cache read / cache write / output | Total | Source |
| --- | --- | --- | --- | --- |
| Claude Code | No, neither reads nor writes | `inputTokens` / `cacheReadInputTokens` / `cacheCreationInputTokens` / `outputTokens` | All four fields added | Anthropic prompt-caching docs: `total_input_tokens = cache_read_input_tokens + cache_creation_input_tokens + input_tokens` |
| Codex | Yes, both reads and writes | `input − cached input − cache-write input` / `cached input` / `cache-write input` / `output` | `input + output`. Adding its cache fields on top would count them twice | `codex-rs/codex-api/src/sse/responses.rs` at `rust-v0.178.0`: the test has input 100 with 40 cached and 60 written, output 10, total 110 |
| OpenCode v2 | No, neither reads nor writes | `input` / `cache.read` / `cache.write` / `output + reasoning` | All five fields added, because its output leaves out reasoning | `packages/core/src/session/usage.ts` `tokens` and `packages/schema/src/token-usage.ts` `total`, at the pinned v2.5.1 (`d98c6c183c`) |

Reasoning is already inside Codex's and Claude Code's output, so it is never added there.

OpenCode v2 can fall slightly short of the provider total. When one Anthropic response has several internal iterations,
its step input is the last iteration's size, not the billed sum (`contextSizedTokens` in the same file). Its title and
compaction calls also aren't steps, so they aren't counted. Both are accepted.

### Bridge

- **Interface.** `sesori_plugin_interface` gains a `PluginTurnUsage` model with `inputTokens`, `cacheReadTokens?`,
  `cacheWriteTokens?` and `outputTokens`, and a plugin event `BridgeSseTurnUsage({required usage})`, emitted once per
  finished turn of each backend session. It is a separate event, not a field on `BridgeSseSessionIdle`. That leaves
  the runtime's synthetic idle and ACP's deferred root idle alone, and nothing reaches clients. The exhaustive
  `BridgeSseEvent` switches gain a case: `session_event_service.dart` (three switches),
  `repositories/mappers/session_event_mapper.dart`, and `sse/bridge_event_mapper.dart` (maps to `null`).
- **Normalization stays in each plugin**, because cache semantics are harness-specific (see Current behavior). Codex's
  shape is confirmed from its protocol at the pinned `rust-v0.178.0`. Step 7 confirms the rest by capturing one live
  payload per harness in a sandbox:
  - **Rules for every harness.** Count each model call once. Count failed and errored calls, which are real work
    even when a retry succeeds. Emit for completed, failed and interrupted turns. Never count history: usage a
    harness restores on resume, or reports for a turn the bridge didn't see start in this run, is not new. When the
    bridge has no baseline (after a bridge restart, a process relaunch or a resume), it counts only what it can tell
    is new, and otherwise nothing for that turn. An undercount on those rare turns is safe; counting history would
    jump the totals.
  - **Codex:** take each turn's usage as the growth of the thread's cumulative `total` past a per-thread baseline.
    - A turn-local baseline (`total − last` of the turn's first update) is wrong. On the pinned 0.178.0, a 429 with
      rate-limit headers repeated the previous turn's `total` and `last` under a newly started turn that then failed,
      which would charge the previous turn again.
    - Keep one baseline per thread for the whole bridge run, across turns.
      - **New thread** (this bridge run started it with `thread/start`, so it has no history): the baseline is a
        known zero, and the first update counts in full. Seeding from it would undercount the first model call of
        every new thread.
      - **Resumed or forked thread**, or a thread first seen after a bridge restart: the first update only seeds the
        baseline and is never charged, because it may be a restored snapshot.
      - **Sub-agent thread.** Codex starts it without a `thread/started`, so the bridge first sees its `turn/started`.
        If its first update's `total` equals its `last`, that call is all it ever spent, and the baseline is zero.
        Otherwise it inherited its parent's history, and the first update only seeds. Resumed and forked threads never
        use this rule, because a thread with one earlier call repeats an equal `total` and `last` too.
    - Charge updates only for a turn whose `turn/started` this bridge run saw, keyed by `(threadId, turnId)`. Updates
      of any other turn only set the baseline, even to a lower value: Codex replays a thread's restored total on
      resume, and a revert restores a lower one. Keep the highest cumulative `total` seen for the turn. Within the
      turn, a duplicate or a lower value changes nothing, and `last`
      increments are never summed.
    - On that turn's `turn/completed`, whatever its status, emit the turn's highest `total` minus the thread baseline,
      per field, clamped at 0, then advance the baseline to that total. A repeated snapshot therefore counts zero.
    - A resumed or restart-found thread whose first update arrives inside a running turn counts nothing for that
      turn. That update seeds the baseline, and the turn's later updates advance it without a charge, so the next turn
      doesn't pay for the skipped growth. That's a safe undercount on a rare turn.
    - Normalize: input = input − cached input − cache-write input, cache read = cached input, cache write =
      cache-write input, output = output (reasoning is already in it). Use the fields, never `totalTokens`, which
      Codex can set to the context window.
  - **Claude Code:** count `modelUsage`, not `result.usage`. A reproduced fresh first turn showed `modelUsage` 600/60
    against `usage` 400/40, because `result.usage` leaves out sub-agents, and Sesori agents use the harness's own
    sub-agents.
    - `modelUsage` is cumulative for the process. A turn's usage is this `result`'s `modelUsage`, summed over models,
      minus the baseline, per field, clamped at 0. The baseline then becomes this result's value. Every result subtype
      counts.
    - **New session** (`ClaudeNewSession`): the baseline is a known zero, so the first turn counts its `modelUsage` in
      full.
    - **Resumed session** (`--resume`): the first `result` includes restored history. A reproduction showed 2800/280
      restored plus 800/80 new, reported as 3600/360. That turn counts its `result.usage` instead (per turn, no
      history, misses sub-agents), and its `modelUsage` becomes the baseline.
    - **`/clear`** empties `modelUsage`, so a value lower than the baseline means a reset: the baseline becomes zero
      and that result counts its `modelUsage` in full.
    - A duplicate `result` yields a zero delta and sends nothing. Assistant-frame usage is never counted.
  - **OpenCode v2:** count per step, because step events carry that step's own tokens.
    - Each step settles once, by `V2SessionStepEnded` or `V2SessionStepFailed` (whose `tokens` is optional, so an
      absent value adds nothing).
    - Count a step only if this bridge run saw its `session.step.started`, keyed by `assistantMessageID`. A retry
      can reuse a step id that hasn't settled yet, before any output arrives; per-id settlement still counts it once.
      A second settlement for the same id is ignored, and a step that started before a bridge restart isn't counted.
    - Sum the settled steps per backend session id and emit on that session's idle. Child sessions are never folded
      into the parent.
    - Set `output = output + reasoning`.
  - **What each harness reports for failed and interrupted turns** (live, Codex 0.178.0, Claude Code 2.1.354 and
    OpenCode 2.5.1, step 7). All three report every model call that finished before the turn failed or was interrupted.
    A call that failed outright reports nothing. For a call cut off mid-reply, Codex and OpenCode report nothing, and
    Claude Code adds only output tokens to `modelUsage`. The bridge counts what is reported and never estimates the rest.
- **Recording seam.** `SessionEventService._normalize` handles `BridgeSseTurnUsage` as its first check, next to
  `BridgeSseSessionDeleted`. It calls a new Layer-3 `TurnUsageAnalyticsService.record(pluginId, usage, endedAt)`
  without awaiting it, and returns `const []`. This is the one generation-checked path that sees each event once. A
  Layer-4 listener on `PluginRuntime.backendEvents` would be wrong: that stream replays up to 1,024 old events to a
  late subscriber, which would double count.
- **Layers:**
  - `TurnUsageAnalyticsService` (Layer 3) holds only the gates, and sends only when all of these hold:
    - **A stable-release build.** Neither the version nor the build mode tells a stable release apart:
      - A source run (`dart run`) reports `bridgeVersion` 2.0.0 and talks to the production API.
      - Packaged internal Desktop builds run with `channel: internal`, but they build the supervised helper from the
        committed plain 2.0.0 (`.github/workflows/release-all-platforms.yml` desktop jobs, and
        `client/desktop/tool/stage_desktop_bundle.dart` `_buildHelper`, which runs a bare `dart build cli`).
      - The channel can't stand in for it either: `stage_desktop_bundle.dart`'s `--channel` defaults to `stable`, and
        `desktop-qualification.yml` sets `CHANNEL` to `stable` in every mode except macOS packaging.

      So the bridge gets an explicit build-time signal, `bridgeStableRelease`, which defaults to off. `dart build cli`
      takes no `--define`, so it is a committed constant, `const bool bridgeStableRelease = false;`, in
      `sesori_bridge_foundation/lib/src/bridge_release.dart` next to `bridgeVersion`. A new
      `bridge/app/tool/stamp_stable_release.dart` flips it to `true` in the build checkout just before
      `dart build cli`, the same way the build already bakes a pre-release version with `tool/bump_version.dart`. The
      composition root injects the constant into the service, so tests can set it. Only the stable release path
      stamps it:
      - **Desktop helper.** `stage_desktop_bundle.dart` gains a `--stable-release` flag, off by default and refused
        together with any channel but `stable`. `_buildHelper` then runs the stamp before its `dart build cli` call and
        restores the file in a `finally`, so a failed build or a local run still leaves the tree clean. `desktop-qualification.yml` gains a `stable_release` input (default `false`) that it
        forwards as that flag. Only `submit-release.yml`'s two desktop jobs, "Build and qualify macOS desktop
        (release)" and "Build and qualify Linux desktop (release)", pass `stable_release: true`.
        `release-all-platforms.yml`'s internal desktop jobs never do.
      - **Managed install (CLI and npm).** `_reusable-bridge-build.yml` gains the same `stable_release` input (default
        `false`). A step before "Build binary" runs the stamp when the input is true, and fails if the version has a
        pre-release suffix. Only `submit-release.yml`'s "Build bridge (release)" passes it. The internal bridge job
        and `verify-macos-signing.yml` don't.
      - **Older tags.** Submit Release can promote an older internal tag using newer workflows. For example,
        `v2.0.0-internal.1472` (`0a913f5a`) has no constant file and no stamp tool, and its staging parser doesn't
        know `--stable-release`. So the stamp is never called unconditionally. A new
        `tool/release/stable_stamp_support.dart` runs from the workflow checkout (`.ci-workflow`) against the selected
        product SHA's checkout. It checks the two product files first: the constant file and the stamp tool.
        - **Both absent:** legacy. The job builds exactly as today, with no stamp and no flag, even when the staging
          parser the job runs supports the flag. macOS runs the newer workflow parser, so this is the ordinary case
          for older tags. That release has no constant, so it sends nothing.
        - **Exactly one absent:** the job fails loudly, naming the missing file.
        - **Both present:** the job stamps. For desktop, it first requires that the staging parser the job actually
          runs supports `--stable-release`, and fails if it doesn't.
    - **An official install.** Either the updater's managed install (`managedInstallBlocker(...) == null` in
      `bridge/app/lib/src/updater/foundation/update_policy.dart`), or `options.isSupervised` for the bridge the Desktop
      app runs. Each leg holds only together with the stamp above. A locally built binary copied into the managed
      path, or a helper from an internal or source Desktop build, lacks the stamp and sends nothing.
    - **A stable version.** `bridgeVersion` is a plain `x.y.z`. This is a second check: internal CLI builds carry
      `x.y.z-internal.N`.
    - **A signed-in account.**
    - **Analytics turned on.** See the opt-out check below. It runs last, so a build that never sends never reads it.
  - **Opt-out check.** The bridge follows the user's analytics choice itself, so an opted-out account's counts never
    leave the computer.
    - When a turn ends (completed, failed or interrupted), the service reads the existing
      `GET /product-analytics/preference` with the bridge's signed-in auth client, and sends the count only when the
      value is `enabled`.
    - Anything else drops that count for good: disabled, signed out, offline, an error, a refused request (429) or an
      unrecognised value. There is no cache, queue, timer or retry, and the check never delays the turn.
    - Known values are matched explicitly. An unrecognised one sends nothing and writes one `Log.e` line without user
      data (decision 4). The reply's `userKey` isn't needed, so the bridge's model leaves it out.
    - The server's recheck stays as the backstop for a change between the read and the send.
  - The gate holds from step 6 on, so no dev or internal bridge ever sends. Stable releases start sending with step 7,
    which merges only once the privacy notice (step 5) is live.
  - A new `ProductAnalyticsRepository` (Layer 2, `bridge/app/lib/src/repositories/`) maps the plugin id to the wire
    `harness` with an exhaustive switch over the shared `Harness` enum, in a mapper under `repositories/mappers/`. An
    unknown id sends nothing and writes one `Log.e` line without user data (decision 4). It also exposes the preference
    read to the service.
  - The repository calls two new `SesoriServerApi` methods (Layer 1), one for the preference read and
    `recordProductEvent` for the send. Each makes one attempt, and failures are logged.
- **Wire models.** The request and the preference reply are Freezed models in `bridge/app/lib/src/api/models/`, not hand-built maps. A bridge
  test checks the request against the server's published schema, like the desktop contract test does for the client.

### Server and warehouse

- **Auth server:** adds the event variant and its param schema. The export appends the four counts to
  `desktopEventParamColumns` in DDL order; the default identity mapping covers the names. The Mongo document, TTL,
  dedupe key `(userKey, eventName, occurredAtMicros)` and deletion are unchanged.
- **Warehouse table:** `desktop_product_events` gains `input_tokens`, `cache_read_tokens`, `cache_write_tokens` and
  `output_tokens` as `STRING`, appended with `ALTER TABLE ADD COLUMN`. The runbook's "Adding a desktop parameter
  column" fixes the order: the auth change merges and its export image is built first, then the `ALTER` is applied
  right after a good 03:00 UTC export and the export image is rolled in the same window. The old image fails its
  exact-schema check once the columns exist. The privacy cleanup image is rebuilt and rolled in the same rollout,
  because it carries its own copy of the SQL.
- **Flattening and daily sums:** the curated `events_flattened` table gains four `INT64` columns (an `ALTER` block in
  `00_datasets.sql`, like `question_count`). `10_events_flattened.sql` allowlists `harness_turn_usage` in the param
  projection, `required_parameter_names` (`harness`, `input_tokens`, `output_tokens`; cache fields optional), the
  semantics `CASE` and the dedupe partition, with `SAFE_CAST` to `INT64`. Each turn is deduplicated, checked and cast on
  its own; asset 10 then stores turns summed, one row per `user_key`, `source_export_date`, UTC activity date and
  harness, so the table grows with active people, not turns. A cache sum is NULL when no turn reported it. Single turns
  stay only in `desktop_product_events` (90 days). `20_user_activity_daily.sql` adds four sums per `user_key` per day.
  They are not "meaningful activity", so activation and retention don't move.
- **Reporting view:** the new `daily_tokens` (`50_reporting_views.sql`) has one row per complete UTC day with the four
  sums and `tokens`, their total. It follows `daily_messages`' watermark rule. Its first day is the first complete UTC
  day after the first stable release that sends, not the warehouse deploy, so empty days never count towards the 60.
- **Website:** `warehouse-sync.yml` also reads `daily_tokens`. `WarehouseNumbers` gains `tokens: TokensDay[]`, which may
  be empty, so an empty view can't wipe the message charts. The PR merges only once the view is live and the sync
  account can read it. `/internal/` shows tokens per day with the four parts, next to the messages it already shows.
- **`/traction/`:** the headline is accounts (approved 2026-12-21) and doesn't change. Only "Are people using it?"
  changes:
  - **Until `daily_tokens` has 60 days:** the page stays exactly as today. It shows messages in the last 30 days, the
    change against the 30 days before and the 7-day average chart, and no tokens.
  - **From 60 days on:** tokens replace messages. The section shows tokens in the last 30 days, the change against the
    30 days before, a 7-day average chart and a line naming the assistants that report usage. All message figures leave
    the page, including its description and footer. There is no per-harness split in public.

## Decisions

All decided by the user on 2026-12-22. Decisions 4 and 5 came after the plan was written, before step 6.

1. **Growth metric: all tokens**, input + cache reads + cache writes + output, matching provider totals. Known
   trade-off: cache reads make Claude Code dominate the total, and shifts in harness mix swing it.
2. **`/traction/`: tokens replace messages** in "Are people using it?" once 60 days of token data exist. Until then the
   page stays as it is today.
3. **Privacy: small policy edits**, live before the stable 2.0 release that starts sending. The in-app text doesn't
   change. The edits to `assets/legal/privacy.md`:
   - In 3.5, add "token counts a coding harness reports for a turn, including failed or interrupted ones (input, cache,
     and output totals, never the content)".
   - Extend the harness-identifier exception to these token counts.
   - Name the Sesori bridge next to the desktop app as a direct sender, carrying the operating system and the bridge
     version.
   - Change the retention label to "Desktop app and bridge product analytics events".
   - Section 14.1 stays exactly as it is.

   The user approved the exact wording of all of these (2026-12-22). It is live since 2026-12-21 23:25 UTC (auth #156).
4. **Unrecognised values are caught in CI, and nothing about them is sent from the user's computer.** An unknown
   preference means the bridge doesn't know whether analytics is allowed, so an error report would go against the
   opt-out, and both values are ours. So there is no Sentry report and no new bridge-to-desktop message. At runtime an
   unknown preference and an unknown plugin id each send nothing and write one `Log.e` line without user data. Two CI
   tests replace the report:
   - The preference test reads the `ProductAnalyticsPreference` enum from the auth server's `master`. It fails when it
     can't find or parse the enum, so it never passes by finding nothing.
   - The plugin test goes through the real list of shipped plugins. A new plugin fails until it has a harness name or is
     explicitly marked as not counted.
5. **Exhaustive switches have no catch-all.** A switch over our own enum or union has no `default` and, in Dart, no `_`
   case, so a new value fails to compile until it is handled. This holds for new and touched code.

## Phase 1 steps

Titles: `<emoji> [token-growth-metric] <description> [step x/11]`.

| # | Repo | Title | Depends on |
| --- | --- | --- | --- |
| 1 | monorepo | 🌱 Raise the plan | |
| 2 | monorepo | 🌱 Contract test accepts count params | 1; merges before step 3 |
| 3 | auth | 🌿 Accept and export `harness_turn_usage` | 2 merged; image built, not rolled |
| 4 | analytics platform | ⚙️ Token columns, daily sums and `daily_tokens` view | 3 merged; deployed with the image roll |
| 5 | auth | 🌱 Privacy notice for token counts | 1; live before step 7 merges |
| 6 | monorepo | ⚙️ Bridge turn-usage event, repository, service and sender | 3 and 4 live |
| 7 | monorepo | ⚙️ Claude Code, Codex and OpenCode v2 report turn usage | 6 merged, 5 live |
| 8 | website | 🌿 Sync tokens and show them on /internal/ | 4 |
| 9 | monorepo | 🌱 Reconcile `docs/regression/analytics.md` and `docs/HARNESS_CAPABILITIES.md` | 7 |
| 10 | website | 🌱 Tokens replace messages on /traction/ | 8, and 60 days in `daily_tokens` |
| 11 | monorepo | 🌿 Verify and retire | all |

Each step is well under 1,500 changed lines. Step 7 is the largest: three normalizers plus fixture tests.

- **Step 2.** `client/module_desktop_core/test/services/auth_server_analytics_contract_test.dart` reads the server
  schema from `master`, and its parser accepts only `z.enum` params. It would fail every client PR once step 3 merges.
  Extend the parser to accept the pinned count schema.
- **Step 3.** Add the variant, the param schemas and the export columns. Test acceptance, rejection of non-digit,
  11-digit and negative counts, and missing required counts.
- **Step 4.** Add the columns, the `ALTER` blocks, flattening with casts and a rejection test for non-numeric strings,
  the daily sums and the view. Add fixture `ASSERT`s: a turn with and without cache fields, an opted-out account, an
  internal account, and a deletion tombstone. Assert that `tokens` equals the sum of the four parts, including when
  the cache fields are absent. Also: several turns become one row, a duplicate counts once, a rerun doesn't double, a
  late turn lands on the day it ran, two harnesses give two rows, and `daily_tokens` equals the sum of the single turns.
  The keyed-table inventory is unchanged, because the tables are the same.
- **Step 5.** Make the policy edits in decision 3 and deploy them. Any stable release cut after step 7 merges starts
  sending, so step 7 had to wait until the new policy was live on both privacy URLs. The wording is approved and live
  (auth #156, merged as `9c14d8dc34`, live 2026-12-21 23:25 UTC).
- **Step 6.** Add the interface model and event, the service, the repository and mapper, the two API methods, the
  request model, the preference read with its typed reply, the opt-out check, and the `bridgeStableRelease` constant with its stamp tool, stamp-support check, workflow inputs and
  staging-tool flag. Bridge tests cover the
  harness mapping, the gates, a failure that is logged and doesn't throw, `_normalize` returning nothing to clients,
  and the request against the server schema. It also adds:
  - **Opt-out tests, required to merge:**
    - `enabled` sends.
    - Disabled, a failed read, offline, a 429, an unknown value and signed out each send nothing.
    - A dropped count isn't sent later, once the choice becomes known.
    - Failed and interrupted turns go through the same check. The event carries no turn status, so they share one path.
  - **Contract tests** (decision 4): the preference enum and the event's request against the auth server's `master`,
    and every shipped plugin's harness name. The event part passes only once step 3 is merged.
  - **Gate test.** At the same plain `bridgeVersion`, signed in and supervised (and again as the managed install),
    the service sends with `bridgeStableRelease` on and sends nothing with it off.
  - **Staging-tool test** (`client/desktop/test`). At the same version, `--channel internal` and `--channel stable`
    without `--stable-release` build a helper whose constant is off; `--channel stable --stable-release` builds one
    with it on and leaves the source file unchanged afterwards, also when the build fails; and
    `--channel internal --stable-release` is refused.
  - **Stamp-support test** (`tool/release/`). Fixture trees cover:
    - both product files present with a flag-capable parser: stamp;
    - both present with an old parser: failure;
    - both absent with an old parser: legacy build;
    - both absent with a flag-capable parser: legacy build;
    - exactly one file absent: failure.

    A legacy-tag case runs the check against `git archive` of `v2.0.0-internal.1472` with the current workflow parser
    and expects a legacy build.
  - **Checker location.** `_reusable-bridge-build.yml`'s "Checkout CI actions at workflow revision" step sparse-checks
    out only `.github/actions` under `.ci-workflow`, so add `tool/release` to its `sparse-checkout`. The four
    `.ci-workflow` checkouts in `desktop-qualification.yml` are full, so they need no change. Their macOS jobs run
    `stage_desktop_bundle.dart` from `.ci-workflow` and their Linux jobs run it from the product checkout, so the
    desktop flag check reads the staging tool the job actually runs. Verification confirms that each job runs the
    checker from the workflow revision against the selected product source.
  - Any further CI edge cases are settled in step 6's code PR, with real tests, not in this plan.

  No plugin emits yet, so the step is inert.
- **Step 7.** Capture one live payload per harness in a sandbox, then add one normalizer per harness, tested against
  those payloads. Replace the Codex test that asserts usage is dropped.
- **Step 8.** Add the sync, the parser and the `/internal/` chart with the four parts. `/traction/` doesn't change.
- **Step 10.** Open it once `daily_tokens` has 60 days. Swap the usage section as described under Server and warehouse,
  and delete the page's message code. The accounts headline stays, and messages stay on `/internal/`.
- **Step 11.** After the first stable release that sends token counts, check that Claude Code turns show cache writes
  above zero in the daily totals. Zero for every account would mean we misread them, because the tests only ever saw
  an injected value. Use counts only, no user rows.
  - Also check that no event arrived before that release and that only stable release versions send. The event doesn't
    say what kind of install sent it, so also run an unmodified source build against a local stand-in for the auth
    server and check that it sends nothing. The step 7 run had the send gates forced on.

## Verification

- **Highest level: L3.** It covers an event from a real harness turn through the auth route, the export and the
  warehouse view.
- **Matrix:** Claude Code, Codex and OpenCode v2. Each runs one sandboxed bridge on macOS, under `env -i` with the
  sandbox HOME and the model pinned to 9router, and sends one prompt that makes the harness use a tool.
  - Check one `harness_turn_usage` per turn, with no per-frame duplicates.
  - Check the four counts, and their sum, against the harness's own report for that turn, using the per-harness table.
    At least one turn per harness must have cache reads.
  - Check that each turn is counted exactly once: Claude Code's Task sub-agents and side questions, Codex sub-agent
    threads (each has its own `turn/completed`), and OpenCode v2 child sessions.
  - Check that a turn with a failed model call followed by a successful retry counts both calls, and that failed and
    interrupted turns still send their usage.
- **Accounting tests (step 7, per harness, with recorded or synthetic event sequences):**
  - **All-token sum, no double counting.** Codex input 100 with 40 cached and 60 written, output 10, sends 0/40/60/10
    and totals 110. Claude Code 10 input, 40 read, 60 written, output 10 totals 120. OpenCode v2 10 input, 40 read,
    60 written, output 7 and reasoning 3 totals 120.
  - **Codex.**
    - The user's case: a thread whose baseline is 100 reports 130, 180 and a duplicate 180 during one turn. That turn
      reports 80, once.
    - The reviewer's case: a turn ends at 100/10; the next turn fails after a 429 that repeats 100/10 and counts 0;
      the turn after reports 300/30 and counts 200/20.
    - A new thread (`thread/start`) whose first turn reports 30/3, then 80/8, counts 80/8.
    - A resumed thread whose first update carries its whole history only seeds the baseline and counts nothing.
    - A restart in mid-turn counts nothing for that turn.
    - The turn after a mid-turn restart leaves the skipped growth uncharged: after the restart the running turn reports
      500, then 700, and ends. The next turn reports 800 and counts 100, not 300.
  - **Claude Code.**
    - A new session's first result with `modelUsage` 600/60 and `usage` 400/40 counts 600/60.
    - Two results in one process with `modelUsage` 100, then 180, report 80 for the second turn.
    - A `--resume` launch whose first result has `modelUsage` 3600/360 and `usage` 800/80 counts 800/80. The next
      turn counts its growth past 3600/360.
    - After `/clear` empties `modelUsage`, the next result counts its `modelUsage` in full.
    - A duplicate result sends nothing. An error-subtype result counts.
  - **OpenCode v2.**
    - A failed step followed by a successful retry counts both steps once.
    - A repeated settlement for one `assistantMessageID` counts once.
    - A step whose `session.step.started` came before a bridge restart counts nothing.
    - A retry that reuses an unsettled step id counts once.
- **Pipeline drill:** a dev test account posts events and they appear in raw `desktop_product_events`. Test accounts
  are excluded from reporting, so the view is checked with fixtures, not live rows.
- **Not covered:** phone and desktop UI, because nothing changes in the apps. No iOS simulator cell is needed.

## Complexity budget

| New part | Kind | Why |
| --- | --- | --- |
| Four `STRING` columns on `desktop_product_events` | Persistent | Raw counts, which expire with the table's 90-day partitions |
| Four `INT64` columns on `events_flattened` | Persistent | Summed counts per person, export date, activity date and harness |
| Four sum columns on `user_activity_daily`, plus `daily_tokens` | Persistent | Per-account-per-day aggregate and the reporting read |
| Codex per-thread baseline, plus the running turn's highest total | In-memory, one baseline per thread for the bridge run, one turn entry cleared at turn end | `total` is cumulative per thread, and a repeated snapshot must count zero |
| Claude Code `modelUsage` baseline | In-memory, one value per running process | `modelUsage` is cumulative per process |
| OpenCode v2 per-turn sum and settled step ids | In-memory, cleared at turn end | Usage comes per step, ended or failed, once each |
| `tokens` in the website's warehouse doc | Persistent, one doc | Same as `messages` |

Deliberately left out:

- A bridge disk queue, retries, batching, or a daily counter. Losing a turn's event on a crash or outage is acceptable
  for a growth trend.
- A preference cache on the bridge. A fresh read per turn is simpler and never stale.
- Any client change.
- Any per-session or per-model breakdown.
- Cost in dollars.
- Backfill.

### Safeguards and evidence

| Safeguard | Evidence | Without it |
| --- | --- | --- |
| Cumulative-to-turn deltas with a baseline (Codex `total`, Claude `modelUsage`), never per-frame or `last` sums | Documented: Codex `total`/`last` semantics, Claude's repeated frame usage and cumulative `modelUsage` | Double counting, or counting a resumed thread's history as new |
| No baseline, no history | Ordinary flow: resume and bridge restart | Restored spend would count as one huge turn |
| Bridge preference check before each send | Requirement: the user wants the bridge itself to stop sending | An opted-out account's counts would still leave the computer |
| Server preference recheck | Backstop for a change between the bridge's read and its send | A count sent just after opting out would be stored |
| Counts as bounded digit strings | Privacy boundary | A modified bridge could store free text |
| Counting failed steps and failed turns | Observed: `V2SessionStepFailed` carries optional `tokens` | A failed call before a successful retry would go uncounted |
| `bridgeStableRelease` stamp plus the stable-version gate | Ordinary flows: a signed-in source run reports 2.0.0, and packaged internal Desktop helpers are built at plain 2.0.0 | Dev builds and internal Desktop testers would send, including before the privacy notice is live. Warehouse exclusion only acts after collection, so it isn't a safeguard here |
| Separate usage event, not an idle field | Ordinary flow. The synthetic and deferred idles carry no usage | Lost or misattributed usage |

Accepted without a safeguard: the 60-a-minute rate limit can drop events for an account running many agents at once.
That's rare, and the server returns 429 without storing. Two turns on one account that end in the same microsecond
collapse into one under the Mongo natural key.

## Plan review

One `architecture-plan-review` pass (approve with changes). Applied: a Layer-2 repository and mapper between the
service and the API, the reason for the `_normalize` seam, the auth-first rollout order from the runbook, the contract
test step, the `events_flattened` columns, the version gate, unconfirmed Codex field names, the export column
list and dedupe key, and explicit exactly-once checks.

PR review 6439039125 then added: an explicit stable-release build stamp (set only by `submit-release.yml`, skipped for older tags without stamp
support) next to
the stable-version gate, counting failed steps and
failed turns, and the approved accounts headline on /traction/.

A Codex review relayed by the user then corrected the accounting: Codex's `total` is cumulative per thread and
`last` is an increment, and Claude Code's `modelUsage` is cumulative per process. Each harness now counts
the growth from a per-turn baseline, never counts history, and has duplicate, resume and retry tests.

Reproductions by the reviewer then showed that a Codex 429 repeats the previous turn's snapshot, so Codex keeps a
per-thread baseline (zero for a thread this run started, seeded without charge after resume or restart). They also showed that a new Claude session has a known zero baseline, so its first turn counts
`modelUsage` in full; only `--resume` falls back to `result.usage`. The OpenCode v2 event names are now
`session.step.*`.

The user then asked for the bridge to follow the analytics opt-out itself (2026-12-22). It now reads the preference
before each send, and the server's recheck is the backstop.

## Cleanup assessment

Nothing becomes obsolete. Message counts keep being collected for `/internal/`; step 10
removes only their public figures. The Codex mapper comment and test that assert usage is
dropped are replaced in step 7, and `analytics.md`'s "the bridge is excluded" is corrected in step 9.

## Later phases (rough)

- **More harnesses:** Grok (`turn_completed.usage`), Pi (sum `message_end` usage) and a generic ACP
  `PromptResponse.usage` parse, which would cover OMP and any ACP agent that sends it. Coverage gaps understate growth
  until they land.
- **Live-capture the six with no evidence** (Antigravity, Copilot, Cursor, DeepSeek, Hermes, Muse) to learn whether
  they send ACP usage at all. Harnesses that never do stay uncounted, and the public copy says so.
- **Mark coverage changes on the chart.** Each new harness adds a step in the totals that isn't growth, so the charts
  should mark the day it started counting, the way releases are marked.
