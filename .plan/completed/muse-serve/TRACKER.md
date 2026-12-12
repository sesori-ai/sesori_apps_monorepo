# Muse serve Tracker

No prompts, transcripts, paths or ids here. Aggregate evidence only.

| Step | Status | PR | Notes |
| --- | --- | --- | --- |
| 1/4 Plan | Merged | | Architecture review (opus) applied: turn correlation by `turnId`, user-input requests refused, read-only replay, direct catalog probe, commands, step 3 verified live before merge. |
| 2/4 MSP models and client | Merged | | Typed models, typed notification and server-request streams, client, `muse serve` launch spec; unused by production. Architecture review applied. |
| 3/4 Serve-backed endpoint, Sesori tools, live verification | Merged | | Endpoint, tests, tools on. Architecture review applied. Live matrix passed in the L3 sandbox through the name-joining proxy: text, image, history after restart (new and ACP-era sessions), cancel, effort, compact, a successful Sesori tool call, planted hooks and MCP servers not run. Capability and regression docs updated here (review asked for them with the switch). |
| 4/4 Docs and retirement | Done | | Final docs check: root README Muse row and notes moved to `muse serve` and Sesori tools; live-check steps and the flip-back added to the tools regression doc; `competitor-ideas` step 7 points here. Step 3's matrix (above) is the plan's required coverage, all rows passed; iOS simulator rows, managed install and outside-session import stay uncovered as planned. |
