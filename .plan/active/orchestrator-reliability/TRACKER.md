# Tracker: orchestrator-reliability

| Step | Title | Depends on | Status |
|------|-------|------------|--------|
| 1 | 🌱 Raise the plan | – | in-review |
| 2 | 🌿 Privacy wording in the app | – | merged (#3191). The settings note sits above the Legal card, since a note can't sit between its rows; desktop's General tab shares that section and shows it too |
| 3 | 🚧 Blocked items with typed links (bridge) | 1 | split: 3.a (model, tools, `workItem` and `time` links) in-review; 3.b (To-do and page links, direct answers) in-review. Deviations: `resolveLinks` also takes the outcome's `detail` and, like `waitersOf`, matches by target across all lists instead of one profile's (ids are unique, so waits survive a profile move); "Already sent" is derived when Sesori's notice is built from the same membership check the relay uses, so it survives a restart; an action page relays nothing; a `work_item` link's `agent_id` may be left out for the same list; `time.at` is ISO 8601 with offset; `SesoriToolArgumentParser` checks `kindFields` in lists |
| 4 | 🌿 PR links | 3 | merged (#3200). Deviations: the settled event comes from `_applySnapshot` once per PR state and head, not from `_recordReport` per watcher, and carries no session (links resolve globally since step 3); the link takes `pr` (`owner/repo#N` or URL, as `watch_pr`) instead of `repo` + `number`, stored lowercased; "approved" is a new snapshot `headApproved` (an approval on the head, no required reviewer awaited), since there is no review decision field; a closed PR whose watch already ended reads as unwatched |
| 5 | ⚙️ Blocked items in the app | 3 | merged (#3203). Deviations: a `workItem` link carries `agentName` (null when the bridge no longer knows the member), resolved by `workOfAgent`, since the agent page knows only its own agent; `blocked` carries `waitsOnSesori` from the bridge, so the app never re-derives it; links and outcomes decode an unknown kind from a newer bridge; a refused wait shows "· rejected" / "· can't do" with a cross plus a "Sesori decides" line; the card frame and icon line moved to `module_prego` (`PregoContentCard`, `PregoIconTextLine`) and the open card uses them too; an item that blocks or unblocks keeps its card's place under the tab's `RegroupHold` until the user lets go |
| 6 | ⚙️ Delegation lands on the list, and Sesori's waits | 3 | merged (#3201). Deviations: the text check counts the closing line without the item id, which is only known once the item is added, so a stored message may pass 16,000 characters by the id's length; `add_work_item`'s description also points Sesori at `message_agent`'s `work_item`; the refusal texts moved into a `WorkListRefusalFormatter` class shared by both groups |
| 7 | 🚧 Auto-wake loop | 3 | merged (#3199). Deviations: the client needs no l10n keys, since both notices show as the plain notice line with their summary, like `workChanged`; `allowAutoWake` is asked right before the send, so only sent wakes count and a held wake retries one grace later; a list change after a wake also restarts the grace; the stall notice goes out once a grace has passed after the second wake without progress |
| 8 | ⚙️ Small check-in digest and a compact `list_work` | 3, 7 | in-review. Deviations: a paused agent's open work is left out of the stalled group, since its pause already names why it waits; a block that waits on Sesori is listed once, in that group, even when it is also stale; a block's waits "move" when it is set or a link resolves (`WorkBlock.lastMovedAt`); the block wording moved into `WorkLinkTextBuilder.waits`, shared by `list_work` and the digest; the playbook needed no change; `list_work` and the digest show a block's reason and waits as one bounded line (`WorkLinkTextBuilder.blockPreview`: line breaks folded, reason cut at 160 and waits at 300 characters), full text in `get_work_item` |
| 9 | 🌿 Preferences skill | 6 | merged (#3205). Deviations: the "after each answer" line names answers already sent to an agent, which covers the "update the decision profile" line step 6 left out; the line has Sesori keep the skill shared with everyone ("save_skill, then share_skill"), so a profile without the seed gets one from its first lasting rule; the seed is done outside the PR, by Sesori (`save_skill`, then `share_skill`), from a draft Eng provides |
| 10 | 🌱 Regression docs | 2–9 | pending |
| 11 | 🌱 Verify and retire | 10 | pending |

Steps 2 and 3 can run in parallel. After step 3, steps 4, 5, 6 and 7 touch mostly different files and can run in
parallel. Steps 6 and 7 both edit `orchestrator.dart` wiring, so whichever merges second resolves an ordinary conflict.

## Answered questions (user, 2026-12-11)

1. **Auto-wake budget:** auto-wakes share quiet hours and the daily cap only. The 120-minute per-agent wait is dropped.
2. **PR approval:** a PR link also resolves on approval, in addition to merged or closed.
3. **Preferences store:** a shared Sesori skill seeded from the decision profile within 8 KB (lasting rules, no dated
   history), updated by Sesori after each answer. It is step 9.
4. **Phase 1:** approved; one PR per step under the usual gate.
