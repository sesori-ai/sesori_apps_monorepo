# Grok Build ACP v1 fixture source

Validated on 2026-08-27 against the official macOS arm64 artifact:

- Version: `grok 1.0.5 (5115b46bc909)`
- URL: <https://x.ai/cli/grok-1.0.5-macos-aarch64>
- SHA-256: `3dfa7f04fbb5427a8fbead286591543aaecb478b3a0ab222c4329eca1a3b2f86`
- Launch: `grok --no-auto-update agent --no-leader stdio`

An isolated initialize negotiated ACP v1, advertised load/list/resume/close, disabled image/audio prompts, enabled
embedded context, returned Grok identity/version metadata, and exposed model entries with structured reasoning-effort
metadata. With no credentials, it advertised only interactive `grok.com` authentication.

The JSON fixtures preserve only that schema. Model IDs, names, descriptions, effort labels, and session IDs are
synthetic; no account data, credentials, prompts, transcripts, source paths, or raw released response are retained.

The `subagent_*.json` fixtures preserve structures captured from the same artifact during authenticated live probes
recorded in `.plan/completed/claude-inline-subtasks/followups/grok-probe.md`. The 2026-09-02 lifecycle probe recorded the
standard `spawn_subagent` `tool_call` with its `_meta`, the
`_x.ai/session_notification` frames `subagent_spawned`, `subagent_progress`, and `subagent_finished` (completed and
cancelled), plus the autonomous parent `turn_completed` under `_x.ai/session/update`. The 2026-09-10 scoped-stop QA
recorded the child-cancel application envelope returned inside the outer JSON-RPC result. Field names, nesting, and
enum values are verbatim; ids, descriptions, prompts, outputs, and counters are synthetic.

The `compaction_*.json` fixtures preserve frames recorded on 2026-11-15 from `grok 1.0.30 (04b7ffed98c6)` driven over
ACP through a local OpenAI-compatible endpoint with a small context window: `auto_compact_started`,
`auto_compact_completed` and `auto_compact_failed` under `_x.ai/session_notification`, the `_x.ai/queue/changed` entry
that runs a manual `/compact`, and that compaction's `auto_compact_completed`. Field names, nesting and token counts are
verbatim; session ids, prompt ids and timestamps are synthetic, and the failure was forced by a local proxy answering
500.

The `replay_compaction_*.json` fixtures are the `session/load` replays of those automatic and manual compactions, in
order, from the same build: the `_x.ai/session/update` frames with `isReplay: true` and their `_meta.eventId` and
`_meta.agentTimestampMs`, plus the standard chunks around them. Methods, field names, nesting, order and token counts
are verbatim; ids are synthetic, timestamps are rebased, and texts and the model name are replaced.

`turn_usage.json` was recorded on 2026-12-30 from `grok 2.0.25 (d45bc0d81417)`, driven over ACP against a local
scripted model that reports its own distinct counts for every call. Each entry holds a `turn_completed` frame and Grok's
answer to `_x.ai/session/usage`, asked as soon as the frame arrived. The counts equal the sum of what the model reported
for the turn's calls. Field names, nesting, order and counts are verbatim; ids, the timestamp and the model name are
synthetic. The process was killed before "replayed after a restart", and the session closed before "after a close and
load". 1.0.5 and 1.0.30 answer `_x.ai/session/usage` with the same counts.
