# Muse serve Tracker

No prompts, transcripts, paths or ids here. Aggregate evidence only.

| Step | Status | PR | Notes |
| --- | --- | --- | --- |
| 1/4 Plan | Merged | | Architecture review (opus) applied: turn correlation by `turnId`, user-input requests refused, read-only replay, direct catalog probe, commands, step 3 verified live before merge. |
| 2/4 MSP models and client | Merged | | Typed models, typed notification and server-request streams, client, `muse serve` launch spec; unused by production. Architecture review applied. |
| 3/4 Serve-backed endpoint, Sesori tools, live verification | In review | | Endpoint, tests, tools on. Architecture review applied. Live matrix passed in the L3 sandbox through the name-joining proxy: text, image, history after restart (new and ACP-era sessions), cancel, effort, compact, a successful Sesori tool call, planted hooks and MCP servers not run. Capability and regression docs updated here (review asked for them with the switch). |
| 4/4 Docs and retirement | Not started | | Docs already updated in step 3; what is left is a final docs check and retiring the plan. |
