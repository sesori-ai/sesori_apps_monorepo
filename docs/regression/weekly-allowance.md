# Weekly Allowance

## Capability

Claude Code and Codex report how much of the computer login's weekly plan
allowance is used. The bridge answers `GET /weekly-allowances` for running
harnesses that declare `reportsWeeklyAllowance`, and sends
`weeklyAllowance.changed` after turns. Each entry carries `pluginId`, an
`accountId` (null for the computer login), `usedPercent` and `resetsAt`.

## Required Behavior

- Only the weekly window is read: Claude's `seven_day`; for Codex the `codex`
  (or unnamed) bucket's window lasting 7 days ±5%. A reading without it maps
  to nothing, never to another window.
- Claude `get_usage` utilization is a percentage; `rate_limit_event`
  utilization is a fraction and is multiplied by 100.
- A harness that is not running, fails, or has no plan limits is left out of
  the list; the route never fails because of one harness.
- No polling: reads happen on request and after turns.
- Bridges before this feature send no capability flag; clients show nothing.
  Clients before it ignore the flag and skip the unknown event.

## Coverage Worth Running

- `bridge/sesori_plugin_claude/test/claude_weekly_allowance_mapper_test.dart`
- `bridge/sesori_plugin_claude/test/claude_stream_message_test.dart`
- `bridge/sesori_plugin_codex/test/codex_weekly_allowance_mapper_test.dart`
- `bridge/sesori_plugin_codex/test/codex_event_mapper_test.dart`
- `bridge/app/test/bridge/repositories/weekly_allowance_repository_test.dart`
- `bridge/app/test/bridge/sse/bridge_event_mapper_test.dart`
- `shared/sesori_shared/test/models/weekly_allowance_test.dart`

## Material Failure Signals

- A five-hour or model-specific window shown as weekly.
- A Claude fallback reading shown as 1% instead of the real percentage.
- One failing harness hiding another's allowance.

## Harness Scope

Claude Code and Codex. Payloads in tests follow the Claude Agent SDK 0.3.346
types and the Codex rust-v0.177.3 protocol; no live subscription login was used.
