# Sesori MCP For Agents

## Capability

The bridge serves its own MCP server, `sesori_bridge`, to agents in the harness sessions it launches, so an agent can
read the computer's scheduled tasks, their runs and a run's transcript, propose task changes the user allows on
their phone, send the user a page of questions, set wake-ups for their own session (outside a Sesori profile; Sesori's
own sessions set one-off duties instead), and have the bridge watch a GitHub pull request
([pull request monitor](pull-request-monitor.md)), through the same bridge services the app uses.
The tools come in groups. Every session gets `tasks`, `pages`, `wake_ups` and `pr_monitor`. The
`agents`, `messages`, `work`, `inbox`, `duties`, `learning`, `secrets` and `added_tools` groups reach only Sesori's own
sessions, its orchestrator and its long-lived agents.
The server is streamable HTTP on `127.0.0.1` with an ephemeral port, JSON responses only, and a per-launch bearer token
that names the calling session. The tools are always on: neither the app nor
`sesori-bridge config` has a switch for them.

Claude Code sessions, Codex threads and Pi, Oh My Pi, Grok, GitHub Copilot, Antigravity, Cursor (2026.09.23 and newer) and OpenCode (2.2.0 and newer)
sessions get the server. On Antigravity, a user session's `session/new`, `session/load` and `session/resume` also name
it under `_meta.antigravity.eagerMcpServers`, so no lazy MCP config read asks an extra permission. The hidden
catalog-discovery session gets neither the server nor the meta. The short-lived history process gets the meta with
no server, and Antigravity skips an eager name it was not given (seen on 1.5.2; 1.5.29 still honours the meta). Hermes 1.0.8 and newer sessions
always get it; Hermes 0.22.3 to 1.0.7 sessions get it only while the active Hermes profile has no MCP servers of its
own, because there a session given one breaks the profile's own servers
([hermes-agent#143502](https://github.com/NousResearch/hermes-agent/issues/143502)), and DeepSeek sessions get it from adapter 0.3.0; their checks run headlessly against the endpoint. Per-harness status is in [harness capabilities](../HARNESS_CAPABILITIES.md).

| Tool | Effect |
|---|---|
| `list_tasks` | Every task not yet done: id, name, project (the caller's marked), schedule, on or off, next run, last outcome. Optional `project_id` filter; one no task or project has is an argument error. |
| `get_task` | One task's full definition and state; without `task_id`, the caller's own task when the caller is a scheduled run. |
| `list_task_runs` | A task's newest runs, newest first, with the start of each run session's final reply. |
| `get_task_run_transcript` | One run's session as text, newest page first, about 20,000 characters a page, with a `page` cursor to older messages. Archived run sessions work. |
| `create_task` | Proposes a new text task in the caller's project (or `project_id`) with the caller's harness; worktree off, fast mode off, default agent. An optional `command` runs before each run's prompt. |
| `update_task` | Proposes changes to name, prompt text (or a command task's arguments), schedule, time zone, missed-run policy, run mode, model, effort and approval mode. Left-out or empty fields keep their value, so an agent cannot clear a command's arguments (a v1.16 app's task editor can). The request lists only fields that differ from the task, which the app shows as a table: the label in its own column, the old value struck through with a red line above the new one. A prompt change shows as a git-style line diff (removed lines red, added lines green, two unchanged lines around each change and an `@@` line for the rest); in each run of removed lines followed by added ones, the first removed line pairs with the first added one and so on, and the words a pair changed get a stronger tint, unless the pair shares no word. The bridge lists those words on the fence line (`diff words=<line>:<start>-<end>,...`). An older app ignores the word list and shows the field rows as plain struck-through lines and the diff without word marks. `command` sets or replaces the shell command each run runs first and `remove_command: true` removes it; passing both is an argument error, and a task that runs a slash command cannot take one. |
| `pause_task`, `resume_task`, `run_task_now` | Propose pausing, resuming or running a task once now. |
| `send_page` | Shows the user a page: a title, an optional intro, and sections with headings, Markdown bodies, images and single, multiple or text questions. Returns at once; the answer arrives as a notice. |
| `schedule_wakeup` | Sessions outside a Sesori profile only (Sesori's orchestrator and agents set one-off duties; a sub-agent of theirs is refused): sets a wake-up for the caller's root session: a label, a prompt and `when` (`in` or `every` N minutes, or `daily`, `weekdays` or `weekly` at `HH:MM` in `time_zone`, default the bridge computer's), and an optional `command` to run first. Needs no approval unless it runs a command outside Approve everything. |
| `list_wakeups` | Sessions outside a Sesori profile only: the root session's wake-ups, soonest first: label, id, next time, how it repeats and whether it runs a command first. |
| `cancel_wakeup` | Sessions outside a Sesori profile only: cancels one of the root session's wake-ups by `wakeup_id`. |
| `get_brief` | Sesori's orchestrator or an agent: who it is, its label, whether it is paused, its saved instructions, and the open items on its own work list ("Your open work:", one line each with name and id, plus open/total subtasks where it has any; left out when none). The orchestrator's brief also carries the fixed playbook. |
| `list_harnesses` | Every member: the harnesses on this computer that can run an agent, and whether each can start now (the same source as `GET /sesori`), plus each harness's added accounts as `; accounts: Work (account: work), ...`. With `harness`, only that one and its available models as `provider/model; efforts: low, high (default: low)`; a list that is old is read anew, which can start the harness, and one that can't be read is said so. |
| `create_agent` | Orchestrator: starts a long-lived agent from `name`, `role`, `harness` and optional `model` (`provider/model`), `effort` (needs `model`; the model's default effort without it), `folder`, `label` and `account` (an id from `list_harnesses`; without it the agent runs on the computer's login, and an unknown account is refused and creates no agent). |
| `start_one_off_task` | Every member: starts a separate session for one job from `name`, `prompt`, `harness` and optional `model`, `effort`, `folder` and `account` (as `create_agent` takes them), in YOLO, titled with the name. The name has at most 60 characters. It returns the `session_id` at once; the answer comes later as a notice. At most 3 work at once on the computer, a fourth is refused with their names. |
| `list_agents` | Orchestrator: its profile's agents with id, label, harness and whether each is paused and why, plus how many messages from Sesori to it have waited over a minute undelivered, and since when. |
| `update_agent` | Orchestrator: renames one of its profile's agents and/or changes its label, by `agent_id` with `name`, `label` or both; answers the agent's `list_agents` line, without undelivered messages. |
| `set_agent_model` | Orchestrator: sets the `model` (`provider/model`) and optional `effort` (variant id; the model's default when left out) one of its profile's agents runs on from its next turn, by `agent_id`. With another `harness`, moves the agent to a new session there first (the `model` is then optional: the harness's default). With `account` (an added account id of the agent's harness, or of the given harness) or `computer_login: true`, puts the agent on that account or the computer's own login; model and account can be set together or alone. |
| `pause_agent` | Orchestrator: pauses one of its profile's agents by `agent_id` with a `reason` and stops its running turn; a paused agent keeps its first pause. |
| `resume_agent` | Orchestrator: clears the pause of one of its profile's agents by `agent_id`, unless the user paused it. |
| `retire_agent` | Orchestrator: retires one of its profile's agents for good by `agent_id`; its duties and its items about the user's answers in the Inbox come back to Sesori, and the reply lists them and its open work. |
| `merge_agent` | Orchestrator: merges `agent_id` into `into_agent_id` (both its profile's agents) in the background: a handoff, then the first's open work and duties go to the second and the first is retired. |
| `list_profiles` | Orchestrator: every profile on this computer, archived ones included, oldest first: name, id, its own and archived marked. |
| `move_agent` | Orchestrator: files a bridge-owned page asking the user to approve moving `agent_id` to `to_profile_id`; on Approve the agent moves with its session, duties, instructions and own skills. |
| `list_outside_sessions` | Orchestrator: the newest active root sessions on this computer that are no profile's orchestrator or agent (terminal, IDE and 1.x app sessions, any harness), with session id, harness, folder, title, last activity and running or idle. Optional `harness`, `folder` (absolute), `limit` (default 20, 1–50) and `rescan`. |
| `create_agent_from_session` | Orchestrator: hands one of those sessions to a new agent by `session_id`, `name`, `role` and optional `label`; the session itself becomes the agent's conversation. |
| `create_worktree` | Orchestrator or agent: adds a git worktree on `branch` under the bridge's worktrees root (`~/.sesori/worktrees/<repo>-<hash>/<branch>`) for the repository in the absolute `folder`, or in the caller's own project, and records it as the caller's. An existing branch is checked out; a new one starts at `base`, or at the freshly fetched default branch. Answers with the path. |
| `list_worktrees` | Orchestrator or agent: the worktrees `create_worktree` made, oldest first, each with branch, path, maker and what cleanup would do now ("would remove", "would forget: its folder is gone" or "kept: <reason>"); listing removes nothing. An agent sees its own; the orchestrator its whole profile's, retired agents included, or one agent's by `agent_id`. |
| `remove_worktree` | Orchestrator or agent: removes one of its own worktrees by `path` now, under the cleanup rule without its liveness checks, or says why it is kept. The branch stays. |
| `pause_self` | Agent: pauses itself with a `reason` until the orchestrator resumes it. |
| `message_agent` | Orchestrator: sends one of its profile's agents a message by `agent_id` and `text`, and with optional `work_item` (`name`, `summary`, `details`, `subtasks`) hands work over: the item lands on the agent's list in the same call and the result names its id. When earlier messages to that agent have waited over a minute, the result adds e.g. "2 earlier messages to SEO are not confirmed as read yet, the oldest from 2026-12-22T12:07:00Z. Don't send them again: they stay in line until they are read." |
| `message_sesori` | Agent: sends the orchestrator a message with `text`; the result names the agent's own earlier undelivered messages the same way. |
| `list_work` | Orchestrator or agent: the open and blocked items on its own work list, or (orchestrator) on an agent's by `agent_id`, one line per item: name, id, state (`open`, `blocked`, `completed <time>`), subtask progress, and a blocked item's reason and waits, cut short; no summary (`get_work_item` has it), so a long list stays short; `include_completed` adds the completed ones. |
| `get_work_item` | One work item in full: its block (reason, since when, and each wait with its outcome so far, an answered page's answers and a rejected page's note indented under it) or completion and note, summary, details and subtasks with ids. An item about a page or To-do the user acted on also shows it as it is now, with everything the user sent. |
| `add_work_item`, `update_work_item`, `complete_work_item`, `delete_work_item` | Add an item (`name`, optional `summary`, `details` and `subtasks`), change its name, summary or details, complete it with an optional `note` (`item_id`, or several with `item_ids`: all or none), or remove it. An item about the user's answer needs the note, which the user reads, and can't be removed. Completing an item a script duty added output to since `get_work_item` last showed it is refused ("New output arrived since you last read this item; read it with get_work_item, then complete it."). |
| `block_work_item`, `unblock_work_item` | Block an open or blocked item with a `reason` (up to 500 characters) and optional `waiting_on` links (`work_item` with `item_id` and optional `agent_id`, `todo` with `todo_id`, `question_page` with `page_id`, `pull_request` with `pr` as `owner/repo#123` or its URL, or `time` with an ISO 8601 `at` carrying its UTC offset); with none, Sesori decides. Re-blocking replaces the block. `unblock_work_item` lifts a block by hand with an optional `note`. |
| `add_subtask`, `update_subtask`, `complete_subtask`, `delete_subtask` | Add a subtask at the end of an item, reword one, complete one, or remove one. |
| `file_question_page` | Orchestrator: files a page in its profile's Questions inbox: the `send_page` page plus `priority` (`urgent`, `high`, `normal` by default, `whenever`) and an optional `for_agent` tag, plus an optional `opening` (`past_sessions` or `offer`, any other value refused) that marks the first run's two pages for the app's one-tap card. Its questions (and those of `add_to_question_page` and `update_question_page`) may also be `kind: "secret"` with `secret_form` (`key` or `username_password`) and `secret_retention` (`ephemeral` or `persistent`, which is refused for now); both are required for a secret question, which is never required. Never blocks the orchestrator. |
| `list_question_pages` | Orchestrator: its profile's waiting pages, oldest first, with priority, question count and whether the user opened each. A page the user sent back to refine or answered in part is listed with them, as not waiting for the user, with what they sent. `status` `settled` lists only the answered, rejected and withdrawn pages, most recently settled first, up to 20 (the result says when it cut more), each with how it ended and its answers: chosen options, text answers and notes. A page its owner finished says "answered; finished by Sesori <time>" (or "rejected by the user; finished by Sesori <time>"), without the time the user answered; `all` lists the waiting pages followed by those. `query` keeps only pages whose title, question titles, chosen option labels, text answers, notes or withdraw reason contain it, ignoring case (not the status words, dates or ids the result adds). Empty `status` and `query` read as absent. |
| `add_to_question_page` | Orchestrator: appends sections to a waiting page by `page_id`, refused once the user opened or answered it. |
| `update_question_page` | Orchestrator: replaces a waiting page's title, intro and sections by `page_id`, even after the user opened it; the app marks it Updated. A question that keeps its id keeps the user's draft answer. An optional `what_changed` (one line, up to 500 characters) tells the user what is different. It also gives a page With Sesori back to the user, which an agent may do with a page filed for it ([Giving back](sesori-questions-and-todos.md#giving-an-item-back)). Refused once the page is settled for good. |
| `dismiss_question_page` | Orchestrator: withdraws a waiting page by `page_id` with a one-line `reason` the user sees ("Withdrawn by Sesori · <reason>"). Refused once the page is answered, rejected or withdrawn. |
| `file_todo` | Orchestrator: files a To-do from `title`, Markdown `details`, `priority` and an optional `for_agent` tag. An optional `mcp_server` makes it an MCP sign-in To-do for that server (see the inbox notes below). |
| `list_todos` | Orchestrator: the To-dos waiting for the user or sent back to refine, oldest first, with their ids and any open refine request. |
| `update_todo` | Orchestrator: changes a waiting To-do in place: `title` (replace, 1–200 characters), `details` (replace) or `append_details`, `summary`, and a short `reply` to the user's refine request. A blank optional field counts as absent, so a call whose only change is a blank title is refused. While a refine request is open, every update must name it by `question_revision`, even one that only changes the title, details or summary. The app marks it Updated. It also gives a To-do With Sesori back to the user, which an agent may do with one filed for it ([Giving back](sesori-questions-and-todos.md#giving-an-item-back)). Refused once the To-do is settled for good. |
| `withdraw_todo` | Orchestrator: withdraws a waiting To-do by `todo_id` with a one-line `reason` the user sees. An agent may withdraw only its own waiting issue report. Refused once it is done, rejected or withdrawn. |
| `report_issue` | Sesori or an agent: files an issue report To-do about a Sesori problem (bridge, app, relay or a Sesori tool, never the user's own project) from `title`, `description`, an optional `excerpt` (at most 16,000 characters) and `priority`. The user reviews it and may edit, send or discard it; nothing leaves the computer without their approval. Refused outside Sesori sessions, past the limits, and for a duplicate title (see the inbox notes below). |
| `notify_user` | Sesori or an agent: pushes `title` and `body` to the user's phone as `kind` `requested` (the user asked to be told) or `urgent` (critical, can't wait), with a `reason`, and files it as a notification To-do. Waits for the auth server and says whether it reached a device and, if not, why, plus what to do instead (never resend). Refused outside Sesori sessions, past the limits (title 80, body and reason 200 characters), and for a second urgent one from the same sender within 10 minutes (see the inbox notes below). |
| `list_duties` | Orchestrator: every duty of its profile; agent: the duties it owns. Each with id, category, projects, owner, schedule and time zone (or script and interval), next fire (or off, or done), the item it adds and, when it has one, "runs a command first, in <folder>: <command>"; then the categories in use and the known projects (the folders of the profile's agents' sessions, scratch folders excluded). |
| `create_duty` | Orchestrator, or an agent for itself; no user approval, so a reminder the user asks for is simply created: a duty from `name`, either `schedule` with `time_zone` or `script` with `every_minutes` (1 or more; both kinds or a half of one is refused). A blank `script` counts as left out, and then `every_minutes` is ignored, so a caller that fills every field still creates a scheduled duty; `update_duty` does the same beside a `schedule` or `time_zone`, while `every_minutes` alone still changes a script duty's interval. `schedule` also takes a relative one-off, `{"kind":"in","minutes":N}` with N from 1 to 10080 (otherwise `minutesOutOfRange`, which points to `once` with `at` for later), whose `time_zone` is optional (default the bridge computer's zone, else UTC): it fires at now plus N rounded up to the next whole minute, stored as that instant, and shows as a `once` at its local minute in that zone. Optional: `command` (scheduled duties only, refused with `script` as `commandNeedsSchedule`; like a script it needs a session that approves everything): a shell command run right before each fire in the owner's session folder (its worktree when it has one), stopped after 10 minutes, its result added after the item's details; `category` (up to 40 characters), `projects` (known projects only; an unknown one is refused with the known list; default the owner agent's project, or none for Sesori), `owner` (an agent id or `sesori`; left out, the caller; an agent naming `sesori` or another agent is refused) and the item's `item_name` (default the duty's name), `item_summary`, `item_details` and `item_subtasks`. Answers with the next fire. |
| `update_duty` | Orchestrator, or the agent that owns the duty: change any of `create_duty`'s fields and `enabled` by `duty_id`; left-out fields keep their value, including `category` and `projects` (a new `projects` list replaces the old one); turning a duty from one kind to the other takes both fields of the new kind, except that a relative `schedule` alone turns a script duty into a scheduled one. A relative `schedule` moves a reminder, and the zone it resolved in replaces the stored one. `command: "none"` takes the command away; turning a duty into a script clears it; a new owner runs it in their own folder. Only the orchestrator changes `owner`. |
| `delete_duty` | Orchestrator, or the agent that owns the duty: deletes a duty by `duty_id`; items it already added stay. The ownership check is repeated in the delete itself, so a duty Sesori took over meanwhile is refused to the agent. |
| `update_instructions` | Orchestrator or agent: replaces its own saved instructions with `text` (4 KB at most). |
| `read_skill` | Orchestrator or agent: one skill it loads, by `skill_id`, as its name, description and text. |
| `save_skill` | Orchestrator or agent: a new skill from `name`, `description` and `text`, or changes one by `skill_id`. An agent's new skill loads for that agent only and tells the orchestrator; the orchestrator's loads for itself. |
| `attach_skill` | Orchestrator: adds `agent_ids` of its profile to an agent skill. |
| `share_skill` | Orchestrator: shares a skill by `skill_id` with everyone in its profile. |
| `run_with_secret` | Orchestrator or agent that received the secret: runs `command` (4,000 characters at most; control, bidi and zero-width characters other than tab and newline are refused, so nothing hides part of it from the user) in its session's folder (worktree first) with the secret in the environment (`SESORI_SECRET`, or `SESORI_USERNAME` and `SESORI_PASSWORD`). Optional `allow_for_minutes` (5 to 10,080, 7 days) asks to go on without asking for that long and needs a `reason`; `reason` (one line of visible characters, 200 at most) may also come alone. The request shows the user both. Returns at once: an approval To-do waits for the user unless they allow that secret always or for a time still running, and the result names its run id (the To-do's id) for `withdraw_secret_run`. The result (exit code, stdout and stderr up to 64 KB each, every raw, base64 and base64url (also inside longer base64), percent (upper and lower hex, RFC 3986 strict), hex, JSON-escaped and HTTP Basic form of the secret shown as `[secret hidden]`; output cut short or from a killed command first loses the tail a secret could start in), the denial, or a cancellation reaches the session as a notice; a gone session gets nothing and the bridge logs it. Runs stop after 2 minutes or at shutdown. Output is kept in memory only. A bridge restart or crash while the command runs is told to the asking agent's current session in one notice: its output is lost and it was not run again. After a normal restart, which waits until the command has ended, the notice says that it was stopped and may have done part of its work; after a crash, or when the bridge can't tell, that it may still be running and to check that before running it again. The bridge never runs it again by itself, a second restart tells nothing more, and a retired agent or deleted session hears nothing. Until the run ends the database holds only that notice, with the secret's name and the command. |
| `save_secret_from_command` | Orchestrator or agent: runs `command` (the `run_with_secret` command checks) in its session's folder (worktree first), with nothing added to its environment, once the user approves, and saves its stdout as a new key secret named `name` (200 characters at most, one line, no hidden characters) with an optional `note` (200 characters at most) kept for `retention` (`ephemeral` or `persistent`; persistent is refused with the "can't keep secrets past a day" text while the secret store is unavailable on this start). Only the calling session receives it, so its `run_with_secret`, a duty's `secret_id` and Settings › Secrets see it, stored exactly as a pasted secret-question answer. Returns at once with a run id (the approval To-do's id) for `withdraw_secret_run`. The approval To-do (kind `secretSave`, title "Save a command's output as the secret “<title>”", push "<agent> wants to save a command's output as a secret") shows the command, folder, title and retention, with Allow once and Deny only; Deny runs nothing. The output is trimmed of outer whitespace, keeps inner newlines, and stays in memory only: never written to disk, logged, stored in a To-do or put in a notice. The success notice carries only the secret id, title and byte length. Nothing is saved, with a notice saying why, for empty output, output over 16 KiB, output that is not valid UTF-8 or holds a NUL character (named without its bytes), a non-zero exit (the notice shows the start of stderr, 2,000 characters at most, with every form of the trimmed stdout shown as `[secret hidden]`), a timeout (2 minutes), the computer sleeping, a command that could not start, or a secret store that did not keep it. A restart withdraws a waiting save and tells its session. One while the command runs is told in one notice as for `run_with_secret`, which points to `list_secrets` to see whether the secret was saved. The secret goes to the asking agent's session as it is when the secret is kept: its session is read and the secret stored in one database transaction, so a harness move commits wholly before (the secret goes to the new session) or after (the move carries it). A move while the approval is filed re-points the request; an agent retired meanwhile has its request withdrawn, or nothing saved. A restart's cancellation of a waiting save or `run_with_secret` run goes to the asking agent's (or the orchestrator's) current session, not the one the approval names; when that agent has retired since, the To-do is withdrawn and no session is told. |
| `list_secrets` | Orchestrator or agent: an agent sees the secrets its own session received, the orchestrator those of every agent in its profile. Each entry has the name, id, whether it is a key (`SESORI_SECRET`) or a login (`SESORI_USERNAME`, `SESORI_PASSWORD`), retention, who asked for it and the note, never the value. A secret whose store is locked on this start is listed as unusable until then. |
| `update_secret` | Orchestrator or agent: changes `name` and/or `note` (`"none"` clears the note; a new note has 200 characters at most, and a longer one stored before stays) of a secret `list_secrets` shows it. A name another secret of the same profile has or had before (ignoring case and spacing, locked ones included) is refused, here, in `save_secret_from_command` and when a secret question is filed, so an approval never shows one secret as another; a secret outside its list is "No secret of that id is available to this session". |
| `forget_secret` | Orchestrator or agent that received the secret: drops an ephemeral one and withdraws its runs still waiting for the user. Any other session, or a secret that expired (a day) or went with a restart, is "No secret of that id is available to this session". A persistent secret is refused ("only the user removes it, in Settings › Secrets"); one whose secret store is locked on this start is "“<title>” is saved, but this computer's secret store wasn't available when Sesori started; it becomes usable after Sesori restarts with the store unlocked (normally after logging in to this computer)." for its receivers, for `run_with_secret` too. |
| `withdraw_secret_run` | Orchestrator or agent: withdraws its own `run_with_secret` or `save_secret_from_command` run by `run_id` while it still waits for the user's approval, the same way `forget_secret` does, so the approval To-do leaves the inbox and the command never runs; the session learns it from the result ("Withdrew the run"), not a notice. Another session's run, and one that already started, ended, was answered or withdrawn, is refused with "No run of that id from this session waits for the user's approval … nothing changed." and changes nothing. The approval To-do's guarded settle decides a race with the user's answer: when the answer settled it first, the withdrawal is refused and the run goes on as answered; when the withdrawal wrote first, the answer is "already settled" and the command never runs. A failed withdrawal write is an error and leaves the run waiting. When an agent is retired or merged, its waiting requests of both kinds are withdrawn too, and one approved at that same moment runs nothing. |
| `list_added_tools` | Orchestrator or agent: the tools of the MCP servers the user added in Sesori that the caller may use, of all or of one `server`, with each tool's description and inputs; a tool that is off is left out, and a server that can't be asked says why without hiding the others. At most 8,000 characters: a longer list leaves out the inputs, then shortens and leaves out descriptions, then is cut and says so. With `tool` it gives that one tool with its inputs. |
| `call_added_tool` | Orchestrator or agent: calls one `tool` of one added `server` with `arguments`, once, and answers with its text (40,000 characters at most). Wrong inputs, an unknown tool, a tool that is off and one to ask about each time are refused with "Nothing was called." and what to change. Text patterns in the inputs are left for the server to check. |
| `update_added_server` | Orchestrator: gives an added `server` to agents (`give_to`, ids or `sesori`), takes it from others (`take_from`), or gives it to all (`all_agents`), and sets its `purpose`, one line of at most 120 characters. No user approval. Answers with who may use it now. An agent that is given one it couldn't use before gets the notice about it; one that calls the tool is told to ask Sesori. |
| `request_added_server` | Orchestrator: asks the user to add an MCP server by `name`, `address`, `sign_in` (`none` or `key`), who may use it (`all_agents` or `agent_ids`, with `sesori` for itself), one line of `purpose` and one of `why`; with `change_address`, asks for a new address of a server it names. Files an approval in the inbox and changes nothing. A taken name, a bad address, an unknown agent or a key without a secret store is refused at once; signing in with the browser and programs aren't supported. See [Added MCP servers](added-mcp-servers.md). |

## Required Behavior

- The endpoint binds only the loopback interface before any plugin starts and closes at shutdown after in-flight
  answers finish. Shutdown waits at most 5 s for them: a tool call still running then (a stalled `gh`) is answered
  as failed because the bridge is shutting down, even one still waiting on its grant lookup, and no tool starts after
  that. The answer says that the call may have gone through, so the agent checks before it repeats it. The PR monitor's `gh` commands, from a tool call or a background poll, are killed; git and other commands
  finish.
- It refuses before reading the body: any `Origin` header (403), a `Host` other than `127.0.0.1` or `localhost` with its
  own port (403), another path (404), another method (405 with `Allow: POST`), a non-JSON content type (415), a
  declared body over 1 MiB (413), and a missing or non-Bearer `Authorization` (401). A streamed body over 1 MiB is read
  without being kept and refused with 413.
- Tokens are 256 random bits, held in memory only, one per launch. A token the bridge never minted, including one from
  before a restart, gets HTTP 401 for every method. A minted token that is not yet bound to a backend session may
  `initialize`, `ping` and list tools, but every tool call answers that the session is not linked yet.
- A bound token resolves to the Sesori session that holds its plugin and backend session id, read from the session row
  at each call. A token never resolves to another plugin's session with the same backend id.
- Sesori's tools are always on, and every launch mints `tasks`, `pages`, `wake_ups` and `pr_monitor`. `agentTools: false`
  and `agentToolGroups` in a config a v1.16 bridge wrote are not read, and the next saved setting drops them.
  `sesori-bridge config agent-tools` and `config tool-group` are gone.
- `GET /settings` sends `agentToolsEnabled: null`, so v1.16 apps show no Agent tools section for this bridge and never
  send its updates. This app shows none for any bridge, v1.16 ones included.
- `tools/list` and the `initialize` instructions cover only the token's groups, and a call to another group's tool is
  the same -32602 "Unknown tool" as a name that does not exist.
- Once Sesori is set up, every launch also mints `pr_monitor`, `agents`, `messages`, `work`, `inbox`, `duties`,
  `learning`, `secrets` and `added_tools`. A session Sesori runs itself (its orchestrator or one of its
  agents) gets those nine groups and only those, so no `schedule_wakeup`: it sets a one-off duty instead; any
  other session is narrowed to `tasks`, `pages`, `wake_ups` and `pr_monitor` once its launch is bound. Before binding, a launch lists every group it was minted with, so
  a non-pivot session may briefly see the pivot groups, and Sesori's own session the other groups; calls to
  groups outside the narrowed grant are refused. A bound non-pivot session never reaches `agents`, `messages`, `work` or
  `inbox`.
- Each `agents` tool checks the caller's role on its session row: a session that is neither Sesori's orchestrator nor an
  agent is refused, `create_agent`, `list_agents`, `update_agent`, `set_agent_model`, `resume_agent`, `retire_agent`, `merge_agent`,
  `list_profiles` and `move_agent` refuse an agent, and `pause_self` refuses the orchestrator. The orchestrator reaches
  only its own profile's agents; another profile's agent id reads as unknown.
- A one-off task's prompt goes out after a note the chat never shows: finish first, ask nobody, and the agents'
  ask-first limits. Its session gets no Sesori-only tools, so it can't start tasks itself, and
  `list_outside_sessions` leaves it out.
- Its asker is told once, 30 to 60 seconds after the session went quiet: the last reply (cut at 16,000 characters), or
  that it failed, was stopped, gave no answer or was cut off by a bridge restart. A restart in between loses nothing.
  An asker that moved harness is told in its new session, a paused one when it resumes, a retired one never. Deleting
  the task's session tells nobody.
- A task that hit a usage limit waits for the reset when the computer's auto-continue switch was on at its start, and
  takes none of the 3 places meanwhile. With the switch off, or no known reset, its asker is told it didn't finish.
- A task an agent waits for doesn't hold up its other work: with open items it gets the 10-minute wake as usual, and the
  wake names the task so it isn't started twice.
- `create_agent` refuses a blank or over-40-character name, a name its profile already uses (case-insensitive,
  including the orchestrator's), a label over 40 characters, a blank role or one over 4 KB, a harness that cannot run
  an agent, cannot start now or, once started, turns out not to carry the tools, a `model` or `effort` the harness does not offer (an
  unreadable model list lets it through, as for `update_task`), and a `folder` that is relative, missing or not a directory. With a `folder`, the agent
  works in that folder's catalog project (opened without git when new); without one, in Sesori's scratch folder. The
  session is created on the named model at the named effort, or the model's default, set to Approve everything, and its role is saved as its instructions.
- `update_agent` checks a new `name` and `label` as `create_agent` does (blank or over-40-character name, a name another
  member of the profile uses, case-insensitive, a label over 40 characters); the agent may take its own name in another
  case. Neither given (or both blank) is an argument error, and a blank `label` leaves the label as it is. An unknown
  or another profile's agent id is refused. The app's agent list reloads `GET /agents` at once, on
  `sesori.profiles.changed`, as it does after `create_agent` or `pause_agent`; an open agent page reloads when the
  orchestrator's turn ends.
- Instructions live at `<home>/.sesori/profiles/<profile>/learning/instructions/<agent id or orchestrator>.md`,
  owner-only. `get_brief` returns them; the `agents` group's `initialize` instructions and `get_brief`'s description
  both say to call it at the start and after every compaction, since OpenCode gets no `instructions`.
- `get_brief` also lists the caller's open work items live, after its instructions, so the instructions only need to
  say who the member is and how it works. An empty list adds no section.
- `get_brief` ends with the added MCP servers the caller may use, by the name the user gave them and Sesori's line on
  what each is for ("Name: purpose"), and with how to use them. It has no such part for a member that may use none, and
  never a server's own text.
- Taking a server from an agent while all may use it leaves it to everyone else on the roster then; agents that join
  later don't get it. Calls of `update_added_server` at once all count.
- Each `list_added_tools` and `call_added_tool` checks anew on the computer who calls, which servers of its profile it
  may use, and the tool's setting. A retired agent, another profile's agent, an agent that isn't on the server's list
  and a session that isn't Sesori's reach no server. A change counts from the next call, without a restart.
- Before a call the bridge asks the server for its tools and checks the inputs against the tool's own schema. A tool
  whose schema the bridge can't read is listed with it as it is and called without that check. The bridge sends
  a call at most once; after a failure the agent hears whether it may have gone through, so it doesn't just repeat it.
- An added server's names, descriptions and inputs are quoted on their own line under a sentence that says whose they
  are, and every line of its answer starts with "> ", so none can pass for Sesori's words or a notice. Errors name the
  server and what to do, never an address or a key; the log holds no arguments and no answers.
- When the user adds a server, the profile's orchestrator gets one notice, and so does each agent chosen for it by
  name. A server for all agents wakes no agent, and a server that was refused or is already gone tells nobody.
- Both fixed "How you work" playbooks, Sesori's and the agents', say what to do on a Mac without Apple's developer
  tools: tell the user to install them (macOS's question, which may be behind Sesori's window, or
  `xcode-select --install`), and ask before working around the missing git. An agent says it to whoever gave it the
  work: Sesori through `message_sesori`, or the user who wrote in its chat.
- The orchestrator's `get_brief` puts a fixed "How you work" playbook between its role line and its instructions; the
  user cannot edit it and agents never get it. It has Sesori keep a `success-<project>` skill per project, revised
  through its existing `skill_id`, keep proposing the agents, duties and work that close the gap, propose new agents
  of its own idea on a question page and create them only once the user approves (the user's own request for an agent
  or helper is the approval, so it is created without asking again; duties need no approval; work for existing agents
  needs none either, and is handed over with `message_agent`'s `work_item`; `add_work_item` with `agent_id` is only for
  list edits that need no message), say "Inbox" when it mentions a question page, as only the two first-run pages
  marked with `opening` show in the chat, keep its own promises and expected results as items on its own list blocked on what it
  waits for, tag a page or To-do for one agent with `for_agent` and link it on that agent's item (a page mixing agents
  is Sesori's to split and relay), message an agent with the replacement when withdrawing a page or To-do it waits on,
  never relay again an answer marked "already sent to it", propose moving an agent to another profile with
  `move_agent` (which files its own approval page, so Sesori files none), and ask about priorities, constraints and
  deadlines instead of guessing. It keeps the user's lasting preferences in one `sesori-preferences` skill shared with
  everyone, reads it before filing a question page and asks only what it leaves open, and after each answer (one
  already sent to an agent included) adds any lasting rule through the skill's `skill_id`, with no dated history and
  under the 8 KB cap.
- A new profile's orchestrator (first setup and `addProfile`) gets an opening notice whose guidance is the role line
  plus a first run, in plain words (no CI, PR, main branch or agent; "a helper"). Sesori doesn't greet (the app's
  first run already did) and starts with one chat line on what it found, with nothing before it about its brief, its
  tools or what it is about to do: the AI tools that can start now
  (`list_harnesses`) and the user's project folders by name with only their git state, opening no file. Where it
  finds the folders depends on a silent check when the orchestrator starts (`HomeFolderAccessRepository`, which opens
  the system TCC database and never raises a prompt): with Full Disk Access, or on Linux and Windows, it walks the git
  repositories under the home folder. On macOS without it, the bridge itself lists the project folders in the
  guidance and tells Sesori to look nowhere else and run nothing in them: the distinct folders of the newest outside
  sessions (`OutsideSessionService.recentFolders`, from the stored catalog with no rescan or import, at most 20), as paths only. The pre-consent payload
  never carries a session title or any other session text, since a title can hold the start of a past prompt; Sesori
  is not told to call `list_outside_sessions`, whose lines carry titles. Each folder gets its git state ("unfinished
  changes" or "no unfinished changes") only when `KnownProjectFolderRepository` resolves it, links followed, to a
  real local path outside `~/Desktop`, `~/Documents`, `~/Downloads` and `~/Library` (iCloud Drive) and off removable
  or network volumes (`/Volumes`, `/Network`, `/net`), checking each part before reading it, and when the git data
  of its repository (the nearest folder up with a `.git`) resolves the same way: a `.git` file's `gitdir:` and a
  linked worktree's `commondir` included, and when that repository holds none of those folders (a home folder kept
  in git is skipped). Git then runs `git status --porcelain -- .` in the folder with `GIT_CEILING_DIRECTORIES` at that
  repository's parent, so it never looks past what was checked; any other folder, or one whose `git status` fails or
  times out (the failure is logged), is named alone, and setup goes on. All these git checks share one 20 s budget, well
  under the client's 180 s wait; folders left when it runs out are named alone. Sesori never mentions access or what it could not read. The bridge's
  startup diagnostics use the same check instead of listing those folders. Then Sesori files one question page
  (`opening` `past_sessions`) with one single-choice question, "Learn from my past sessions" or "Start fresh", the
  suggested one first (skipped when no harness here keeps a past session: an empty Claude Code, Codex or Grok
  history folder or an OpenCode database without sessions counts as none), with no intro, option descriptions or Recommended mark, and the page itself takes the answer.
  The question's body says what a scan reads, that it stays on this computer (the harness's model provider sees what
  is read, as in any session) and which choice Sesori suggests, and Sesori reads nothing before the user picks the
  scan. First setup suggests the scan; a later profile suggests "Start fresh", and its scan picks only the sessions whose project folder fits the
  profile's name, by folder alone, before reading any. "Start fresh" files the first offer (below), then the playbook. The scan posts one
  chat line, reads through subagents about the first user message of each session from the last 35 days, saves a
  `work-index` skill (projects with folders, recurring work, open threads), drafts a success definition per main
  project, files the first offer, and once the user has picked, one page proposing a team, its duties and those
  definitions, which says what each helper is for and not what it is doing right now, since the user may read it much
  later; no agent or duty exists before the user approves. The first offer (`opening` `offer`) is one
  single-choice page whose first option is one concrete thing Sesori can do now, worded as the action a tap takes and
  naming the helper's job, with two or three other ideas; with no project folder found it is "Show me an example" and
  its body says nothing about folders (without Full Disk Access, the found line then names only the AI tools).
  The pick approves exactly what its words say. The stores come from each harness's descriptor (`sessionHistoryStore`), resolved as the harness
  resolves them and listed with their absolute paths only when they exist: Claude Code's `projects` folder
  (`CLAUDE_CONFIG_DIR`), Codex's `sessions` (`CODEX_HOME`), OpenCode's database (`OPENCODE_DB`, `XDG_DATA_HOME`, none
  in attach mode or for a custom channel's binary), Pi's `sessions` (`PI_CODING_AGENT_SESSION_DIR`,
  `PI_CODING_AGENT_DIR`, the agent settings' `sessionDir`; its layout tells Sesori to check each project's
  `.pi/settings.json` for a `sessionDir` of its own) and Grok's `~/.grok/sessions`. With no store, the first run skips the question and files the
  offer right after the found line. A recovered orchestrator's notice has no first run.
- Skills live at `<home>/.sesori/profiles/<profile>/learning/skills/<id>/SKILL.md`: YAML frontmatter (name,
  description, `scope: everyone|sesori|agent`, `agents`, `learnedBy`, `createdAt`) and the text, 8 KB at most. The id
  is a slug of the name, unique per profile; a file that does not parse is skipped. An `everyone` skill loads for the
  whole profile, `sesori` for the orchestrator, `agent` for the agents it lists. The orchestrator never reads an agent
  skill: `get_brief` and each fired duty's notice list the skills the member loads by name, id and description, and
  the orchestrator's list adds its agents' skill names only. An agent changes only its own agent skills; the
  orchestrator its own and the shared ones.
- Skills come from `save_skill` (and `attach_skill`/`share_skill` changing who loads one), from the first-run scan's
  `work-index`, and from one bundled skill: every profile that is not archived gets the `everyone` skill "PR format"
  (`pr-format`, numbered when taken: PR title emoji, series titles, body sections, screenshots) once, at setup or add
  for a new profile and at bridge start for an older one. The profile's `learning/pr-format-skill-seeded` file records that it ran, so a skill the user edits
  or deletes is never written again; deleting that file seeds it again at the next start.
- An agent's new skill sends its orchestrator an after-turn `skillLearned` notice with the skill's id and name and the
  agent's id and name.
- On the wire a skill's `audience` is a union under `kind`: `everyone` (with the agents an Undo gives it back to),
  `sesori`, `agents` (at least one) and `unknown` for a newer bridge's kind.
- `GET /agents/:id/skills` returns the member's instructions, the skills only it loads, then the shared ones (404 for
  an unknown member). `GET /skills?profile=<id>` lists the profile's skills, oldest first. `POST
  /skills/:id/unshare?profile=<id>` is the share card's Undo: a shared skill goes back to the agents it lists, or to
  the orchestrator when it lists none; an unshared one stays unchanged and answers 409, so a second Undo says it was already undone; 404 for an unknown skill.
- `create_worktree` refuses a blank branch, a `folder` that is relative, missing or not a directory, a caller with no
  folder whose session is in the scratch folder, a folder that is not a git repository with a commit, a path that is
  already taken, no base when the default branch cannot be resolved, and a git failure, each with its own message. The
  `agents` group's `initialize` instructions and the orchestrator's playbook say to prefer it, unless the member's
  instructions name another worktree folder. Worktrees made any other way are never listed or removed. A tracked
  worktree is kept when it is outside the root, another non-retired agent on any profile has its session in it
  (reason "in use by another agent", which stays after that agent moves to another profile and ends once it retires),
  its agent is paused, mid-turn or has open or blocked work (a retired agent never counts as live; an item about the user's
  answer in the inbox has no worktree and keeps none), it has uncommitted
  changes, an ignored `.env`-like file (`.env*`, `*.env`; not inside a wholly ignored folder) that the main checkout
  lacks or has with other content, or commits on no branch, its branch has no PR or an open or closed one, its HEAD moved past the merged PR's
  head, or `gh` could not be asked. `list_worktrees` shows that verdict, where an agent's own asking turn does not
  count as working, and refuses `agent_id` from an agent and an id outside the orchestrator's profile.
- The cleanup pass runs at bridge start and then at most once an hour, from the scheduled-task timer, without holding
  up tasks or duties. It removes each worktree the rule lets go with a non-forced `git worktree remove` and drops its
  row; the branch stays. The local checks run again right before that removal, so an agent that resumed during the
  PR lookup keeps its worktree. A refused removal keeps the row. A worktree whose folder is gone loses only its own git
  registration and its row: the bridge never runs a repo-wide `git worktree prune`, so another missing worktree in the
  same repository (one on an unmounted drive, say) keeps its registration. `remove_worktree` applies the same rule
  at once to one of the caller's own worktrees, without the caller's own "agent is still working" checks, still keeps
  one another agent works in, and refuses a path the caller did not make.
- `set_agent_model` and the app's `POST /agents/:id/model` (body `SetAgentModelRequest`, answering the stored
  `SessionPromptDefaults`; `GET /agents` sends `supportsSetModel`) write one value: the agent session's remembered
  model and effort, the same one a prompt from the agent's composer writes, so the later of the three wins. Every
  later turn the bridge starts (notices, duties, wake-ups, messages) reads it at send time; a running turn keeps its
  model. Both check the model against the agent's harness list (a stale cached list lacking the model or the effort
  is refreshed once; an unreadable one lets it through) and refuse a model it lacks or an effort the model lacks (tool
  failure, or 400). Without an effort they store the model's default effort by name, since Pi keeps its last effort
  when a turn names none. The route also takes the orchestrator's roster id and writes Sesori's session the same way,
  the value Sesori's composer writes. The route answers 404 for an unknown or retired agent, and the tool refuses an
  agent caller, another profile's agent and the orchestrator itself (only the user sets Sesori's model or moves it). A
  model the harness reports itself does not replace it (#3263).
- `set_agent_model` with `account` (an account id of the agent's harness) or `computer_login: true` (the harness's
  computer login) switches the agent's account through the same path as the app's `POST /agents/:id/account`: its
  running turn stops, its harness process is released, and its next turn runs on the account in the same session.
  When that stopped a turn, a sub-agent or a background task, the agent gets a notice, "Moved to another account ·
  continuing", which starts a turn there: it says the user didn't ask for the stop, to resume the sub-agents it
  stopped with a message and to relaunch only what can't be resumed. Claude Code's sub-agents can be resumed then. An
  agent without running work gets no notice. Failure signal: "was stopped and won't be resumed" after a change.
  Model and account can be set together or alone; a model is stored first and the account then switched, both under
  the agent's move lock, so a move started meanwhile is refused, and one that ended since the call started refuses
  the call ("The agent moved to another conversation meanwhile, so nothing changed."). Both
  `account` and `computer_login: true` are an argument error (a blank `account` or `computer_login: false` counts as
  left out). An account the harness lacks is refused before anything changes, naming the harness's account labels and
  ids ("That harness has no such account. Its accounts: Work (account: work)."). With another `harness`, `account`
  names an account of that harness, checked the same way; left out, the moved agent runs on its computer login. The
  answer names the login the agent runs on now: the computer login when the account was removed during the move.
- `set_agent_model` with another `harness`, and the app's `POST /agents/:id/harness` (body `SetAgentHarnessRequest`,
  answering the moved `SesoriAgentSummary`; `GET /agents` lists the eligible `harnesses`, empty from an older bridge),
  move an agent to a new session on that harness, in its old session's project and folder (its dedicated worktree or
  scratch folder, shared the way a fork shares it), as YOLO. Its running turn stops
  first; when it does not stop, the move is refused (tool failure, or 409) and the agent stays. A second move of
  the same agent while one runs is refused the same way. Its roster row, work list, wake-ups, PR watches and the pages
  it and its sub-agents wrote move to the new session in one transaction, pages with the session ids inside their JSON;
  their images move to the new session's page-image folder first, and an image that cannot move refuses the move, so
  deleting the old conversation keeps them. Deliveries queued for the old session (wake-ups, PR reports, messages) are
  sent to the new one (the PR monitor re-keys its in-memory watches on `SesoriToolHost.sessionMoves`); name, instructions,
  skills, duties and worktrees are agent-keyed and stay. The old session becomes a plain session: no YOLO, no
  auto-continuation, its harness process released. A given model is checked against the new harness before
  anything changes and stored on the new session; without one the harness default runs. The agent then gets the
  `harnessChanged` opening notice (read `get_brief`, go on with open work), kept until delivered like the others; the
  move answers without waiting for it, and a paused agent's waits for its resume. The notice carries the old
  conversation's transcript path and, when the old harness answers side questions (Claude Code, Codex), the summary
  its old session wrote as one (`docs/regression/side-questions.md`). Messages to Sesori wait from before its new
  session is stored until that move's notice is sent; an older move's notice, a failed or superseded move, frees
  none of them, and a dropped notice is sent again before they go. The
  same harness, an ineligible one, a missing model with no harness or account, or a model or effort the harness
  lacks are refused (tool failure, or 400; 404 for an unknown agent).
- The app's `POST /agents/:id/harness` also moves the orchestrator, the same way; `set_agent_model` never does.
  `SetAgentHarnessRequest.accountId` names an account on the new harness (null or absent: that harness's computer
  login, as older apps send and `set_agent_model` does without `account`); one the harness lacks answers 404 before
  anything stops or moves.
  An orchestrator move writes the profile's `orchestratorPluginId` and `orchestratorAccountId` (the account the new
  session actually got) in the transaction that stores the new session, so a recreated Sesori keeps them. It keeps
  the orchestrator role on the new session, gets no pending opening notice, and Sesori's move notice ("Sesori moved
  to a new conversation on X") goes straight to the new session with the summary and transcript path. Messages agents
  queued for Sesori go to the new session, and a message already on its way reaches exactly one session; the same
  holds for an agent that moves. Every move numbers the member's new session one higher (`sessionNumber` on
  `SesoriAgentSummary` and `GET /sesori`'s `orchestrator`, schema v57), so an app holding two reports keeps the newer
  session. Both moves' notices carry `SesoriNotice.harnessChanged{pluginId, harnessName, previousSessionId}`, which
  the app shows as the "Moved to X" card ([session turns](session-turns.md)); an agent's notice sent after a bridge
  restart or a resume has no detail and shows the plain Sesori Automation row.
- The app's `POST /agents/:id/account` (body `SetAgentAccountRequest`, null for the computer's own login, answering the
  agent's `Session`; `GET /agents` sends `supportsSetAccount`, false from an older bridge) puts an agent or the
  orchestrator on another account of its harness. It checks the account first (404 for an account its harness does
  not have, or an unknown or retired agent), then stops the running turn and releases the session's harness process
  (409 when the turn does not stop, the harness keeps the process, or a harness move or another switch runs), and
  writes the session's account; for the orchestrator also the profile's `orchestratorAccountId`, in the same
  transaction. The next turn starts on the new account: Claude spawns with its token,
  Codex resumes the thread on that account's app-server. The account it is on already changes nothing.
- `pause_self` stores the reason and time and tells the agent to end its turn; a second call keeps the first pause.
  `resume_agent` refuses an agent that is not paused, and one the user paused. `pause_agent` stores `sesori` as the
  pauser and stops the running turn with its sub-agents, and drops a "Continue." waiting on a quota reset; a pause never replaces another, a second pause retries the stop, and `pause_agent` says when the turn could not be stopped. Notices to a paused agent (pull request updates and the like) wait until it is resumed; `POST /agents/:id/pause` and `/resume` are the app's Pause
  and Resume (`user`, reason "Paused from the app"), idempotent, 404 for an unknown or retired agent, answering the
  agent. `get_brief` and `list_agents` name who paused. `GET /agents?profile=<id>` lists one profile's agents with
  their pause (time in UTC milliseconds, `pausedBy`; older bridges omit it and the app reads `self`) and `retiredAt` (UTC milliseconds, null while on the roster), and answers 400
  without a profile.
- `retire_agent` keeps the agent's roster row and session and stamps `retired_at`; only an agent row can carry it. At
  once: the marker and the duties' hand-back to the orchestrator (owner null) commit in one transaction, a running turn
  stops the way Stop does (sub-agents included), its harness process is let go, its auto-continuation is turned off,
  and its waiting opening notice is dropped. Its one-off duties are handed back with the rest. No bridge notice starts
  a turn in a retired agent's session. The reply names each handed-back duty with its id, in one line the items about
  the user's answers in the Inbox that moved to Sesori's list (the first three by name, then "and N more"), and each other open work item, which stays on the retired agent's list as history. From then on every tool reads the agent id as unknown
  (`message_agent`, work, duty, learning and `retire_agent` again), `list_agents` and `get_brief` leave it out, no
  outbox delivers to it, and its name is free for a new agent. The tool host reports its session as ended, so the PR
  monitor ends its watches silently at the next poll. Its history routes (`/agents/:id/work`, messages, skills) still
  answer, and its session stays hidden from session lists.
- `merge_agent` refuses an unknown or retired agent (either one) as unknown, the same agent twice, and a paused target.
  Otherwise it drops the source's waiting opening notice (so an agent `create_agent_from_session` made a moment
  earlier is merged, not introduced), replies at once that the merge started, and runs Send to session from the
  source's session into the target's in the background (see [Session sending](session-sending.md); the summary may
  take up to 15 minutes). Once the target accepted the handoff: the source is retired as `retire_agent` does, except
  that its duties go to the target; each open work item is added to the target's list with its open subtasks only,
  and the target hears of it as of any Sesori change; a work item the target's list refuses stays on the source's
  list. Sesori then gets a notice naming the moved duties, work and, in one line, the Inbox items that came to its own list (the first three by name, then "and N more"). A failed send leaves the source's conversation, work
  and duties (its opening notice stays dropped), and Sesori gets a notice with the reason (the send's user-facing
  reason, else its error code); any other failure is logged and Sesori is told to check both agents. A restart during
  the merge fails the send the same way. A target paused, retired or moved to another profile while the summary is
  written, or a source retired or moved meanwhile, gets no handoff prompt: the send fails as `targetRefused` with that
  reason, so nothing moves. Both agents are read again inside the transaction that retires the source: a source
  retired meanwhile, or either agent moved to another profile, stops the merge there (the target keeps the handoff,
  nothing else moves, and Sesori is told why); a target retired by then gets no duties, they go to Sesori, and the
  notice says so. A source paused meanwhile is still merged. A merged agent stays readable as any retired one.
- `move_agent` refuses an unknown or retired agent as unknown, an unknown or archived profile, the caller's own
  profile, and a name (case-insensitive) a member of the target already uses. Otherwise it moves nothing and files a
  page the bridge owns in the caller's inbox, tagged for the agent, with one required question "Move <agent> from
  <profile> to <profile>?" answered Approve or Reject; the move is stored on the page (`action_json`).
  `update_question_page`, `add_to_question_page` and `dismiss_question_page` refuse that page. Once the user decides,
  the bridge claims the decision (the page's `notified_at`) so it acts once, also when `resumePending` re-emits a
  decision a restart left unclaimed. Reject, or a whole-page reject, moves nothing. Approve checks everything again in
  one transaction with the move of the roster row and the agent's duties; a failed check moves nothing. Then its
  instructions file, its duties' state folders and the skills whose audience is only it move (a fresh id when the
  target has that id); it leaves every other skill's agent list. A file that fails to move stays, logged, and the
  notice names it. Sesori gets one notice with the outcome; after a move the target's Sesori and the agent (unless
  paused) get one too, the agent's asking it to call `get_brief`. Its session, work list, wake-ups, pull request
  watches and messages follow it unchanged, and a running turn is not stopped; pages and To-dos tagged for it stay.
- `create_agent` sends the new agent an opening notice that starts its first turn: who it is, to call `get_brief`, and
  to wait for Sesori's first message.
- `list_outside_sessions` reads the catalog the 1.x all-sessions list reads (`SessionRepository.getSessionPage`, active
  roots of visible projects, newest first) and leaves out every profile's orchestrator and agent sessions; `harness`,
  `folder` and `limit` are applied after that, paging by 500 until `limit` match or the catalog ends. An unknown
  harness id is refused. `folder` matches its catalog project, resolved the way opening a folder does without opening
  it, or a session's own folder exactly, so a worktree folder the list shows finds that session; a relative one is
  refused. Running is the Running filter's rule. `rescan: true` first rescans every harness that can import
  (`rescanAll`; a harness already importing is scanned again once that import ends) and waits up to
  30 s; a rescan still going is named at the top of the result and keeps running. An agent is refused.
- A handover can't be undone: retiring the agent doesn't return the session to `list_outside_sessions`. So the tool's
  description and the orchestrator's playbook have Sesori tell the user in one or two sentences, before the call, that
  the session becomes an agent's, that the agent works without asking for each action, that this can't be undone yet and
  how to go on with it in a terminal. It calls the tool only after a clear yes to that; an earlier request, even for an
  agent from that session, isn't one. A user who only wants to go on by hand gets the terminal way and no handover:
  `claude --resume` in the folder for Claude Code. For other harnesses Sesori says it doesn't know whether the session
  opens in a terminal.
- `create_agent_from_session` makes the named session the new agent's one conversation: it checks name, label, role
  and the session's harness as `create_agent` does, refuses an unknown session, a subagent session, an archived one and
  one already any profile's orchestrator's or agent's. Then, on the session's own lane (which archive and delete also
  take, and which re-check that the session is not Sesori's), it checks the session again and, in one transaction,
  adds the roster row, sets the YOLO override and saves the role as instructions; only after the commit does the
  session count as Sesori's. The override goes out to every client as an approval-override update, and pending
  approvals are approved. A second hand-over of the same session waits for the lane and is refused. The opening notice
  (the user started the conversation outside Sesori, it keeps it as context, call `get_brief`) is queued for after the
  session's current turn, so the call returns at once even while the session works or waits for the user.
- Right before the takeover notice is sent, on the session's lane, the bridge asks the plugin to release the session's
  idle process (`BridgePlugin.releaseSession`, answering `released`, `notHeld` or `kept`). Claude Code and Pi end the
  resident process and Codex unsubscribes the thread, so the notice's turn starts a fresh one that lists the agent
  tools. The ACP harnesses (Oh My Pi, Grok, GitHub Copilot, Antigravity, Cursor) keep their one shared agent process and the session stays
  resident in it, so history reads, Stop and delete still reach it there: the release `session/load`s the session
  again on the same process with a freshly minted token before it answers, so the agent reconnects the session's
  servers and lists the tools anew, and the notice's turn runs on them. The new token is what triggers it: on a
  same-config load Oh My Pi reuses its on-disk tool cache and Grok keeps the old server. GitHub Copilot refuses to load
  a session it already holds (-32602 "already loaded"), so on exactly that refusal, on an agent that advertises
  `session/close`, the plugin closes the session and loads it once more with the same fresh token; a load that fails
  after the close leaves the session non-resident, so its next turn loads it again. The reload is
  chained on the session's turns, so no prompt is in flight for a Stop to reach and a live-process history read (Oh
  My Pi) waits for it; the other ACP agents read history on the short-lived history process. The old token stays
  valid, bound to the same session, until the bridge stops. The token is minted once per owed reload and reused by
  every retry until a load carries it. A reload that fails for now, or still runs after a minute, answers `kept`, so
  the notice waits and tries again. A turn sent while the reload is owed (a user turn, or the notice the bridge sends
  anyway once it stops waiting) loads again first and, if that fails, runs on the old tools with a warning in the log
  rather than fail, so the notice is never lost. An agent that rejects `session/load` outright answers `notHeld` and
  runs turns as before. A session deleted while its reload runs, between the close and the second load included, is
  closed on the agent again and not marked resident; a release queued behind a reload that outlived its one-minute wait
  loads nothing once the session is deleted. A result arriving after the delete is never captured into the model or variant caches, and a deleted session holds
  nothing to release. The close fallback drops the session's residency before it closes, and handles an "already
  loaded" refusal whether or not the session still counts as resident, so a
  close that fails leaves the next try to load it again, closing it once more if the agent still holds it. A session with a turn running or queued, an autonomous turn, a question waiting for an answer, or a
  sub-agent still working answers `kept`; a harness that takes no Sesori server (DeepSeek before adapter 0.3.0,
  Hermes), an agent that can neither load nor resume a session, and a session the process never activated answer
  `notHeld`.
  OpenCode v2 lists Sesori's tools per folder on an unbound grant, which carries the agent tools when Sesori already
  had a profile as it was minted, and checks each call against its root session's own grant. So it answers `notHeld`
  unless the folder's socket was opened before the first profile existed (the upgrade path: a 1.x bridge with folders
  open sets Sesori up), or OpenCode's listing on it got no list holding the agent tools (`get_brief`) from the bridge (a failed request, a JSON-RPC error, or a list without them). While that socket relays a Sesori
  tool call, or any session of its folder has a turn running (on OpenCode's active list, or a prompt the bridge saw it accept
  that the list does not show yet, or that check not answering within the attach wait), it answers `kept`, since
  closing the socket would drop their calls. A tool call reaching the old socket once the swap starts is refused unrun,
  so it cannot act with its reply lost; the idle sweep also keeps a socket with a call in flight. Otherwise it closes that socket and
  opens one on a fresh grant, after letting any connect in flight settle for up to the attach wait; activity during
  the swap waits for the new socket, so the folder never holds two. A folder whose socket failed connects again at
  once instead of after its backoff. Either way it answers `released` once the bridge has answered OpenCode's listing with the agent
  tools on a socket with the agent tools, and `kept` while that has not happened within the attach wait, or the session
  lookup fails; each later try picks up from the folder's state, so the notice keeps waiting until a listing
  succeeds. A session OpenCode no longer has answers `notHeld`. The session's own call grant, cached per root session,
  is dropped when it was minted before the first profile, since a bound grant keeps only the groups it was minted
  with; its next tool call mints and binds a fresh one. v1 takes no Sesori tools. A process that holds work (a turn, an abort, a ScheduleWakeup, a queued prompt, a background terminal), a
  refused Codex unsubscribe and a Codex before 0.140 (no background-terminal list) answer `kept`: the notice then
  waits and tries the release again at each of the session's idles. After 5 tries or 10 minutes, counted over every
  try of a dropped and retried delivery, it goes out anyway with a warning in the log, and the bridge releases the
  process at the first later turn end, or quiet minute, where it holds no work.
- The roster row records the notice still owed (`pending_opening_notice`: `started` or `takenOver`, schema v41; a
  check keeps it null for an orchestrator) and clears it once the notice is sent. Startup sends a notice a restart cut
  off, `resume_agent` sends one a pause held back, and a dropped send is tried again up to 4 times (5 tries in all)
  with a doubling wait (from 2 s) while the row still owes it, as is clearing the row when recording a sent notice
  failed; delivery is at least once. The same holds for `create_agent`'s notice. While an agent's notice is owed,
  Sesori's messages to it wait, and they go out right after the notice.
- Deleting a session or a profile removes its roster rows, and the role cache then drops those sessions.
- A taken-over session keeps its harness, folder, model and transcript, and no new session is created. It then no
  longer appears in `list_outside_sessions`.
- `message_agent` is the orchestrator's only and reaches only its own profile's agents; `message_sesori` is an agent's
  only. Both refuse text over 16,000 characters or holding a notice marker (`[SESORI NOTICE]`, `[FOR THE AGENT]`,
  `[END SESORI NOTICE]`), which could hide part of it from the user. A message is stored first (per agent, both
  directions together, the newest 200 sent plus every one still waiting, in the `messages` tool records keyed on the
  agent's session) and then delivered as one notice per conversation and direction carrying every unsent message,
  oldest first. A busy recipient gets it mid-turn where the harness steers, otherwise after the turn.
- A message the harness took into a running turn counts as sent only once the harness confirms the agent read it. Until
  then later notices of that session wait behind it, for one minute at most; the bridge then logs the missing
  confirmation and lets them go ahead. The unconfirmed one is not sent again while the bridge runs, unless the harness
  reports it dropped or failed, and then it goes ahead of every notice still waiting; a bridge restart sends it again.
  One that failed (Claude Code, Pi or an ACP harness ended or could not start before the agent read it) goes out again
  once a turn of the agent ends well, and once for each notice that joins the line behind it, never on a timer. So
  after a repair, one message from Sesori releases everything that waits, each once and in the line's order; waiting messages
  share one notice, so the new one goes out with the first.
  A later notice about work-list changes, answers, To-do questions or adopted duties leaves out what the unconfirmed
  one carries. An agent's opening notice holds the others back the same way, for the same minute.
  Known limit: with two notices about the same list unconfirmed, a third change waiting and then a Stop or failure that
  drops both, the third change goes out with the first notice, before the second.
- A notice kept nowhere else reaches its session even when the harness can't take it: signed out, turned off, stopping or
  crashed. These are the answer to a `send_page` page or its dismissal, how a secret run or save ended, the reminder to
  ask through Sesori, the user's answer to a scheduled-task or wake-up command approval, a merged side chat, a merge or a
  profile move of agents, a duty that lost its secret, a duty script the user denied its secret or that keeps failing, and an agent out of usage
  or failing (below).
  The bridge stores each before the user's answer is confirmed (`kept_notices` rows of `sesori_tool_session_records` in
  its owner-only `sesori.db`), sends them per conversation in the order they came, whatever the clock says, once the
  harness is ready, after a bridge restart too, and deletes each once its agent has it. A page whose notice can't be
  stored stays open, and its submit fails so that the user can send it again. Kept notices follow an agent to another
  harness and go with a deleted session or a retired agent; an archived session's go unsent at the next try. Removing a
  secret takes the results of its runs that still wait. A stored result holds the masked text only, also when the secret
  is removed while its command runs. One that can't be read is deleted and reported by its kind and error type, never its
  text.
- A harness that stops wakes every notice that waits for a turn there, as the end of that turn may never be reported.
- `message_agent` with `work_item` checks the text with its closing line first, then adds the item to the agent's list
  (the `add_work_item` limits and refusal texts; the agent gets no separate work-change notice), then stores the message
  ending "Added to your work list: “<name>” (id: …)". A refused text or item stores neither. The result adds "Added
  “<name>” (id: …) to <agent>'s work list."; the app's line previews only Sesori's text. Nested argument errors name
  their place (`work_item.<field>`).
- A paused agent takes no new messages: `message_agent` is refused and names who paused it (the user: only they can
  resume it; Sesori or the agent itself: resume it first). Notices queued before the pause still go out on resume. Messages to the orchestrator wait while its profile has none; the startup pass runs after orchestrator recovery
  (below), so a recovered orchestrator gets them.
- Delivery is at least once: a message is marked sent only after its notice is sent, so a dropped delivery is picked
  up by the next one and by the bridge's startup pass, which delivers every unsent message. A crash between the send
  and the mark may send it once more.
- Notices about something that failed show in red (`failure`) only when Sesori or the user has to act: a failed last
  turn, a refused sign-in, a used-up allowance after which the agent doesn't go on by itself, an unreachable agent whose
  harness somebody has to fix or start again, a message that may be lost, a merge or move of an agent that failed, a
  server setup that no longer fits, a command with a secret that failed or saved nothing, and a PR watch that ended as
  its PR can't be found. Their first line says what is wrong and a second paragraph what that means. The same words stay
  on the plain card when it heals by itself: an agent that goes on after its reset, one whose harness only has an old
  process running or hasn't confirmed a message yet, and GitHub being unreachable.
- When nothing reached an agent for 10 minutes since its harness refused a notice, or took one without confirming it,
  its orchestrator gets one plain notice, "Sesori can't reach <agent>.", or "<agent> hasn't answered yet." when the
  harness runs but hasn't confirmed. It names what waits by id and kind (a message
  from Sesori, a work item its duty added or the change to it, a PR report or a stored notice with its number), never a message's text.
  Messages, work-list changes and duty items are read when the notice goes out, so one completed, deleted or sent
  meanwhile is not named. A PR report queued behind a failed notice is not named. When the harness can't start (signed
  out, not installed, outdated, turned off, failed, or an old process still running) it gives that reason and says not
  to resend. After a failed start it also asks for one short message once the cause is fixed: that harness stays ready,
  so only the next message tries it again, and carries the waiting ones. Otherwise it says the notice is not confirmed and to check on the agent before sending again. A notice
  that only waits for a turn does not count, and an unconfirmed one is told only once the agent's turn is over.
  Nothing is told about a paused, retired or moved agent, or when the orchestrator itself is blocked. That Sesori was
  told is kept on the roster row (`unreachable_told_at`, schema v61) until a notice reaches the agent, a turn of
  it ends well after a failure, or it moves. A restart does not tell it again while anything it was told about still
  waits; once all of that is done or deleted, the next outage is told; the 10 minutes are in memory and start over. A told notice that is dropped is
  tried again 10 minutes later. Each agent gets its own notice, also when one harness blocks several.
- When nobody knows whether an agent got a stored notice, such as the answer to a page or a secret run's result, its
  orchestrator gets one at once per lost notice, also while the agent's turn still runs: "<agent> may not have received
  a message". It quotes the line the user
  saw, never the rest, which can hold what a command with a secret printed, and asks Sesori to check with the agent. The
  same goes for Sesori's own chat ("Sesori may not have received a message") and, once, for notices on their way when the
  bridge was killed. Losing this notice tells nothing more. Known limits:
  - It isn't stored itself. The lost notice stays stored until this one surely reached Sesori. When it was refused, met
    an inactive session or may be lost itself, each next bridge start tells it once more, in the session Sesori has by
    then. So Sesori can hear of one loss twice, also after a crash right after the send. Without a Sesori, or once the
    agent is retired, the lost notice is just deleted.
  - In Sesori's own chat it waits for the end of the turn that lost the notice.
  - The 10-minute note leaves out what surely reached Sesori this way, but can name it too when it went out first.
  - For a page with several questions the line says how many were answered, not the answers.
- When an agent's turn fails because its harness is not signed in, its orchestrator gets one notice, "<agent>'s
  sign-in or API key was refused", asking it to tell the user. On Claude Code's own login it comes only once a check
  confirms the refusal, and says that the agent is told to continue by itself, see
  [session history and recovery](session-history-and-recovery.md#a-refused-turn-goes-on). For Codex, Muse Code and an
  added account it comes right away and asks Sesori to message the agent once that is fixed: nothing continues it.
  Another one comes only after a turn without that failure, after an unsent notice, or after a bridge restart.
  A paused or retired agent's failure tells nothing, checked right before the send; the first one after its resume does.
  Only Claude Code (`authentication_failed`, added accounts included), Codex (`unauthorized` or HTTP 401, not while it
  retries) and Muse Code (`auth_required`) say so explicitly; other harnesses' failed turns tell nothing. Known limits:
  when the refused sign-in also stops the harness Sesori itself runs on, the notice is dropped; on Muse Code, a second
  failure right after exactly one good turn is not told.
- When an agent's allowance is used up, or its last turn failed another way, its orchestrator gets one notice: which
  agent, on which login, until when ("20:20" today, "Sat 02:00" on another day, the date too from a week on) and what
  goes on by itself. One more says "<agent> works again" after a turn that ended well.
  - A failure is judged one minute after its last error or the turn's end: an agent that works again by then, or whose
    harness still retries, is not told about. Neither is a turn the user stopped, a missing sign-in (above), a paused or
    retired agent, or an allowance whose reset has passed by then. A good turn is judged the same way; only a failure
    after it takes the "works again" back. A stopped turn leaves what the turn before it is still to be told.
  - Each agent is judged and told by itself, so five agents on one used-up account give five notices.
  - One on a used-up allowance also offers `set_agent_model` to go on sooner, naming only what is there: another model
    when just one is used up, another login of the harness, another harness that can start. With none of them it offers
    nothing. Any number of failed turns in a row is one outage, until a turn ends well; a reset that a
    later one names is stored without a new notice.
  - Moving the agent to another account or harness ends its outage without a word: `list_agents` and `message_agent`
    no longer show it, and no "works again" follows for the old login, also when the agent comes back to it.
    Removing an account ends the outage of every session on it the same way, for good; other sessions keep theirs.
  - When Claude Code names one model's limit ("You've hit your Opus limit"), only that model is used up: Sesori reads
    "SEO is out of Opus usage until 20:20" and that other models still work, and `list_agents`, `message_agent` and the
    phone push name the model too. It counts only while the agent's picked model is of that family: on
    another model nothing of it is told or shown, and the next good turn there ends it without a word. A picked model of
    no known family, such as a custom name, counts too, with one warning in the log per name. A limit that names
    neither a known model nor a known window counts as the whole login's, with a warning in the log that names it and
    leaves out the rest of the message. The whole login running out later is a new outage.
  - The outage is one `agent_outages` session record, so a restart does not tell it again. A failure after the told
    reset or on another login, or a used-up allowance after a plain failure, is a new outage. The notices are kept
    notices, so one that Sesori's harness can't take now goes out once it can, after a restart too, and in order: it can
    then tell of an outage that is over, followed by the "works again". Until that minute is over the outage is only in
    memory, and `list_agents` doesn't show it. A bridge that ends within it tells nothing; the next
    failed turn does, or the next good one for a lost "works again".
  - Only Claude Code, Pi and Codex say that an allowance is used up, Codex without the reset time; a failed turn on any
    other harness is told as failed. Logs name no account and no message; a database error is
    logged without its values.
  - `list_agents` shows each agent's login and its outage. `message_agent` to an agent out of usage says that the
    message waits and goes out by itself, from the failed turn on. Both go by the reset time once it passed.
- While an agent, or Sesori itself, is out of usage, every notice, duty and message from Sesori or an agent waits from
  the failed turn on. What the user types in the chat is never held.
  - They go out in the order they came one minute after the reset. That is before a "Continue." would, so the turn they
    start is the only one. After a switch to another account, or to a model the limit doesn't cover, they go out within
    a minute. After a move to another harness, the new conversation gets what is stored; nothing starts a turn in the
    old one.
  - Messages to one agent go out together, in the place of the first: before a duty or notice that came between them.
    Work-list changes and answers are bundled the same way.
  - With no known reset, one waiting notice goes out every 30 minutes as a try, and the rest within about two minutes of
    a turn that ended well. A bridge restart begins a new 30 minutes.
  - A notice that waited in the very turn that ran out, and that the harness surely never gave to its agent, waits the
    same way and goes out again.
  - After a plain error nothing is held, nor for an agent on a model the limit doesn't cover.
  - Stored notices, messages, work-list changes and answers survive a bridge restart and go out once each; between these
    kinds the order can then differ. Known limits: a "learned a skill" or "added MCP server" notice is kept nowhere, so
    a restart loses it, and so is a duty's own notice, whose item stays on the work list. An outage of less than a
    minute is not stored, so after a restart within it the first notice finds it out again.
  - When Sesori itself is out of usage, the user's phone gets one push, "Sesori: out of usage until 20:20", per outage,
    with no To-do. An agent's outage never goes to the phone. A push that failed to send is tried after the next failed
    turn.
- When the harness of Sesori or an agent never connected to Sesori's tools, its chat says so, whatever the reason: "Sesori's
  tools aren't connected in this chat. …". For an agent, Sesori is told first, in a kept notice ("Sesori's tools aren't
  connected for Juniper."); for Sesori's own chat only that chat is. The bridge log names the harness and the session.
  - No false alarm matters more than catching every case. The check runs a minute after a turn ended with a reply, and only
    for a harness with `connectsSesoriToolsAtStart` (Claude Code, Codex, Pi, Copilot, Oh My Pi, DeepSeek, Muse and
    Antigravity, whose first request was measured at most five seconds after the start). Any request with one of the
    session's tokens since the bridge started, whatever its method, rules the line out for good; so does a newest launch
    younger than a minute, until the next turn. A turn that failed or was stopped is not checked.
  - The line is a session notice, so it stays in the chat and takes one short turn. Each session gets it at most once per
    bridge start. Before it is sent the check runs again, so a late connection drops the agent's line, but Sesori may
    have been told already.
  - Other sessions, Cursor, Grok, Hermes and OpenCode never get the line. Neither does a session whose tools fail only
    after its harness connected once.
- The startup pass covers opening notices, messages, work-list changes, inbox answers, To-do questions and adopted
  duties. It runs again each time a harness becomes ready after the start: signed in, installed, updated or turned on.
  So what a harness that could not start refused goes out by itself, once, also when the harness changes state several
  times. An idle stop and a restart leave a harness ready and trigger nothing. A sign-in done outside Sesori counts
  only once the harness's setup is checked again (Check setup, a restart from Sesori, or the next bridge start).
- Every orchestrator and agent keeps a work list, separate from the user's To-dos, in the `work` tool records keyed on
  its session, so the list goes with the session. A list keeps every open item and its newest 50 completed ones. Each
  `work` tool works on the caller's own list, or with `agent_id` on another member's: only the orchestrator may name
  one, and only an agent of its own profile; another profile's agent reads as unknown, and an item or subtask id the
  list does not have is refused. A name over 200 characters, a summary over 2,000, details over 16,000, a note over
  4,000 or a subtask over 500 are refused, as is a name or subtask holding a notice marker. Completing a completed item
  or subtask keeps its first completion. Edits made at once to one item, by the agent and Sesori or by parallel tool
  calls, keep each other's; an edit and the change stored for its notice are saved together.
- An item is open, blocked or completed. A block has a reason and either waits on Sesori or on links that must all
  resolve: another member's or the same list's item (resolves when it is completed or deleted, in the same
  transaction, also after either side moved profile), a To-do (done or can't do), a question page (answered or
  rejected) or a time (resolved by the 30-second check-in timer pass once it passed). A completed item cannot be
  blocked; a link to an unknown or already completed item, an unparsable time or one in the past is refused, and so
  is an already settled To-do or page, with how it settled. An agent's item may link only a To-do or page filed for
  that agent; Sesori's items may link any in the profile. A withdrawal or a refine request resolves nothing, and the
  `dismiss_question_page` / `withdraw_todo` result names the items still waiting. A `pull_request` link needs a
  `watch_pr` watch from a session of the item owner's profile (Sesori's included) and resolves when the PR monitor
  sees its current head approved (by every required reviewer the settings name, else by anyone), merged or closed,
  once per head (again after a withdrawn approval is given back), matched case-insensitively; a PR nobody in the
  profile watches, or one already merged or closed, is refused with how it settled. An already approved PR is refused
  only when nothing else is waited on: beside another wait it counts as resolved and still holds that PR back. Completing a blocked item drops its block; a merge carries a blocked item
  over with its block. When every link resolved the item opens and its owner, the orchestrator included, is told with
  each link's outcome in its own line, not as an edit ("Unblocked: “<item>” — <waits and how each ended>", without ids
  or exact times, because the user reads it on the card; the guidance names the item ids); a
  link resolved as `rejected` or `cantDo` keeps the block on Sesori and still tells the owner ("Still blocked: …;
  Sesori decides"). A repeated event changes nothing. `list_work` shows a blocked
  item's line as `blocked; <reason> (<waits>)`, after its subtask progress when it has subtasks, as one bounded line:
  line breaks folded, the reason cut at 160 and the waits at 300 characters; `get_work_item` shows them in full, with
  each settled page wait's stored answers (one line per question with the chosen options or text, then the note) or
  rejection note under it, read from pages of the owner's profile only. The
  app gets each item's state with its links, their outcomes and whether the block waits on Sesori, and shows blocked
  items in their own section of an agent's Work tab ([Sesori agents and calendar](sesori-agents-and-calendar.md)).
- An answered, rejected or done page or To-do, or one sent back to refine, is an item on its owner's list until the owner completes it
  ([Answers and outcomes](sesori-questions-and-todos.md#answers-and-outcomes-reaching-sesori)). When that agent
  retires, is merged or moves to another profile, the item goes to its old profile's Sesori in the same transaction,
  and Sesori is told it took it over; a merge copies only the other items. Items that wait on it keep waiting.
- Each change the orchestrator makes to an agent's list is stored for the agent and told in a `workChanged` notice
  ("Sesori changed <agent>'s work list:" over each run of edits, one line per change, with each ended wait as its own
  line between them) that steers into a busy turn where the harness steers, otherwise after the turn; one notice
  carries every change not yet told, oldest first, and they are forgotten
  only after the send, so a dropped notice is picked up by the next one and by the startup pass. A member's changes to
  its own list tell no one. While an agent is paused its list still changes but it is told nothing: the tool says the
  agent hears once resumed, and `resume_agent` sends one notice with every change made meanwhile.
- `GET /agents/:id/work` lists the work list of one agent or orchestrator: open items oldest first, then completed
  ones most recently completed first, each with subtasks and times in UTC milliseconds; an unknown id answers 404.
- A duty is a profile's recurring or one-off work: a schedule (the scheduled-task kinds, in an IANA time zone), an owner (one
  of the profile's agents, or Sesori when none is set or the owner is deleted or retired; `merge_agent` hands them to
  the agent merged into, and `move_agent` takes them to the agent's new profile) and a work template (item name,
  summary, details, subtasks). The bridge's 30-second timer runs the 1.x task pass, then the duty pass; a failure in
  one never skips the other. Each due duty fires once however many times were missed: in one transaction its next
  time moves past now and one item from the template joins its owner's work list, so an edit lands wholly before or
  after a fire; then one `dutyFired` notice ("Duty “X” added “Y” (N subtasks) to the work list.") goes to the owner
  right away, with derived timing: into its running turn when the harness steers, otherwise once the turn ends (and
  after the turn in a scheduled run's session). The pass does not wait for that notice, and a pass that starts during
  shutdown fires no duty. A once duty fires once and deletes itself in the same transaction; its item stays, and its
  notice drops the "put it in the duty" line. At start, once duties left enabled with no next fire by older bridges
  are deleted, each only while it is still such a one-off when the delete runs. A once duty an agent owns that comes
  due in quiet hours stays due and fires on the first pass after they end; Sesori's once duties and recurring duties
  are not held. A disabled duty never fires. A duty due while its profile has no orchestrator to take the work stays due
  until one is back. While the owner is paused the item still lands but no notice is sent: the addition is stored,
  and `resume_agent` names it in its `workChanged` notice. The same holds when the owner's harness refuses the notice,
  as when it is signed out, not installed or fails to start: the addition is stored, survives a restart, and goes out
  once in a `workChanged` notice when the harness becomes ready, or after the next message or duty notice that goes
  through, since nothing signals that a failed start works again. Several refused fires make one notice, and a script
  duty's repeated output to one item one line. An item a duty added that is completed or deleted meanwhile is no longer
  told; when Sesori did it, the agent hears only that. A schedule or time zone change counts the next fire from
  the change; an owner change sends the next fire's item to the new owner.
- Setup moves the 1.x scheduled tasks into duties: in one transaction, every task with runs left becomes a duty of the
  profile setup passed (or, when it is archived, the next one that isn't, picked inside the transaction) and marked `needsReassignment`, and the task is deleted, so a v1.16 app can no longer
  resume it. The duty keeps the task's name (trimmed, cut to the duty limit, notice brackets softened), schedule, time
  zone, on or off and next due time (one the task would have recorded as missed starts at its next future time); its item carries the name, a summary of where and how the task ran (folder,
  harness, model, new or continuing session) and, for the prompt kinds the bridge knows, the prompt as written (a slash
  command as `/name arguments`). A task's command becomes the template's command, pinned to the folder it ran in (a
  same-session task's live session checkout, otherwise the project folder): each fire runs it first through the
  scheduled-command runner, then appends its result to the item's details (cut to the work list's limit), and the notice
  to the owner never holds up the duty's next command or shutdown. The fire is claimed before its command runs (a
  recurring duty moves to its next time, a one-off is deleted), so later passes never start it twice and a crash or
  restart while the command runs loses that fire instead of running the command again: a recurring duty fires next at
  its following time, and a one-off is gone. A duty's work runs without asking,
  so a task from before setup that asked before acting is adopted off, while one a v1.16 app made after setup is
  adopted on and listed apart in the notice, marked when it asked before acting; one whose project is gone loses its command and is adopted off too.
  The summary says why. The notice's line in the chat counts the running tasks this
  switched off, and has Sesori name each in its next reply and ask whether it may
  run without asking; it turns one on only once the user agrees. A task whose
  duty cannot be made is logged and stays a running scheduled task while the others are adopted; a failed adoption
  leaves every task a running scheduled task and setup goes on; every start adopts again, and so does every change to
  the tasks, so a task a v1.16 app makes after setup becomes a duty as soon as it is stored. A second adoption finds
  nothing left. A task is deleted only in the savepoint that makes its own duty; nothing else counts as adopted, so a
  paused task sharing its instant, schedule, prompt or command with any other duty still gets its own, and a task an
  earlier build adopted and only turned off is adopted again, off: a duplicate rather than a loss. A task whose
  savepoint failed stays a task, so a retry adopts it. Until a profile exists the tasks keep running as 1.x tasks. After the brief, and again at every start,
  Sesori gets one after-turn `reassignDuties{dutyIds}` notice per profile with an orchestrator, listing every duty still
  marked and asking it to give each to the right agent; the marks clear only once it is sent, so a drop, a crash before
  the stamp, or a missing orchestrator sends it at a later start. Retries go to the first profile that is not archived; a
  later profile adopts nothing at its own setup.
- A script duty runs its `script`, a shell command line, every `every_minutes` minutes instead of on a schedule. The
  timer pass runs it after the duty pass and never waits for it: taking a run moves the duty's next time on by its
  interval, and a run still going when the next is due skips that one, so one duty's script never runs twice at once.
  It runs in the owner's session folder (Sesori's scratch folder for Sesori) with a 60-second limit and
  `SESORI_DUTY_STATE_DIR` (`~/.sesori/profiles/<profileId>/duties/<dutyId>`, owner-only, created before each run)
  and `SESORI_DUTY_ID` added to the bridge's environment; its output files are deleted once it ends. Exit 0 with
  output fires the duty: a section "Its script printed (<YYYY-MM-DD HH:MM> UTC):" with the first 4 KB of stdout (its last lines when it printed over 16 KB) ends the item's details, and the
  usual `dutyFired` notice follows. Each item records the duty that added it. While the item a script duty added is
  not completed (open or blocked) and still on its current owner's list, the next fire adds its section to the end of
  that item's details instead of adding another item, and the owner's after-turn notice is a `dutyOutputAdded{dutyName,
  itemName}` notice ("Duty “<name>” ran · Added new output to “<item>”.", a card "Duty “<name>” ran" / "Added new output to
  “<item>”." in the app; an older app shows the summary line), and a paused owner's resume notice says the same. Past the 16,000-character details limit the
  oldest whole sections go: the item's own text (what precedes its first output, kept as its owner edited it) stays first, then "(Older output was trimmed.)", then the newest
  sections that fit. The item records when output was last added and when `get_work_item` by its owner last showed it after that (Sesori reading an agent's item does not count); the owner's `complete_work_item` refuses while added output is unread (Sesori completing an agent's item is its own decision and is not refused), so output that lands between a read and the completion is never closed unseen. Items no duty added output to (hand-made items, a duty item's first fire) complete as before. Once the item is completed, the next fire adds a new item. Items added by hand, and items a duty
  added before items recorded their duty, never take output. Scheduled duties still add one item per fire. Exit 0 with blank output is a quiet run. Any other ending (exit code, timeout,
  could not start) counts a failure; the third in a row sends Sesori one after-turn `dutyScriptFailing{dutyId,
  lastLines}` notice (how it ended, then up to 10 last lines of stderr, or stdout when stderr is empty, notice
  brackets softened), and the next comes only after a run that exits 0. The counts restart with the bridge, and a
  shutdown stops a running script without firing or counting it. A run that exits non-zero or times out while the
  computer is offline (a DNS lookup made only after the failure finds no network) neither counts nor notifies; once a
  later timer pass finds the computer online, the duty is due at once, so its script runs once however many runs it
  missed. Script runs are not check-ins and never count
  against the check-in cap. Writing a script (create, or an update that gives `script` or `every_minutes`) needs
  the caller's session to approve everything, or `create_duty`/`update_duty` refuse it; each run first checks
  that the owner's session still approves everything, and a run it stops counts as a failure ("Could not start:
  its owner's session no longer approves everything"), so Sesori hears of it.
- A script duty can run with a saved secret: `create_duty` and `update_duty` take an optional `secret_id`, refused on
  a scheduled duty, for a secret the owner's session did not receive, for a session-only (ephemeral) secret ("kept
  only until the bridge restarts"), while the secret store is locked, and for a script holding control, bidi or
  zero-width characters (the `run_with_secret` refusal; checked on create, and on an edit of the script or secret). Only the id is stored (`sesori_duties`
  columns `secret_id`, `secret_todo_id`, `secret_denied`, schema 58). `update_duty` with `secret_id: "none"` takes it
  away; turning the duty into a scheduled one drops it; a change of owner checks it again: `update_duty` refuses an owner whose session did not receive it, and a
  retirement or merge that hands the duty to such an owner clears its secret and tells the new owner after its turn
  ("Duty “<name>” needs a new secret."). `list_duties` shows
  "runs with secret <id>". After the approve-everything check, each run checks the secret: removed fails the run as
  "Could not start: the secret is gone…", a locked store as "…the secret store is locked…", both counting toward
  the failure notice. So does an owner whose current session is not among the secret's receivers: "Could not start:
  “<name>” can't use the secret “<secret>” since <agent>'s session never received it; ask Sesori to share the secret
  with it again"; the duty keeps its secret. A harness change keeps the grant: the secrets the agent received,
  persistent and session-only, follow it to its new session, so its duties keep running and plain `run_with_secret`
  works there with no re-share; the old session loses them. Its `run_with_secret` runs still waiting for approval,
  saving an Always allow or running send their result notice to the new session, in the folder and with the command
  the user approved. When the user always allows the secret, the script runs with `SESORI_SECRET` (a key) or
  `SESORI_USERNAME`/`SESORI_PASSWORD` (a login) added to its `SESORI_DUTY_*` environment and the secret is marked
  used. Otherwise the run does not run: it files one secret-run approval To-do (the same request and push as
  `run_with_secret`; title "Duty “<name>”, runs every <interval>: run its script with “<secret>”", the details naming
  the duty and its interval too). While it is open, due runs are skipped quietly: no second To-do, no failure; allowing
  the secret in Settings › Secrets closes the To-do and runs the script right away, and once another agent's request got it
  always allowed, the next due run withdraws the To-do and runs.
  Approve runs that one run now with the secret, and the next due run asks again; Always allow, or a time, is saved
  first, then it runs, and later runs go straight through until the time is up; a run covered by the answer to another
  request of its owner asks anew if the permission ended before its turn; Deny tells the owner's session once ("The user denied
  duty “<name>” a run with its secret.") and no run asks or runs until `update_duty` changes its script or secret,
  even once the secret is always allowed. An edit of the script, secret or owner (by `update_duty`, or a retirement or merge handing the duty on), deleting the duty, or such a change while the To-do is still being filed withdraws its
  waiting To-do. The script's output is redacted as it streams, before its output files, the fired output or the failure notice's
  last lines get it (a value split across chunks or in an unterminated last line included; a killed run's output also loses the end a
  value could start in): the secret shows as
  `[secret hidden]` and is never written to disk, logged or stored. The user removing the secret withdraws a waiting To-do, and the duty stops waiting. A restart
  withdraws a duty's waiting To-do quietly before the `run_with_secret` ones; the duty asks again when next due.
- `GET /calendar?profile=<id>` lists the profile's duties, oldest first and including those turned off, with owner
  (null for Sesori), cadence, the item name, on or off and next fire; and every fire from now until 14 days from now,
  soonest first, as `{dutyId, at}` in UTC milliseconds. A script duty's cadence is `script{everyMinutes}` and it
  lists no fires, as they depend on its script. An overdue duty lists its due time once, before `from`, and its
  later fires count from now, as the timer fires it once. A missing profile answers 400; an unknown one lists nothing.
  An app reads a cadence kind from a newer bridge as `unknown`.
- Check-ins follow the global `checkIns` setting on `/settings`: `cadenceMinutes` (15 to 1440, default 120),
  optional `quietHours` as local minutes of the day that may cross midnight (default 20:00 to 08:00) and
  `dailyCheckInCap` (0 to 1000, default 24), plus `autoContinueAfterQuota` (default on; see
  [quota auto continuation](quota-auto-continuation.md)). A PATCH out of bounds answers 400; a stored block out of bounds or
  malformed reads back as the defaults. Every 30 seconds the bridge sends a `checkIn` notice after the turn to the
  orchestrator of each profile that is not archived, one cadence after it first saw the profile and one cadence
  after its last check-in, with at most one waiting per profile. The notice carries a digest of what the work loop
  can't move, read from the stored lists right before the send, at most 15 lines plus "and N more", in this order:
  every item about the user's answer in the inbox not settled for 6 hours, Sesori's own and blocked ones included;
  agents (not paused) with open, unblocked items whose list has not changed for 6 hours; every agent block that
  waits on Sesori ("Sesori decides", or a rejected page or can't-do To-do); agent blocks whose waits have not moved
  (set or a link resolved) for 24 hours; then the orchestrator's own blocks in the same two groups. A block that
  waits on Sesori is listed once, in that group, even when it is also stale, and each block line shows the same cut
  reason and waits as `list_work`. It asks Sesori
  to open lists only for what the digest names; an empty digest says all work lists are moving and to leave them
  alone, and the notice no longer asks it to look over every agent's list. It still asks it to review the waiting
  pages and To-dos; compare each project with its `success-<project>` skill,
  name the biggest gap, and propose the agent or duty that closes it on a question page or hand the work to an
  existing agent, proposing a success skill where none exists; act, and report briefly, naming the next check-in time
  moved past quiet hours. Agents get no timer check-ins; the work loop below wakes them instead.
- Timer check-ins and work-loop wakes share one cap for the whole computer, counted per local day, with the
  "Continue." Sesori's sessions get after a usage-limit reset (see
  [quota auto continuation](quota-auto-continuation.md)), which ignores quiet hours. Duties, scripts, messages and
  answers neither wait nor count, except that an agent's one-off duty waits out quiet hours. A check-in that waited into quiet hours or past the cap is
  not sent.
- **Work loop.** The same 30-second pass, after it resolves due time links, wakes each agent (not the orchestrator)
  of a profile that is not archived once it has been idle for 10 minutes with open, unblocked items. Idle means not
  paused, no running turn (a row a previous bridge run left counts as running until it is resolved), and not waiting
  out a model limit: a known reset still ahead, a paused continuation before its recheck, or a limit with no known
  reset. The wake is an after-turn notice (`continueWork`, summary "Sesori woke <agent> to continue its open work:"
  plus one line per item) whose guidance lists the open items with ids and asks it to continue, block what can't
  move with `block_work_item`, and complete what is done. Blocked and completed items never wake anyone. Each wake
  needs quiet hours to be over and room in the shared cap, checked right before the send, and counts there; there is
  no per-agent cadence, so the next try comes one grace later. An agent paused, or left without open items, while
  the wake waited gets nothing and uses no cap, and a wake whose send fails gives its turn back to the cap. An agent
  has at most one wake waiting to be sent; the loop adds no other while a session not yet ready for a prompt holds
  it. After 2 wakes in a row that left its list unchanged (same item count and newest update), it is not woken again,
  and once the grace passes again its orchestrator gets one after-turn `agentStalled` notice ("<agent> made no
  progress on its open work") naming the items with ids; a stall notice that fails to send is tried again one grace
  later. A stall notice due while the computer is offline is held, and the agent gets one more wake a grace later
  instead. Right before the send, a wake is dropped once the agent waits out a model limit, and a stall notice once the
  agent's list changed or it left the profile. Any change to its list resets this and restarts its grace. The loop keeps its state in memory, so a bridge restart starts every
  grace and count over. Apps show both notices as the plain notice line with their summary.
- The phone's Settings shows a "Sesori · <profile>" section, under Account, while a profile is open; desktop Settings
  shows it at the top of General, where Check-ins and Skills open inside the General tab with Back, and an agent row
  there opens that agent's page over them, whose session opens in the main window. "Sesori's AI" reads `Claude Code · Opus 5.5 · High`
  (plus `· <account>` on an added account) from Sesori's `SesoriAiWrites`, the same state and write queue Sesori's
  agent page uses, so a pick on either shows on both; its model follows `session.prompt_defaults_changed`. A tap opens
  the shared AI sheet for Sesori, with models of Sesori's project: a model, effort or account pick applies from the
  next turn through `POST /agents/:id/model` and `/account`, and a switch to another harness goes through
  `POST /agents/:id/harness`. After an orchestrator move the bridge sends `sesori.profiles.changed`, so every surface
  reloads `GET /sesori`, and the Settings app that switched refreshes its profiles at once. `SesoriAiWrites` keeps the
  report with the highest `sessionNumber` from every source (moves, profile and agent lists, reads), so a stale
  report never puts the row back on the old chat; a move made on another device drops the old chat's picks and reads
  again. While Sesori's turn runs the sheet's footer adds "Its running turn stops." and follows the turn as it stops. A
  bridge whose `GET /sesori` lacks `supportsOrchestratorHarness` shows only the harness, and a
  tap says to update Sesori; a tap whose read fails says so. A second tap while one reads opens no second sheet, and
  nothing shows once Settings is no longer on top. Check-ins edits the global `checkIns` setting:
  "Every" steps through 15 min to 24 hours, "Only between" switches the quiet hours on (the defaults) or off, "From" and "Until"
  are the ends of the quiet hours turned inside out, and Daily limit steps through 0 (Off) to 96. "Continue after usage limits reset" switches
  `autoContinueAfterQuota`. Edits show at once,
  save 600 ms after the last one or when the page closes, and a save that fails while the page is open puts the saved
  settings back with a note (one that fails after it closed is only logged); a From equal to Until is not saved. A
  save's answer never replaces a newer edit. It also lists each agent as running or paused by itself, with its reason.
  Skills lists `GET /skills?profile=` by audience (everyone, Sesori only, each agent with its count and newest), newest
  first, each with who learned it and when ("a removed agent" when its agent is gone). Agent rows on both pages open the
  agent's page. Both pages reload after a reconnect. A 1.x bridge, which sends no `checkIns`, shows the check-ins as failed to load.
- The `inbox` tools are the orchestrator's only, except that an agent may give back what is filed for it and With
  Sesori; an agent or any other session is refused otherwise, and `for_agent` must name
  an agent of the caller's profile. Question pages and To-dos live in `sesori_question_pages` and `sesori_todos`,
  keyed to the profile, never on a session's question flow, so the orchestrator stays promptable while items wait.
  A page takes `send_page`'s limits counted over the whole page, with question ids unique across it. Adding questions
  is a conditional write refused once the user opened the page (`openedAt`) or answered it, including when the open
  lands while the new images are copied. A To-do title is at most 200 characters and its details 16,000.
- `GET /inbox?profile=<id>` lists one profile's waiting pages and open To-dos, oldest first, then the 50 most recently
  settled of each, newest first, or `settledLimit` (1 to 50) of each; it answers 400 without a profile or with a limit
  out of range. It also carries the total settled pages and To-dos (`settledPageCount`, `settledTodoCount`) and
  opaque `olderPages` and `olderTodos` cursors, null when nothing older is left. `GET /inbox/pages/settled` and
  `GET /inbox/todos/settled` take `profile`, `before` (one of those cursors) and an optional `limit` (1 to 50, 50 when
  omitted) and answer the next older settled items, newest first, with the next `older` cursor; a missing or
  unreadable cursor answers 400. Items settled in the same millisecond page by id, so none is skipped or repeated.
  Each item carries its priority, `for_agent` tag (null once that agent is gone) and UTC-millisecond times. `POST /inbox/page/open` stamps the first open;
  `POST /inbox/page/submit` takes `/page/submit`'s answers and note but allows unanswered required questions, refuses
  answers to unknown questions or options with `invalid`, and a second submit gets `alreadySettled`;
  `POST /todo/settle` takes `done` or `cantDo` (shown as Reject), each with an optional note of at most 4,000
  characters (longer answers 400), and the first settle wins. `POST /todo/ask` (shown as Refine) takes an optional
  message of at most 4,000 characters, which may be empty. Unknown ids answer 404.
- An MCP sign-in To-do (`file_todo` with `mcp_server`) stores the server key in `sesori_todos.mcp_server_key`
  (schema v47) and lists it as `mcpSignIn`: the `McpInventoryRequest` for the session scope of its `for_agent` agent,
  or of Sesori's own session when it is for no agent, plus the `serverKey`. It is null for a plain To-do and once the
  agent is gone; older bridges omit it and older apps ignore it, showing the To-do as text. The bridge does not check
  the server at filing time. When an MCP sign-in succeeds, every open MCP sign-in To-do with that server key whose
  session runs on the same harness and is covered by the sign-in's effect scope (any session for a harness-wide
  sign-in, only that session for a session one, none for a project-wide sign-in made from a project) settles as done with the note "Signed in from the app.", and Sesori hears it like
  a user's Done. `list_todos` names the server.
- An issue report To-do (`report_issue`) stores its excerpt and versions (bridge, harness, harness version, os) as
  JSON in `sesori_todos.issue_report` (schema v49) and lists it as `issueReport`; the title and description are the
  To-do's title and details. Title, description and excerpt are redacted before storage (home folder, user and host
  name, the folders, names and repository slugs of every stored project, hidden ones included, emails, tokens). It is for its agent, or for no agent when
  Sesori files it. Limits per profile: at most 3 waiting, at most 5 filed in 24 hours, and a title matching (trimmed,
  whitespace collapsed, case ignored) a waiting report or one discarded in the last 7 days is refused with that
  To-do's id. One profile's checks and insert run one filing at a time. `update_todo` refuses a report, so only
  the user edits it (an agent is told to withdraw it with `withdraw_todo`); `withdraw_todo` still works. Sesori
  withdraws any waiting report; the agent that filed one withdraws it itself while it waits, such as once the fix
  merged. An agent is refused another agent's report, its own report from a profile it has since moved out of, and any
  To-do that is not a report (ask Sesori), and gets the
  "no longer waits" refusal once its report settled. `POST /todo/ask`
  answers 409 for a report, which an older app offers Refine on.
  A report's push, at any priority, says only "An agent bug report for Sesori is ready to review": no report content passes the auth
  server before the user approves it. The inbox counts update as for any To-do. Filing tells no
  one; on Done the agent and Sesori hear it was sent to the Sesori team, on Reject that it was discarded and nothing
  was sent.
- A notification To-do keeps a notification an agent or Sesori sent the user, so a dismissed push is not lost. It
  stores `{kind, reason}` (`requested` or `urgent`) as JSON in `sesori_todos.notification` (schema v50) and lists it as
  `notification`; the title and body are the To-do's title and details. It is urgent for `urgent`, high for
  `requested`, and for its sending agent, or for no agent when Sesori sent it. Filing it sends no inbox push (the
  notification is the push) and tells no one; settling it, Done or Reject, tells neither its sender nor Sesori and
  never appears in a `pagesAnswered` notice, not even from the recovery after a restart. `list_todos` names its kind. Older apps that only know the other kinds
  show it as an ordinary To-do.
- `notify_user` files the notification To-do first, then pushes it and waits for the auth server's `outcome`. The cap
  counts the sender's urgent notification To-dos, in any state, filed in the last 10 minutes; a refused one files and
  pushes nothing. One profile's cap check and filing run one at a time. An undelivered notification keeps its To-do:
  an urgent one waits there, and the agent is told to mention a requested one once in its next report.
- An MCP sign-in To-do and its sheet name the server by its display name from the harness's MCP server list, read
  when the To-do is filed (up to 5 s). When the list has no name for it, or a v1.16.0 bridge sent none, they show the
  server's key unchanged.
- The To-do's Sign in button (with a line under it saying the browser opens and the To-do closes by itself) opens one
  sign-in sheet for that server: it names the server and the agent, and shows three steps. It first starts the agent's
  session without running a turn (`POST /session/process/start` with a `SessionIdRequest`), so a Claude Code or Codex
  session whose process stopped while idle can sign in, then starts the sign-in and opens the browser by itself at the
  first challenge, once. A sign-in of the same server already running is taken over instead of started again. The
  sheet ends on Connected (Done), on Stopped for a cancelled, declined or expired page (Try again, Not now), or on a
  failure that says why, with a details line and Ask Sesori for help, which sends it to Sesori as a Refine note. A
  refusal (`StartSessionProcessResponse.refused`, such as a deleted session folder) shows its reason. Claude Code
  resumes the process with no selection and Codex loads the thread; either ends again after the harness's idle
  timeout like any idle session. OpenCode holds every session in its server and answers started at once, as does a
  harness without MCP management (`McpManagementPluginApi.startSessionProcess` is where a harness starts the process).
  Once connected, the bridge settles the To-do and the To-do closes. Closing the sheet keeps the sign-in running; its
  Cancel stops it.
- The sign-in sheet never stays on preparing for good: when the computer shows no sign-in for 30 seconds after it
  answered the start, such as one it forgot in a restart, the sheet ends on "Your computer couldn't finish the sign-in.
  …" with Try again.
- While an MCP sign-in To-do is open, Not now replaces Done: it closes the To-do's view and sends nothing.
- The To-do detail shows one multi-line Note (optional) field above Done, Reject and Refine; each button sends the
  note, Done stays one tap with it empty, and a note over 4,000 characters is pointed out before sending. Refine keeps
  the To-do open with a Refining tag and clears the note; Done and Reject close it.
- Filing, answering or settling an item sends the `sesori.inbox.counts` SSE event with the profile's waiting page
  and open To-do counts. The To-do count and `unread` leave issue reports out: they are agents' bug reports for
  Sesori, not the user's work. Older apps skip the unknown event type.
- Each answer or settle then tells the profile's orchestrator, resolved at that moment, in one
  `pagesAnswered{pageIds, todoIds}` notice carrying every answered page and settled To-do it has not heard yet: the
  answers by page with their `for` agent tags, then the To-do outcomes (done or rejected) with their notes, or a line
  that none was left. It steers into Sesori's running turn where the harness can; on a harness that stops its turn,
  answers given during the turn arrive together once it ends. Items are stamped `notifiedAt` only after the send, so a
  dropped notice goes out with the next answer or with the startup pass (at the next start, or once a harness becomes
  ready), and a crash between the send and the stamp sends
  that notice again. Answers wait while the profile has no orchestrator and reach the recovered one at the next start.
- A page the user rejected reaches Sesori in the same notice, as rejected with the user's note if they left one. A
  page or To-do Sesori withdrew is stamped as told, so Sesori never hears of its own withdrawal.
- A page the user sent back to refine or answered in part reaches Sesori in the same notice, with their answers and
  message, what is still open, and that its owner has to change it with `update_question_page` or complete its work item
  ([Sending a page back](sesori-questions-and-todos.md#sending-a-page-back)).
- Each page update bumps the page's `revision` in the same write. The app's submit names the revision it showed and is
  refused as changed when Sesori updated the page meanwhile; `add_to_question_page` is refused the same way when the
  page moved after its ids were checked.
- Refine is not an outcome: the To-do stays open in storage and is With Sesori, on its owner's work list. Sesori gets its own `todoQuestion{todoId, todoTitle, question}`
  notice, "You sent “<title>” back to refine", quoting the note or saying none was left, with the `question_revision`
  to name in `update_todo`.
- Every filed page and To-do sends one push titled `Sesori · <profile>` with the item title (prefixed `Urgent: `
  when urgent), category `sesori_inbox`, event type `inbox_item` and the item's `priority`, collapsed per item. The
  auth server drops it on each device whose threshold is above that priority (high and urgent by default); see
  [Notifications](notifications.md). The `file_question_page` and `file_todo` texts and the `priority` description
  say the user picks in settings which priorities notify their phone. A v1.16 app decodes the category and type as
  `unknown` and a tap just opens the app.
- Every non-archived Sesori profile keeps one orchestrator. Setup writes the profile before it starts the
  orchestrator; when that start fails, the profile reports no `orchestrator` session. At each start the bridge gives every
  such profile a new orchestrator on its harness, in YOLO, briefed with a `sesoriRestarted` notice; the profile's
  duties, pages and To-dos stay. A profile whose harness cannot start a session, or turns out not to carry Sesori's
  tools once started, stays without one, is logged, and is retried at the next start.
- A group with a guide (today `pr_monitor`) adds `get_guide` to `tools/list`, whose `topic` enum names only the token's
  groups that have one; an unknown topic is an `isError` result, and a token without such a group lists no `get_guide`.
  The `initialize` instructions and the `get_guide` description name the matching skill under each harness's spelling
  (`sesori-pr-monitor`, `sesori:pr-monitor` or `pr-monitor`) and say the skill and `get_guide` hold the same text, so an
  agent that loaded the skill does not call `get_guide`.
  While a group with a guide is on, the bridge keeps `agent-skills/` in its data directory holding it as a Claude plugin skill and
  a plain skill, rewrites the folder when a setting turns such a group on or off, and removes it when none is on.
  Claude Code, Codex, Pi, Oh My Pi, Grok and GitHub Copilot sessions load it, and every one of them except Grok also
  loads it in its catalog probe, so the app's command list shows the skill; Grok's list comes from a live session (see
  [harness capabilities](../HARNESS_CAPABILITIES.md)).
- Pi registers Sesori's tools deferred and activates `tool_search`; its first request declares none of them. The
  server's `initialize` instructions reach Pi's system prompt as a `sesori` section.
- The `initialize` instructions, whatever the groups, tell agents that the bridge keeps the computer awake as the
  Keep computer awake setting asks, so they run no keep-awake command (caffeinate, systemd-inhibit, powercfg) even
  while waiting for a duty, a wake-up or a PR. `schedule_wakeup`'s description says the same, since OpenCode gets no
  `instructions`.
- `initialize` echoes a supported protocol version (`2024-11-05` through `2025-11-25`) and otherwise offers the newest.
  Notifications get 202 with no body. Malformed JSON is -32700, an unknown method -32601, an unknown tool -32602.
- Tool failures an agent can act on (bad arguments, an unknown task or run, a run without a session) come back as
  `isError` text results, not protocol errors. An unexpected failure is logged by tool name only and answered with a
  generic error.
- An empty string in any tool argument reads as left out, since strict-schema providers make the model fill every
  field. Arguments that still do not parse are refused with the field and the reason, for example
  `schedule.time is required when schedule.kind is daily.`
- Results are text only, with no `structuredContent`. Read tools, `list_wakeups` and `send_page` are advertised with
  `readOnlyHint: true`, proposing tools with `false`.
- A proposing tool changes nothing by itself. A create or update is first validated as the app's editor would, so the
  user never allows a task that cannot be saved. A model the agent names, other than the task's current one, must be
  one the task's harness offers (an unreadable list lets it through), so an allowed change cannot leave runs failing
  with "model not offered". The tool then raises a bridge-owned permission request on the calling session (surfaced under its root session) and returns at once. The
  request reuses the permission wire, push, modal and reply route; it hides "Always", and its id is random, so a
  modal left over from before a restart cannot answer a newer one. Requests live in memory only.
- A session can have several requests waiting at once (for example a pause and then a prompt edit of the same task).
  Each is answered on its own; the app's banner counts them and its modal opens the next after each answer.
- The request text opens with a bold Approve everything warning whenever the resulting task acts without asking (not
  for a pause; a stronger one when an update turns the mode on), then names the project, the action, the fields (all
  of them for a create, old → new for an update, the schedule for a resume) and who asked. Agent-written names and
  titles are escaped; a prompt sits in a fence it cannot close.
- Allow applies the change through the same service calls as the app. Every change to an existing task carries the
  definition its text was built from, and Allow checks only what that text showed: the fields the change sets (a
  schedule with its time zone, a model with its effort), the project, harness and approval mode it was described for
  (not for a pause), a resume's schedule, and whether a pause or resume is still needed. An update applies only its own fields on top of the current task, so allowing a pause and
  a prompt edit works in either order. When one of those changed (by the user or by another allowed request, so of
  two requests changing the same field the second loses), when the result no longer validates, or when the task is
  gone, Allow applies nothing and the reply route answers 409 "The task changed since this was proposed". An allowed
  run now that does not start (failed or skipped) also answers 409, and its run record holds the reason. Reject drops
  it. The app takes either 409 as an answer: the sheet closes and the next waiting request opens as after any answer,
  with no failure alert and no chat reload.
- Once the user answers, Sesori messages the session that shows the request (the root session for a sub-agent's) with
  the outcome: a bridge notice the app shows as a Sesori row with only its summary, addressed to the user, for
  example "You allowed pausing “Nightly”." or "You didn’t allow running “Nightly” now.". The agent also reads guidance:
  what was saved and when it applies, a created task's id, "Read it with get_task" for a stale change, why a run now
  did not start, not to propose a rejected change again, that a sub-agent asked when one did, and to reply in one
  short line (Grok fails a turn that ends with no visible text). Proposal results and tool descriptions say this message follows, so agents do not poll `get_task`.
- A harness that steers (Claude Code, Codex, Pi, Oh My Pi, OpenCode) takes the notice into a running turn; on the
  others it waits until the session is quiet and nothing waits on the user. A notice due while a question or permission
  waits on the user is held until it is answered, then re-checked at once, so it joins the turn that goes on after the
  answer on a harness that steers instead of waiting for that turn to end. The session's lane re-checks just before
  sending, so a turn started meanwhile makes it wait again. A scheduled run's session always hears it after the turn,
  so a notice never lands inside the run's own turn and the run's final reply stays its own. A finished scheduled run
  is woken by it. Archived and
  deleted sessions get nothing; a bridge restart drops a notice still waiting. The notice is not user activity: it
  leaves the session's last user message time alone.
- `send_page` does not block. It returns at once with "Sent “Title” to the user. Sesori will message this session
  with their answer.", and the answer arrives later as a notice. There is no cap on pages per session and pages do not
  queue: several can wait at once, and each is answered on its own.
- `send_page`'s description and its `sections[].questions` field tell the agent that every question has its own note
  field and every page ends with a free-text "Anything else?" field, so it adds no catch-all question of its own. An
  agent-written "Anything else?" question would show a second box and count toward the unanswered questions.
- Every tool that takes a page (`send_page`, `file_question_page`, `add_to_question_page`, `update_question_page`)
  carries the same writing guide: write for a phone screen, an intro of at most two short sentences, short bulleted
  bodies with one idea per bullet and blank lines between paragraphs, option labels of a few words and one-sentence
  descriptions.
- `send_page` parses strictly: an unknown key at any level is refused naming it (`sections[].questions[].colour is
  not an argument`), and other errors name the indexed field (`sections[0].questions[1].options[2].label is required.`).
  A single or multiple question needs options and a text question takes none. Caps: a 200-character title, 50
  questions, 12 options a question, 20 images, 20 MiB an image and 50 MiB a page. The image cap counts every declared
  image, in sections, questions and options. Question ids are unique in the page and option ids in their question.
- `send_page` refuses `kind: "secret"` (`sections[0].questions[0].kind secret is only for file_question_page, not this
  tool.`) and its schema does not list it. On the question page tools, a secret question without `secret_form` or
  `secret_retention` is refused naming the field. A persistent one is filed on Windows (Credential Manager) and on
  a macOS signed release whose login keychain opens; anywhere else (Linux, a dev or unsigned macOS build, a store that
  doesn't open on this start) it is refused with the "can't keep secrets past a day" text, filing nothing. The `inbox` instructions say which one
  this computer offers. A secret question whose title matches a persistent secret the asking session already has, but
  whose store did not open on this start, is refused with the "is saved, but this computer's secret store wasn't
  available" text, filing nothing, so the user never enters it twice. The `inbox` and `secrets` instructions, the
  `kind` field and `run_with_secret` tell agents to ask for a key, token or login only with a secret question, never
  in chat, a text question or a To-do.
- Every refusal is an `isError` result that names what failed and stores nothing: a parse error, a cap, a duplicate
  id, a refused image, or a caller whose session row is gone ("This session is no longer known to Sesori.").
- A page image is an absolute path to a png, jpg, gif or webp file whose content matches its extension; a relative,
  missing, unreadable, oversized or non-image path is refused naming it. An image whose path and caption are both empty
  reads as no image, because strict-schema providers fill in the images they leave out that way. An empty path with a
  caption is refused as a missing path. Each distinct path is copied once into the bridge's page-images folder with its
  width and height, so the page keeps the image however the original changes. A failed send removes its copies. Page
  content and answers are never logged, only ids and counts.
- A page from a sub-agent shows on its root session. It rides the pending-question pipeline as a marker
  (`interactionKind: page`) whose header and question are the title: `/session/questions` lists it after the harness's
  questions (never for an archived session), push says "Question requires input" with the title as its body, and the
  session counts as awaiting input in project summaries until the page settles.
- Apps before v1.10.1 show the marker as a plain question with one Cancel option. `/question/reject` and
  `/question/reply` with a page's id dismiss the page instead of reaching the harness, refused with 409 for an
  archived session; a page already answered or closed answers 404 "no longer pending", so only the dismiss that wins
  succeeds. A dismissal tells the session "You closed “Title” without answering." with guidance not to send the page
  again unless the user asks.
- `POST /page/submit` settles a page with the user's answers. It is refused with 409 for an archived session and
  answers 404 for an unknown id or another session's page. The first submit wins: a page already answered or closed
  answers `alreadySettled`. Answers that leave a required question unanswered (text in its note alone answers it),
  name an option outside their own question (option ids are unique only within it), carry a value of another kind than the
  question, name an unknown question or answer one twice answer `invalid` naming those questions, and the page stays
  pending. An accepted submit tells the root session what the user answered in one line (`questions-and-permissions.md`), and so
  does the notice to Sesori about one answered inbox page, while several name their titles; the guidance lists one line per question
  with its id and title, the chosen option ids and labels or the text answer and its note, then the "Anything else"
  note, marks those as the user's own words on one line each, names the sub-agent session that asked, and asks for a
  one-line acknowledgement.
- `POST /page` opens a page, pending, answered (with its answers and note) or dismissed, by its id on the page's own
  session or the root session it shows on. A pending page of an archived session is `missing`, because archiving
  withdraws it for good; answered and dismissed pages open archived or not. Anything else is `missing`.
- Answer and dismissal notices carry `[SESORI PAGE] <id>` as the first line after `[FOR THE AGENT]`. The bridge reads
  it only there, live and on reload, into the text part's `noticePageRequestId`, so the user's line can reopen the
  page; a reference line anywhere else, such as inside a user's note, never counts. Notices without it, and every
  notice written before it, show as before, and released apps ignore the field.
- Wake-ups serve sessions outside a Sesori profile only; Sesori's orchestrators and agents set one-off duties
  instead. `schedule_wakeup` from a sub-agent of one of Sesori's sessions is refused with "Sesori's sessions use
  duties; ask the session that started you to set one", and the wake-up timer never fires a wake-up of Sesori's
  sessions. At every start, and right after `create_agent_from_session` takes a session over, each wake-up of an
  orchestrator's or a live agent's session becomes a duty of that owner in one transaction that creates the duty and
  deletes the wake-up, so a restart finds nothing to adopt again. The duty keeps the wake-up's next time as it was
  (in UTC); its name and item name are the label ("Reminder" when blank), its item details the prompt, its command
  the wake-up's command in the session's folder (claimed before it runs, so at most once per time), and an agent's
  duty targets its project. The owner, its profile and folder are read inside that transaction, so a move or retire
  lands wholly before or after it. A one-off shows at its local minute in the bridge computer's zone (else UTC) and a
  calendar wake-up keeps its schedule and zone; `every` N minutes becomes every ceil(N/60) hours (1 to 12) under a
  day, daily from a day and weekly at a week, from the next time, in UTC, so it keeps repeating by elapsed time
  across a clock change. A wake-up whose time is being delivered, or whose command waits for the user's answer, is
  left until that settles: its time is delivered once (command result included), Reject still cancels it, and what
  is left, a repeat's later times, then becomes the duty. A wake-up stored after its session was
  taken over, by an Allow or a direct call already under way, is adopted at once, and its notice or result names
  the duty. Outside sessions' wake-ups stay.
- A wake-up belongs to the caller's root session, so a sub-agent's wake-up wakes, lists and cancels from the root,
  and a session cannot list or cancel another family's. Wake-ups are stored in the bridge database
  (`session_wake_ups`), survive a restart, and are deleted with their session. `schedule_wakeup` refuses a label
  over 100 characters (it is collapsed to one line), minutes outside 1 to 10080, a weekly kind without days, a time
  that is not `HH:MM`, an unknown zone, and a calendar kind when no zone is given and the bridge cannot tell its own.
  Its result names the id and the next time in the bridge computer's local time with its UTC offset, and tells the
  agent to end its turn instead of waiting.
- A due wake-up sends its session a notice "Wake-up: <label>", one-shot and repeating alike, with the outcome
  notice's timing: into a running turn on a harness that steers (Claude Code, Codex, OpenCode, Pi, Oh My Pi), once the
  turn has ended on the others and in a scheduled run's session, and never while a question or permission waits on
  the user. The guidance names the wake-up id, when it was set and due, how late it is when the bridge
  was off or asleep past a two-minute grace, whether it repeats (and that `cancel_wakeup` ends it), then the agent's
  prompt. The bridge checks for due wake-ups at start and every 30 seconds.
- A one-shot is removed right before its send, so a cancel that lands while it waits wins and a restart before then
  fires it again; a crash between removal and send loses it. A delivery a shutdown or a lane error cuts off before
  the removal fires again at the next check; one whose send fails after the removal is gone. A repeating wake-up moves to its first time after now
  before it is sent, so missed times never pile up, and an occurrence that comes due while the previous one still
  waits is skipped. Archiving the session removes its wake-ups when they come due, repeating ones included.
  Labels and prompts are never logged, only ids.
- `schedule_wakeup` takes an optional `command`, a shell command line run right before the prompt is sent. While
  Approve everything covers both the calling session and its root it is stored at once; otherwise it raises the usual permission card ("Sesori:
  wake-up command": the command verbatim, with each bidi or zero-width character shown as its `<U+XXXX>` code so it
  cannot make the command read differently, where it runs, when, the label) and nothing is stored until Allow, which
  counts the first time from the Allow. Reject stores nothing; either answer sends the session a notice. A command
  stored under Approve everything asks again at its time once the session no longer does: Allow runs it and is
  remembered, so later times never ask; Reject cancels the wake-up and tells the session. Wake-ups without a command
  never ask.
- A task can carry a shell command, set only through `create_task` or `update_task` and the user's Allow; v1.16
  apps show it read-only on the task page and their edits keep it, except an edit to a slash-command prompt, which
  drops it.
  The request shows it fenced like a wake-up's, with invisible characters as codes: "Runs this command before each
  run's prompt" for a create, resume or run now, and for an update "Adds a command", a `diff` of the old and new
  command (its changed words marked as in a prompt diff), or "Stops running this command". Allow is stale once the command differs from the one the request showed.
  When a run starts, the command runs in the project folder (a same-session task's session worktree or folder once it
  has one) before the prompt, outside the fire lock; the run counts as going until the prompt is sent, so a due time
  meanwhile is skipped and Run now refused. Its output goes under `command-output/task-<id>/`, which deleting a run's session leaves and only the seven-day sweep removes. The text prompt then
  opens with a hidden note, after the improvement note when there is one: "Before this run, Sesori ran the task's
  command in <dir>:", the command and its result, every line indented so output cannot end the note. A failing
  command still sends the prompt. `get_task` shows the command.
- A command runs through the login shell (`$SHELL -lc`, `/bin/sh` when unset; `cmd.exe /d /s /c` on Windows) in the
  session's worktree, or its folder, with stdin closed and a 10-minute limit that kills it; a bridge shutdown kills it too.
  A kill reaches every process below the shell: `taskkill /T /F` on Windows; on POSIX the shell is stopped, then its
  descendants in `ps` and the shell are killed. An output file that cannot
  be written, as on a full disk, leaves the command running and its result saying the full output could not be saved. Before it runs, an
  archived or deleted session's wake-up is removed without running, a one-shot's row is removed, and a repeating
  one has moved to its next time, so a restart during the command never runs it twice for one time. The notice then
  adds "Before this message, Sesori ran your command in <dir>:", the command, and its result: the exit code (or the
  timeout, failure to start, or "failed while the computer was offline" for a failure the lookup after it found
  offline) first, then stdout and stderr in their own sections, each shown whole up to 500 words
  and otherwise as "<stream> 32,131 words; full output at <path>" with its last 20 lines. Output files live under
  `~/.sesori/command-output/<session>/<date>-<random>/`, readable only by the user, and are deleted with the session
  or after seven days. Commands are never logged.
  When a one-shot's notice cannot be sent after its command ran, as when the harness is signed out, the bridge keeps it
  in memory and tries again at each 30-second check until it is sent, the agent cancels it by id, or the session is
  archived or deleted; the command never runs again. A bridge restart loses it. A repeating wake-up loses only that time.
- Sessions carry their wake-ups (`Session.wakeUps`: id, next time, label, whether it repeats or runs a command) and
  their arming (`Session.arming`). A session is armed by its soonest pending wake-up or by the next run of an enabled
  same-session task that continues in it, whichever comes first; an archived session is never armed. Every schedule,
  cancel, fire and advance of a wake-up, and every task edit, pause, resume, delete, fire or new target, republishes the
  affected session. Older bridges omit both fields: no wake-ups and `unreported` arming, so v1.16 apps keep their
  plain task mark. Only v1.16 apps read the arming, for their session rows' mark. `POST /session/wake-up/cancel` lets
  the user cancel any of a root session's wake-ups, repeating ones included, and answers with the updated session,
  also when the wake-up was already gone.
- In the app, a session with wake-ups shows an alarm chip in its composer's model row, "Wakes <time>" for the
  soonest one (the glyph alone on touch rows). The chip grows in beside the pickers as it fades up and folds away when
  the last wake-up goes; nothing above the composer moves. Its menu lists each wake-up with its label, time, a repeat
  or alarm glyph and a terminal glyph when it runs a command, and a Cancel button that closes the menu and cancels
  it. A failed cancel says so and keeps the wake-up. Older bridges send no wake-ups, so the chip never offers them.
- The `pr_monitor` group's watches, their reports, auto-merge and its Allow cards, `configure_pr_monitor`, and
  Sesori's PRs tab are covered in [pull request monitor](pull-request-monitor.md).
- Settings (phone and desktop) has no Agent tools section and no switch for any tool group.
- A run's final reply (`list_task_runs`) is the agent's last text in the newest turn a user prompt started, read from
  the newest 10 messages. A turn a notice started is skipped, so the agent's answer to a notice never replaces the
  run's reply and a Sesori row is never one. A later same-session run's reply replaces it.
- A session with a waiting request is listed as awaiting input in project summaries, including the first summary
  after a reconnect, even when its run has finished.
- YOLO and per-session auto-approval never answer these requests.
- A tool group's own Allow card (today the PR monitor's auto-merge requests) rides the same permission wire on the
  calling session's root. Unlike task requests, Approve everything on the calling session and its root allows it at
  once with no card; a bridge stop drops the open ones.
- Transcript pages never overlap or skip a message; a message longer than a page is cut with a visible marker. Reads
  use only what the bridge stored, archived audit files included, and never start a harness. Reasoning is left out and
  tool results are cut to a short excerpt.
- Transcript content, prompts and tool arguments are never logged.
- A scheduled run's text prompt opens with a bridge-owned note naming the task and asking the agent to propose
  improvements through `update_task`, at most one per run. The note is added only when the
  task's harness declares that it injects the server (`BridgePluginDescriptor.injectsSesoriTools`); every plugin
  declares false until its injection step (Claude Code, Codex, Pi, Oh My Pi, Grok, GitHub Copilot, Antigravity
  and Cursor declare true; Hermes declares true from 1.0.8, and before it only while its active profile has no MCP servers of its own). A command task gets no note. The note goes to the harness only: the run's
  user message shows the task's prompt, live and after reload, and a first prompt that also carries the worktree note
  hides both.
- ACP harnesses (Oh My Pi, Grok, GitHub Copilot, Antigravity, Cursor, and Hermes when eligible): `session/new`, `session/load` and `session/resume` carry the server
  in `mcpServers` as a streamable-HTTP entry with the token in an `Authorization` header. Neither argv, a URL nor the
  agent's environment holds the token, so `env` in the agent's shell shows none. Each session mints one token, bound
  to its ACP session id once the agent names it, and keeps it for the bridge's lifetime unless a takeover's
  `releaseSession` asks for a fresh one; every later load of the session, including the live-process history reload, re-sends that same entry, because OMP and Grok replace a
  session's servers on each load. Catalog probes and the short-lived history process send an empty list. One agent
  process serves many sessions, and each call resolves to its own session.
- Grok: the plugin answers Grok's own permission request allow-once for a `use_tool` call named
  `sesori_bridge__<tool>` in a session whose harness connected to Sesori's server; every other tool, and the same name
  in any other session, still asks the user.
- Cursor: Cursor asks its own permission before every MCP tool and names the tool only in the request title
  `<server>-<tool>: <tool>`. The plugin gives Sesori's server a random name per session, `sesori_bridge_<12 hex>`, and
  answers allow-once only for a title with the session's own name, once its harness connected; everything else asks.
  The request holds nothing else that tells servers apart, so the match rests on that random name.
  The name stays the same after a restart, an idle stop and a takeover, so the first Sesori call after one runs
  without Cursor's prompt. It lives in the plugin's state (`sesori-server-names.json`, readable only by the user), never
  in the project folder or a log, and goes with the session. The token is new for every launch.
- Both harnesses: "connected" means Sesori's endpoint answered `initialize` and then `tools/list` for the session's
  current launch, since it was minted or last re-sent on a load or resume. Sending the server is not enough: when Sesori's fails to load
  (endpoint down, timeout, a team policy blocking it), the harness keeps a same-named configured server, so the
  plugin asks and the user sees the prompt twice. Cursor's tool parts are marked as Sesori's from
  `rawInput.providerIdentifier` (`sesori_bridge` or any session's name) and `toolName`, so a configured server of that
  shape would be marked too; that mark is cosmetic and grants nothing.
- Pi: the startup extension that every session process loads registers each listed tool with `pi.registerTool` as
  `mcp__sesori_bridge__<tool>` and forwards calls to the endpoint. Only the resident session process gets the URL and a
  fresh token, bound at once to its session id, through its environment; history, rename and catalog processes get
  none. The extension removes the variables at load, keeping them for a `/reload`. A refused or unreachable tool list
  leaves the session without Sesori tools and logs only the status.
- Claude Code: every session launch, resume, rewind and idle respawn passes the server through `--mcp-config <file>`.
  Only that file holds the token. It sits in a 0700 folder under the plugin's state directory and is deleted once the
  stdin handshake ends. Neither argv nor the child's environment holds the token, so `env` in the agent's Bash shows
  none. The launch adds `mcp__sesori_bridge` to `--allowedTools`, so the bridge's approval is the only prompt, and leaves out
  `--strict-mcp-config`, so the user's own servers still load. Each launch mints a fresh token bound to the Claude
  session id. Catalog probes get no server. The session's MCP list shows `sesori_bridge` without controls.
- A tool part that calls one of Sesori's own tools carries `sesoriTool`, the tool's bare name (`send_page`), live and
  after history load, on every harness the [harness capabilities](../HARNESS_CAPABILITIES.md) table marks. Each plugin
  reads its harness's naming; a same-named tool on another server stays unmarked. An unmarked part sends no key, so an
  older app sees nothing new.
- `message_agent` and `share_skill` start their result with a `[SESORI TOOL DETAIL] <kind> <json>` line (the agent,
  its name and the first 200 characters of the message; the shared skill's id and name). It comes first because
  plugins keep only the first 500 characters of a tool's output. The bridge reads that line from a part marked as one
  of these tools into `sesoriDetail`, live and after history load, as wire data for the app's agent talk and
  shared-skill Undo. A successful `watch_pr`, `file_question_page` and `create_duty` lead with one too (the PR
  number, the page title, the duty name) for the app's row labels; a failed call has none. Other tools, Sesori's included (`read_skill` returns text an agent wrote), are never read. An
  unknown kind decodes as `unknown`; a broken or missing line, or a harness that changes the result, leaves the part
  without detail, shown as the tool it was.

## Regression Levels

| Level | Additional coverage |
|---|---|
| L1 Smoke | Not included. |
| L2 Routine | Automated: the first run's known folders (`sesori_agent_service_test`: `recentFolders` returns a titled outside session's folder and never its prior-prompt title, with no rescan; `sesori_setup_service_test`: the guidance without Full Disk Access lists only those paths and names no `list_outside_sessions`, and that setup starts no rescan or import; `known_project_folder_repository_test`: git state for a local repo and a link to it, none for a link into Documents, relative or not, iCloud Drive, a firmlinked Downloads path or a `/Volumes` path or link, nothing read inside them, and a linked worktree, or a subfolder of one, whose `gitdir:` or `commondir` is in Documents, while a subfolder of a safe repo or worktree keeps its state, a repository holding the home folder runs no git, and a git failure is logged and named alone; `git_cli_api_test`: "not a git repository" is unknown state, any other nonzero exit throws with its exit code and trimmed stderr (never stdout), and a timeout or start failure reaches the caller; `sesori_setup_service_test`: a timed-out and a failing folder are named alone, the timeout logged as its TimeoutException and only the failed process with exit 128 and its stderr, and setup still starts Sesori), `sesori_mcp_access_test.dart` (mint, bind, unknown and post-restart tokens, the setting, caller resolution from session rows), `sesori_mcp_server_test.dart` (loopback bind, Origin, Host, path, method, content type, bearer and size refusals), and `sesori_mcp_endpoint_test.dart` (protocol handshake, unbound and unknown tokens, every read tool, transcript paging end to end, an archived run, each proposing tool, the stale check for update, pause, resume, run now and a deleted task, several requests per session in either order, two requests changing one field, an edit applied over other fields' changes, the warning's approval mode, a project move, a time zone change under a schedule edit, a rebased update that no longer validates, a run now that does not start, a grandchild's request on the root session, refused proposals, a model the harness
does not offer, `send_page` (copied images with their sizes, every cap, each refused image, strict nested arguments), the outcome notice for each answer with its target session, sub-agent line and created task id, and the final reply skipping notice turns, the wake-up tools with root scoping, another family's id and each refused argument, a command wake-up asked for and allowed, and stored at once under Approve everything), `session_notice_service_test.dart` (at once when quiet or on a steering harness, after the turn for a scheduled run's session or an after-turn notice, after the idle on others, waiting again when busy at the in-lane check, none for archived or deleted sessions, dropped at shutdown, the claim run in the lane and a lost claim), `session_wake_up_service_test.dart` (due one-shot sent with the derived timing and removed by its claim, missed repeats collapsed, in-flight skip, cancel while waiting, re-fire after a dropped delivery and restart, archived and deleted sessions, a daylight-saving change, no zone; commands under Approve everything and by Allow, Reject, the ask at fire time after leaving Approve everything with Allow remembered and Reject cancelling, an archived session's command never run, a one-shot's row gone and a repeating one advanced before its command runs), `scheduled_command_repository_test.dart` (real `/bin/sh`: exit code, stream files in an owner-only folder, a long stream's count and tail, the timeout and stop kills, a background child killed with its shell, an unwritable file, a missing folder, stdin closed), task commands in `sesori_mcp_endpoint_test.dart` (create, set, change, keep across an app edit, remove, a stale command request, run now's text, both arguments and a slash-command task refused), the command phase in `scheduled_task_run_service_test.dart` (project folder, a same-session worktree, the note after the run note, Run now refused meanwhile, no prompt after a shutdown), `scheduled_task_command_migration_test.dart`, `scheduled_command_result_formatter_test.dart`, `session_wake_ups_migration_test.dart` (both versions), `session_view_service_test.dart` (arming from a one-shot or repeating wake-up and a one-time or recurring task), the wire in `session_wake_up_test.dart` (an older bridge's session with no wake-ups and `unreported` arming, an older bridge's armed arming without `repeats` read as repeating, an unknown arming kind read as `unreported`, the cancel request), the app's `session_scheduled_mark_calculator_test.dart` (armed by a wake-up or task, and whether it repeats, `from <task>`, the older bridge's mark, none), `session_wake_up_chip_test.dart` (the menu's marks, Cancel naming its wake-up, the chip growing in and folding away without a jump) and `session_detail_cubit_test.dart` (a failed cancel keeps the wake-up and says so), `local_time_zone_test.dart`, `scheduled_task_change_description_builder_test.dart` (order, the Approve everything line, escaping, each command line and invisible characters), the run note in `scheduled_task_run_service_test.dart` (text runs on a flagged harness with the setting on, both run start paths, none for a command, an unflagged harness or the setting off), `session_creation_service_test.dart` (after the worktree note, hidden from the user text; Sesori's own session in a catalog project on its model), `sesori_agent_service_test.dart` (each role and profile refusal, create without and with a folder, every `create_agent` refusal, pause and resume, `get_brief` with the playbook for the orchestrator only, `GET /agents`, the opening notice, a message held until `resume_agent`, `retire_agent` with its refusals, duty hand-back, stopped turn, cancelled wake-ups and history reads, `merge_agent` refusals, success, failed send and late re-checks, `list_profiles`, and `move_agent` refusals, its page, Approve with a skill id clash, a failed re-check and Reject), `inbox_action_decision_listener_test.dart` (a decided move page acted on once, also after a restart), `sesori_retirement_migration_test.dart`, the PR monitor's `pull_request_watch_service_test.dart` (watches of an ended session dropped at the next poll), `check_in_service_test.dart` (the check-in guidance's comparison with each `success-<project>` skill), `sesori_message_service_test.dart` (steer and mark sent, both directions, role, profile and length refusals, a paused agent holding messages, a dropped delivery picked up later and at startup, at most one duplicate after a crash, the newest 200 sent kept with every waiting one, the notice-marker refusal), `session_notice_service_test.dart` (build only once quiet, onSent after the send, a failed send dropped without onSent), `learning_repository_test.dart` (owner-only instructions per member, the 4 KB cap; `SKILL.md` round trip, hand-written, broken and unreadable files, no path traversal by skill or profile id, the 8 KB cap on write and on a hand-edited read), `learning_service_test.dart` (each skill audience and another profile, edit rights, attach, share and the Undo route, the caps and notice markers, the `skillLearned` notice after the turn, both skill indexes, `GET /agents/:id/skills` and `GET /skills`, the tool texts), `session_prompt_service_test.dart` and `system_context_test.dart` (every leading note stripped; the page reference written and read only at its fixed position, a spoofed one ignored), the agent-approval case in `orchestrator_emit_bridge_event_test.dart` (a finished run stays awaiting input across a reconnect, YOLO on never answers, Allow over the reply route applies and clears it, the notice reaches the plugin and its echo leaves the last user message time alone; a sent page is a page question that marks the session awaiting, and closing it rejects the question and sends the dismissal notice; a submitted page sends the answer notice with its reference, and the echoed line carries `noticePageRequestId`), `page_handlers_test.dart` (lookup of pending, answered, dismissed, missing and another session's page, from the sub-agent and the root, archived; submit accepted with its notice, first submit wins, each invalid case, archived 409, unknown 404), `agent_page_answer_notice_builder_test.dart` (the answer lines, a spoofed reference in a note, the sub-agent line, both references), `plugin_message_mapper_test.dart` (a reloaded page notice keeps its reference), `get_session_questions_handler_test.dart` (page markers after the harness's questions, none for an archived session), `reject_question_handler_test.dart` and `reply_to_question_handler_test.dart` (a page id dismisses once, then 404; archived 409; another session's id reaches the harness), `acp_sesori_mcp_test.dart` (the server on new, load and the live-process reload, none for the history process or with agent tools off), for Oh My Pi `omp_user_mcp_api_test.dart` (the user's servers named in the overlay, an explicit `mcp.acpServers` left alone, no overlay under another profile or config dir, parse errors redacted) and `omp_plugin_test.dart` (the overlay on the live process only, never on history replay, and a launch without it after a broken config) and `grok_approval_registry_test.dart` (Grok's prompt allowed only for Sesori's tools), for Pi `pi_session_process_repository_test.dart` (only the resident process gets the environment, bound to its session, nothing in argv) and `pi_rpc_startup_extension_test.mjs` (tool names, schemas and forwarded calls, the variables removed and a reload, a refused list), and for Codex the `config` of `thread/start`, `thread/resume` and `thread/fork` and its binding in `codex_plugin_write_path_test.dart` and `codex_plugin_rewind_test.dart`, the inventory entry in `codex_mcp_repository_test.dart`. Agent tools from the app: `bridge_settings_handlers_test.dart` (the `agentTools` update keeps each group's switch) and the app's `bridge_settings_repository_test.dart` and `bridge_settings_cubit_test.dart` (master and group switches, a failed and an uncertain save), `settings_screen_test.dart` (no section for an older bridge, the master dimming a group whose tap says why, a failed group save on its row) and `desktop_settings_screens_test.dart` (the section after the bridge settings). Tool groups and guides: `sesori_mcp_endpoint_test.dart` (two groups offering one tool name fail at construction; a grant lists, describes and answers only its groups; `get_guide` and its skill pointer), `sesori_mcp_access_test.dart` (no token while no group is on), `sesori_skill_bundle_listener_test.dart` (both skill layouts, removed while the group or agent tools are off), `bridge_sesori_tool_host_impl_test.dart`, `sesori_tool_record_repository_test.dart`, `sesori_tool_records_migration_test.dart` and `tool_group_approval_service_test.dart` (the host's records, notices and approvals); the PR monitor's own tests are in [pull request monitor](pull-request-monitor.md). Claude Code: `claude_launch_spec_test.dart` (the config file argument, a token-free environment, `--allowedTools`, no strict flag, nothing without a launch), `claude_session_process_repository_test.dart` (a bound token per launch in a file deleted after the handshake, none for a probe) and `claude_mcp_mapper_test.dart` (the server without controls). Sesori tool marks: the plugins' mapper tests, live and from history (`claude_content_mapper_test.dart`, `claude_tool_tracker_test.dart`, `pi_history_mapper_test.dart`, `pi_event_dispatcher_test.dart`, `codex_tool_lifecycle_tracker_test.dart`, `codex_event_mapper_test.dart`, `v2_message_mapper_test.dart`, `v2_event_mapper_test.dart`, `grok_event_mapper_test.dart`, `omp_event_mapper_test.dart`, and the ACP merge in `acp_event_mapper_test.dart` and `acp_session_loader_test.dart`), `plugin_to_shared_mapping_test.dart` and the wire in `tool_state_test.dart`. Duties: `duty_service_test.dart` (role rules, an agent creating and deleting its own duties and refused for another owner, refusals, one item and one notice per fire with derived timing, a one-off deleted on fire with its item kept, an agent's one-off held in quiet hours while Sesori's and a recurring one fire, missed times, owner change and deletion, paused owners, a missing orchestrator, a pass that does not wait for a notice, a relative one-off's rounding, default zone, range and New York's fall-back, a command stored, refused with a script and run before the fire, claimed so a restart never runs it twice), `wake_up_adoption_service_test.dart` (each owner and schedule kind becoming a duty once with outside wake-ups left, a takeover with no restart, a wake-up in flight or awaiting its command's answer, a retire or move racing the adoption, a repeat across a clock change), `scheduled_task_timer_listener_test.dart` (pass order and failure isolation), `sesori_duties_migration_test.dart`, and `duty_script_service_test.dart` (a fire carries stdout, quiet runs, the 4 KB cut, output added to the open or blocked item and a new item after completion, completion refused after an unread append and allowed after a re-read, the oldest sections trimmed at the limit, one failure notice per streak, no overlap, a real-shell state folder, the tools and calendar). Work items and the work loop: `work_list_service_test.dart` (a block's refusals, a block on Sesori lifted by hand, every wait ended unblocking with the owner told how each ended, Sesori's own list, the time pass, a refusal keeping the block on Sesori, completing and re-blocking, the wait resolving in the completion's transaction and after a profile move, PR waits needing a watch and an unsettled PR, `list_work`'s cut line and `get_work_item` in full, with a settled page wait's answers or note), `sesori_tool_argument_parser_test.dart` (nested `waiting_on` kinds and their places), `inbox_service_test.dart` (a tagged page's or To-do's id sent to its agent when filed, its answers and To-do outcome sent to its agent, nothing for an untagged page or a moved agent, a settle ending its waits while a withdrawal or refine ends none, a restart-cut settle resumed, the frame kept, the withdraw result naming waiting items, an agent's item waiting only on what was filed for it), the PR monitor's `pull_request_watch_service_test.dart` and `pull_request_snapshot_repository_test.dart` (an approval once per head and again after a withdrawn one, merge and close, the head approved with no required reviewer awaited), `sesori_message_service_test.dart` (`message_agent` with `work_item`, and a refused item or text storing nothing), `sesori_agent_service_test.dart` (`merge_agent` carrying a block, the playbook's hand-over, waits and preferences lines), `agent_work_loop_service_test.dart` (the grace, blocked and completed items, paused, running and model-limited agents, a leftover turn after a restart, quiet hours and the cap, a failed send, one waiting wake, two wakes without progress and the stall notice, its retry and drop) and `check_in_service_test.dart` (the digest's groups and order, a paused agent left out, the cut line, the 15-line limit, every list moving). Agent worktrees: `agent_worktree_service_test.dart` (a real temporary repository: a new branch from the default branch or a base, an existing branch, every refusal, who lists whose, each verdict with nothing deleted, an agent's own asking turn not counting as working; removal of a merged clean worktree with its branch kept, each rule keeping folder and row, a locked worktree's refused removal keeping the row, an agent resuming during a held PR lookup keeping its worktree, a gone folder dropping only its own registration while an unmanaged missing worktree's survives, `remove_worktree` ignoring liveness and refusing another member's path, and the pass at start then at most hourly), `agent_worktree_cleanup_calculator_test.dart` (every verdict and keep reason, and skipped liveness), `scheduled_task_timer_listener_test.dart` (the cleanup started in each pass), `sesori_agent_worktrees_migration_test.dart` and the PR monitor's `gh_cli_api_test.dart` (`pullRequestForBranch`). |
| L3 Release | Per injected harness, on an isolated home with the local test proxy and a user MCP server in the harness config: the tools are listed beside the user's; a scheduled run gets the note, calls `get_task` and resolves to its own task, and its proposal waits on the run session while a concurrent plain session's lands on that session; Allow applies and Reject leaves the task; no token in argv, URLs, the bridge log or harness session files; resuming in the harness's own CLI shows no `sesori_bridge` and leaves the config unchanged. Pi: also the agent's own `env` shows no `SESORI_MCP_` variables. Codex: a scheduled run gets the note, calls `get_task` and `update_task` with no Codex prompt, and the request names the run's own task; Allow changes the next run's prompt; the thread inventory lists `sesori_bridge` and the user's server; a concurrent plain session's `get_task` answers that it is not a scheduled run; after a bridge restart a resumed thread's tool call works; a resume in Codex's own app-server lists only the user's server, `config.toml` is unchanged, and no token or server URL is in `CODEX_HOME`; the agent's own `env` shows no token. ACP harnesses: also two concurrent runs each resolve to their own task and the agent's `env` shows no token. Oh My Pi 18.21.0, Grok 1.0.30 and GitHub Copilot 1.0.113 passed on 2026-11-17, except that a user server and resuming in the harness's own CLI were not rechecked; Copilot's `update_task` passed in the closing regression, after the empty-field fix. Oh My Pi user servers (the default profile's `~/.omp/agent/mcp.json`): with no `mcp.acpServers` in `~/.omp/agent/config.yml`, a user stdio server loads next to `sesori_bridge` and the agent can call it; with `mcp.acpServers: []` it does not load, and with `mcp.acpServers: [<one name>]` only that server loads; with the bridge started under `OMP_PROFILE=<name>` (or `PI_CODING_AGENT_DIR`, `PI_CONFIG_DIR`), no overlay is written and the default profile's server does not load; with an unparsable `config.yml` or `mcp.json`, or an unwritable overlay (a read-only plugin state directory), omp still starts with Sesori's tools but without the user's servers, and the bridge log has one warning naming the file and position but no file text; with `mcp.acpServers` absent from `config.yml` again (remove the selection set in the earlier step), opening a stored session's history (the replay process) starts none of the user's servers (the server's start marker stays unchanged), so the check is not passing only because of an explicit selection. The mcp.json case passed on 19.4.11 at the `omp acp` level on 2026-12-12; the rest are covered by `omp_user_mcp_api_test.dart` and `omp_plugin_test.dart` and not yet run live through a bridge. Claude Code: also the agent's own `env` shows no token, and an `update_task` whose optional strings are empty is accepted. Claude Code 2.1.325 passed on 2026-11-17. Client on a headless iOS simulator: a request already waiting when the session opens shows in the Review card, and Review opens the existing modal without "Always", with the Approve everything line first; Allow applies and Don't allow leaves the task; the run's user message shows only the task's prompt, with the bridge live and again after an app restart. Security: a direct request with a session's token only raises an approval, another slot's bridge answers that token with 401, and any `Origin` gets 403. All passed on 2026-11-17; the push for a scheduled run's approval was not checked, since the simulator has no real APNs delivery. Wake-ups, on all six harnesses: a one-shot set 1–2 minutes ahead arrives as `Wake-up: <label>` and the agent answers; `every 2` fires twice, then `cancel_wakeup` stops it. Once each: a wake-up due mid-turn waits for the turn on Grok; a restart past a one-shot's grace delivers it once with its lateness note and fires a repeating one once; archiving drops the arming at once and the wake-up at its time, undelivered; YOLO stores a command wake-up without a card, ask mode shows the card and Allow schedules it; a `byMode` wake-up asks at fire time after its session leaves YOLO; inline and file output, with the agent reading the file; a task with a command; a `sleep` past the 10-minute timeout is stopped with its child. In the simulator: the chip, its marks and Cancel; the armed mark for a wake-up and a same-session task; `from <task>`; the legacy mark against a pre-wake-up bridge; the read-only task command. All passed on 2026-11-24, when wake-ups still waited for the turn on every harness; a wake-up due mid-turn steering into it on Claude Code, and the one-shot clock mark, are not yet checked live. Agent worktrees, on Claude Code with an orchestrator and two agents, against a clone of a scratch repository: `create_worktree` makes a new branch and checks out a branch that exists only on origin, tracking it; the orchestrator's `list_worktrees` reads "kept: no PR for its branch", then "kept: PR not merged", after the merge "kept: its agent has open work", and once the list is empty "would remove", while a dirty worktree reads "kept: uncommitted changes" and a deleted folder "would forget: its folder is gone"; an agent's own list is not held by its own running turn; the pass at bridge start removes the merged clean worktree (branch kept), forgets the gone one, and keeps the dirty one and the one whose agent has open work, while a missing worktree made with plain `git worktree add` keeps its registration; `remove_worktree` refuses another agent's path, removes the caller's own merged worktree while it has open work, and keeps a dirty one. Passed on 2026-12-12 on Claude Code 2.1.345; no ACP harness was run, since the tools do not depend on the harness. Duties as reminders, on Claude Code and OpenCode: an agent's `in` 2-minute one-off fires into its running turn and is gone from `list_duties` after; with `command`, the item's details carry the result; an agent deletes its own one-off and is refused another owner's; `create_duty` for a reminder the user asked for needs no approval; Sesori's sessions list no `schedule_wakeup` while an outside session does; a bridge database seeded with Sesori's sessions' wake-ups (once, every, daily, with a command) and an outside one turns the first into duties at start and keeps the outside one. All passed live on 2026-12-19 (duties-replace-wakeups step 7 and its rerun, sandbox bridge, Claude Code 2.1.353 and OpenCode 2.6.4 on the default model): an agent's own `in` one-off fires into its running turn and is gone from its `list_duties` afterwards; a command one-off carries its output; a user-asked reminder becomes Sesori's one-off with no page; seeded wake-ups are adopted once with the outside one kept. The blank-label "Reminder" mapping is covered only by `wake_up_adoption_service_test.dart`, since the old tool refuses a blank label. A command wake-up still waiting for Allow is not kept across a restart: approvals live in memory, so the restart drops it (this predates duties); only an Allow given before adoption is tested. |
| L4 Extended | No additional coverage. |
| L5 Full | No additional coverage. |

## Exploration Guidance

Vary the token (missing, wrong scheme, unknown, minted but unbound, bound to a deleted session), the Host header
(`localhost`, another port, a public name) and the body size around 1 MiB. Page a transcript of a long same-session
task to its start and compare it with the app's view of the session. Use fixture tasks and prompts only.

## Material Failure Signals

- The endpoint answers on a non-loopback address, or accepts a request carrying `Origin` or a foreign `Host`.
- A token appears in argv, a URL, a log line, a harness config file or the agent's environment, or a Claude
  `--mcp-config` file outlives its launch handshake.
- A user's own MCP server stops loading in a Sesori-started session, or a session resumed in the harness's own CLI
  still has `sesori_bridge`.
- An unknown or pre-restart token gets anything but 401, or an unbound token reads any task data.
- A call resolves to the wrong session or another plugin's session.
- A transcript page repeats or drops a message, or a read starts a harness or fails on an archived session.
- The run note shows in the app, reaches a command's arguments, or reaches a harness that has no Sesori server.
- A proposal changes a task before the user allows it, YOLO answers it, Allow applies a change after the user edited
  the task, or the request text omits the Approve everything warning.
- Allowing a stale request shows a failure alert, reloads the chat ("Getting everything ready…"), or leaves the next
  waiting request unopened.
- Transcript text, a prompt or tool arguments show up in bridge logs.
- A check-in reaches an agent or an archived profile, lands in quiet hours, or check-ins and work-loop wakes pass the
  daily cap together.
- A wake-up of Sesori's sessions fires as a wake-up, is adopted twice, runs its command twice across the adoption, or
  an outside session's wake-up is adopted.
- A check-in's digest names a list that is moving, misses a block that waits on Sesori, lists another profile's
  items, or passes 15 lines; or `list_work` prints an item's summary.
- A page submit after another surface's settles the page again or sends a second notice, an archived session's page
  accepts answers, or a reference line inside a user's note links the notice to another page.
- What Sesori or an agent was sent while its harness was signed out, not installed, outdated or turned off stays
  unsent after that harness is ready again, or arrives twice.
- A wake-up fires twice for one occurrence, fires inside a running turn on a harness that would stop it or in a
  scheduled run's session, lands while a question or permission waits on the user, reaches an archived session, or is
  cancelled by another session.
- A one-time wake-up's or task's row mark shows the repeat glyph with "next" against a bridge that reports `repeats`,
  or a repeating one shows the clock.
- A one-shot wake-up whose command ran while its harness was signed out never reaches the session after the sign-in, or
  reaches it twice.
- A wake-up command runs without the user's Allow outside Approve everything, runs twice for one time, runs for an
  archived session, outlives its 10-minute limit, or its output is readable by other users or kept past seven days.
- A session stays armed after its last wake-up is gone or its task stops continuing in it, or an older bridge's
  session reads as not armed instead of unreported.
- A tool outside the token's groups is listed or runs.
- A computer whose 1.x config turned the tools off, all or by group, gets fewer tools than others.
- An `agents` tool runs for a session Sesori does not run, an agent creates, resumes, retires, merges or moves agents,
  or an orchestrator reaches another profile's agent.
- A retired or merged agent still gets messages, work changes, duty items, wake-ups or PR reports, keeps a running
  turn, shows in `list_agents`, or loses its history routes; a duty of a retired agent is lost instead of going to
  Sesori (or, for a merge, to the agent merged into).
- A merge moves work or duties after a failed send, retires the source before the target accepted the handoff, or
  starts in a paused target.
- `move_agent` moves anything before the user approves, after a Reject, or twice for one decision; Sesori can edit
  or withdraw its page; or a moved agent leaves its own skills, instructions or duties behind.
- An agent changes another member's work list, an orchestrator reaches another profile's list, a change Sesori makes
  to an agent's list is never told or is told while the agent is paused, or an agent is told about its own change.
- A blocked item opens before every link resolved, stays blocked after they all resolved, opens after a refusal, or
  its owner is not told when a wait ends; a block on an already completed item, a settled To-do or page, or a past
  time is taken; an agent's item links a page or To-do not filed for it; a withdrawal unblocks an item;
  `get_work_item` shows no answers under a settled page wait, or answers from another profile's page.
- An item about the user's answer completes without a line, completes only some of `item_ids`, can be deleted, or goes
  along with an agent that retires, merges or moves; or that move opens an item that waits on it, or leaves one
  waiting for good.
- A duty fires twice for one due time, adds no item or more than one, sends a notice to a paused owner or none to a
  running one, stops firing after its owner is deleted, or holds up a 1.x scheduled task due on the same pass.
- An agent creates a duty for another owner, reassigns a duty, or changes or deletes one it does not own;
  `GET /calendar` lists another profile's duties or a fire the timer would not make.
- A fired one-off duty stays listed or takes its item with it; an agent's one-off fires in quiet hours, or Sesori's
  one-off or a recurring duty waits them out; a duty's notice waits for the turn on a harness that steers.
- A relative one-off fires at another minute than now plus N rounded up, is refused across a clock change, or keeps
  its old zone after an edit; a duty's `command` is taken on a script duty, runs in another folder than its owner's,
  runs twice for one fire, or runs again after a restart that came after its claim.
- A 1.x task keeps running as a task after setup or after a v1.16 app makes it, stays listed in a v1.16 app once
  adopted, becomes a duty before setup or twice, loses its prompt text or a command whose folder is still there, runs
  its command in another checkout, is adopted on when it asked before acting and predates setup, or fires a skipped
  overdue run at once; a command duty runs its command twice
  at once, holds up the pass, or waits on its notice; or Sesori never hears about the adopted duties or hears about them
  again after the notice was stamped.
- A duty's script runs twice at once, holds up the pass, runs without its state folder or id, fires on blank output
  or a failure, or Sesori hears about a failing script other than once per three failures after a success; a run
  that failed offline counts as a failure, or its duty runs more than once when the computer is back online.
- An agent's wakes while the computer is offline raise an `agentStalled` notice.
- Another server's tool is marked as Sesori's, or a marked call loses its mark after history load.
- An outcome notice stops a running turn, lands while a question or permission waits on the user, waits for the turn
  to end after that question or permission is answered on a harness that steers, reaches an archived session, shows
  as the user's own message, or moves the session's last user message time.
- The cleanup pass or `remove_worktree` removes a worktree with uncommitted changes, an ignored `.env`-like file the
  main checkout lacks or has with other content, commits on no branch, commits
  past the merged PR's head or no merged PR, or one `create_worktree` did not make; deletes a branch; runs a repo-wide
  `git worktree prune`; or forces a removal git refused. Or the automatic pass removes the worktree of an agent that
  is not retired while that agent is working, paused or has open work. `remove_worktree` skips those agent checks for
  its own caller, and the pass may remove a retired agent's worktree with open work still on its list. Or the pass or
  `remove_worktree` removes a worktree another non-retired agent's session works in, also after that agent moved to
  another profile, or keeps it after that agent retired.

- A session that may not use an added server gets its tools or an answer from it, a tool that is off is listed or
  runs, a call runs twice, or an added server's text reads like Sesori's own words or a notice.
- An address, a key, or a call's inputs or answer of an added MCP server appears in the log or in an error to an agent.

## Known Limitations

- No kept notice goes out twice. Right before its send it moves to the group `kept_notices_given`, and back only when the
  harness surely has none of it: the send was refused, a Stop dropped it, or the harness failed before its agent read it.
  That last one goes out again when a harness becomes ready, in the agent's new session if it moved meanwhile. One whose
  send ended unclear (a timeout, a harness error), or that waited unread in the harness when the bridge was killed or crashed, is not
  sent again, and the ones behind it go on once the running turn ends. Sesori is told instead, see "may not have
  received a message" above.
- The notice that the user added an MCP server is not kept: agents find the service in their brief and `list_added_tools`.
- A harness that is signed in but fails to start counts as ready. A kept notice it surely never got, such as one refused
  before the send reached it, waits for the next kept notice of that session, a harness becoming ready or a bridge
  restart. One handed to the harness whose send then failed with a server error or no status is not sent again, as the
  harness may have it.
- A kept notice whose turn ends because its agent is moving to another harness can still start a turn in the old
  session before the new one exists.
- Only Claude Code, Codex, Pi, Oh My Pi, Grok, GitHub Copilot, Antigravity, Cursor, OpenCode, eligible Hermes and DeepSeek (adapter 0.3.0 and newer) inject the server, as
  recorded in [harness capabilities](../HARNESS_CAPABILITIES.md).
- Hermes 1.0.7 and older lose the profile's own MCP servers in a session given Sesori's
  ([hermes-agent#143502](https://github.com/NousResearch/hermes-agent/issues/143502)), so there Hermes is eligible only
  while its active profile (`HERMES_HOME`, `active_profile`) has no enabled `config.yaml` `mcp_servers` (with the
  managed `HERMES_MANAGED_DIR` or `/etc/hermes` overlay merged on top) and no enabled Agent Plugin with `mcp.json`
  servers, and project plugins (`HERMES_ENABLE_PROJECT_PLUGINS`) are off. Otherwise, or when the config cannot be
  read, Hermes is left out of Sesori setup, `list_harnesses` and `create_agent`, its new sessions get no server, a
  Sesori profile on it does not start, and its scheduled runs get no tool note. The check runs again at each setup,
  listing, agent creation, new session and session load; a resident session keeps its server until it is loaded
  again, and that load sends none. `HermesPluginDescriptor.sessionMcpKeepsProfileServersVersion` (1.0.8)
  and newer skip the check: such a session must reach both Sesori's tools and the profile's own.
- Sesori tool marks are checked only by mapper tests. OpenCode's names and code-mode `execute` record and Oh My Pi's
  direct tool name are read from harness source, not a live run, and GitHub Copilot's calls are not marked (see
  [harness capabilities](../HARNESS_CAPABILITIES.md)). Antigravity's live mark was seen on 1.5.2. Its title names no
  server, so only a title whose rest after `sesori_bridge_` is exactly one of Sesori's tool names (`sesoriToolNames`)
  is marked. A user or repository server named `sesori_bridge`, or one whose name and tool join into such a title, is
  still marked as Sesori's. The mark is for display only; approvals go by session.
- OpenCode older than 2.2.0, including OpenCode 1, has no client-MCP socket: its sessions get no tools, and its
  running plugin reports so through `SesoriToolsPluginApi`, so its scheduled runs get no tool note either.
- On OpenCode, the socket rides an experimental endpoint and carries no MCP `instructions`. A folder idle for an hour lets its socket go, so the first step of a turn started
  from OpenCode's own app in it can miss the tools. With the shared service, an OpenCode restart longer than
  5 seconds brings the tools back only with the next Sesori request.
- `update_task` and the scheduled-run note ask agents to leave out every field they are not changing, but a model
  that fills every schema field (seen with the OpenAI-compatible test provider through Claude Code and Copilot) can
  still send a whole `schedule` object when only the prompt should change. The request lists every field that
  differs from the task, so the user sees such a change before allowing.
- On Claude Code, a session's server keeps the token it launched with until the process exits or is reaped; a
  resumed process gets a new one. Claude keeps a per-server MCP log folder (`mcp-logs-sesori-bridge`) in its cache.
- On Pi, the token stays in the process's initial environment block, which only the same OS user can read.
- Copilot asks its own permission before each proposing tool, so an unattended Copilot run that proposes a change
  waits for the user twice. Grok's and Cursor's own prompts for a Sesori tool are answered by the plugin.
- Tokens are not revoked when a harness process exits; they live until the bridge stops.
- Agent lifecycle tools accept rare gaps: a message from an agent to Sesori still waiting when it is retired is
  dropped; a merge is not resumed after a bridge restart (Sesori calls `merge_agent` again); a move whose file move
  fails after the database moved keeps the database moved and names the file; a crash between claiming a move
  decision and the move leaves nothing moved and Sesori untold; a message the agent sent before a move reaches the
  target profile's Sesori. Retiring is final: there is no un-retire.
- OpenCode, Antigravity and Hermes have no skill seam, so `get_guide` is their only guide path.
- A bridge restart drops waiting task requests; the phone's modal for one then fails to reply. Pages are kept in the
  bridge database and survive it. It also drops an outcome
  notice still waiting for its session to go quiet.
- Agents cannot delete tasks or change a task's project, harness, agent, fast mode or worktree.
- A command's kill reads the process table once, after stopping the shell, so a process its child forks in that
  moment can outlive it. A command a shutdown kills loses that time's notice, and a task run's prompt; the run stays
  started with no session. Windows `cmd.exe` quoting and `taskkill /T` are not covered by tests.
- `get_task` and `list_tasks` cover tasks not yet done; a finished one-off task is not listed.
- The app cannot cancel or pause a duty, so the user asks Sesori to stop a reminder an agent set. A duty's command
  folder is stored when the command or owner is set (`move_agent` keeps the session and that folder): once the folder
  is no longer available, for example after Sesori removed that worktree, the command fails and its error lands in the
  item's details until `update_duty` sets it again. Scheduled duties repeat at most hourly (script duties can run
  every minute); an `every` wake-up under an hour that Sesori's sessions had becomes hourly.
- `list_outside_sessions` sees only what the catalog holds: a session started since the last import appears only after
  a rescan, and a session the user has open in a terminal or IDE reads as idle unless the bridge itself runs its turn.
  `create_agent_from_session` cannot tell whether the session is still open there; the tool tells Sesori to ask the
  user to close it first, since two writers to one harness session can diverge.
- The ACP release relies on the agent reconnecting a session's servers when a `session/load` changes their config.
  Oh My Pi 19.4.9 and Grok 1.0.30 were checked live: both relist with a fresh token, and both keep the old list on a
  reload with the same one. GitHub Copilot 1.0.124 was checked live: it refuses the reload, and after the close and
  second load it relists. Antigravity 1.5.29 is not checked: it advertises `session/close`, so a refused reload takes the same close-and-load
  path, but if it keeps the old servers, the notice's turn runs on the old tool list. An agent that keeps a loaded session's
  servers keeps its old tool list.
- The OpenCode v2 socket swap was checked live once on OpenCode 2.4.6, driving `V2SesoriToolsService` with a stub
  grant and MCP server rather than a full bridge: a folder socket opened on a pre-setup grant was swapped, the
  release answered `released` once the new socket listed, a second release answered `notHeld`, and the notice turn
  called `get_brief` on a fresh call grant. The busy and in-flight-call checks, a failed listing and the stale-grant
  drop are unit-tested only.
- On Claude Code, Pi, Codex and the ACP harnesses, a process or session that holds work for the whole wait (a
  long-running dev server, a recurring ScheduleWakeup, an ACP sub-agent) gets the takeover notice on its old tool
  list; it relists once a turn end or a quiet minute finds it free.
- The opening notice is delivered at least once: a bridge crash after the harness accepted it but before
  `pending_opening_notice` is cleared sends it again at startup. The window is one database write wide and the repeat
  is harmless, so no delivery id is stored to deduplicate it.
- Agent worktree cleanup removes only worktrees made with `create_worktree`, and only after their PR merged. A worktree
  whose PR closed without merging, or that never got one, stays until a later phase adopts those, as do worktrees made
  any other way. Merged branches stay too. An agent handed new work within the hour after its list emptied can lose
  a merged worktree it no longer needs; it makes a new one or checks the branch out again.

## Harness Scope

The endpoint and tools are harness-neutral and live in `bridge/app`. Injected: Claude Code (`bridge/sesori_plugin_claude`, `ClaudeLaunchSpec`), Pi (`bridge/sesori_plugin_pi`,
`piRpcStartupExtensionSource`, `PiSessionProcessRepository`), Codex (below), and Oh My Pi, Grok, GitHub Copilot and Cursor through the shared ACP seam
(`bridge/sesori_plugin_acp`, `AcpAgentApi` and `AcpPlugin`).

- Codex: per-thread `config` on `thread/start`, `thread/resume` and `thread/fork` (`CodexSessionService`,
  `CodexAppServerApi`), never process-wide `-c`. An already-loaded thread keeps the token it was loaded with; the
  bridge and its app-server restart together.
- OpenCode: one client-MCP WebSocket per folder in use (`V2SesoriToolsService`, `OpenCodeV2Api.connectClientMcp`,
  `SesoriBridgeMcpApi`), relaying JSON-RPC to the endpoint. `initialize` and `tools/list` use one unbound token per
  socket; each `tools/call` uses its root session's own token: the plugin walks the `_meta`
  `ai.opencode/sessionID` session's `parentID` up to the root, so a subagent acts as its root, and binds the token on
  the root's first call. A call without a session id gets a tool error. Sockets open on
  session activity, before a Sesori prompt or command (waiting up to 5 seconds for the listing), and for every loaded
  folder when the event stream reconnects; they close on bridge shutdown or after an hour without activity.
  Covered by `v2_sesori_tools_service_test.dart` and the descriptor's 2.2.0 version gate.

## Related Coverage and Sources

- [Scheduled tasks](scheduled-tasks.md), [MCP management](mcp-management.md),
  [Session history and recovery](session-history-and-recovery.md).
- Bridge: `SesoriMcpServer` (`foundation/`), `SesoriMcpRequestDispatcher` and the in-app tool groups
  (`ScheduledTaskToolGroup`, `PageToolGroup`, `WakeUpToolGroup` in `routing/sesori_mcp/groups/`) behind the
  `SesoriToolGroup` contract in `bridge/sesori_tool_interface`, `SesoriMcpAccessService`, `ScheduledTaskAgentService`,
  `ScheduledTaskChangeDescriptionBuilder`, `AgentApprovalRepository`,
  `SesoriMcpGrantRepository` and `BridgeSesoriMcpAccessImpl` under `bridge/app/lib/src/`, with tests under
  `bridge/app/test/bridge/sesori_mcp/` (`goldens/tools_list.json` pins the exact `tools/list` text). Pages: `AgentPageService`, `AgentPageRepository`,
  `AgentPageAnswerNoticeBuilder` and the `/page` and `/page/submit` handlers. Wake-ups: `SessionWakeUpService`,
  `SessionWakeUpRepository`, `SessionWakeUpDescriptionBuilder`, `WakeUpCommandDescriptionBuilder`,
  `ScheduledCommandService`, `ScheduledCommandRepository`, `ShellCommandApi`, `SessionWakeUpTimerListener`, `readLocalTimeZone`, the
  projection in `SessionViewService` and `CancelSessionWakeUpHandler`;
  plan in [.plan/completed/session-wakeups/PLAN.md](../../.plan/completed/session-wakeups/PLAN.md). Tool groups:
  `BridgeSesoriToolHostImpl`, `SesoriToolRecordRepository`, `ToolGroupApprovalService`, `SesoriSkillBundleStorage`
  and `SesoriSkillBundleListener`; the PR monitor group is in `bridge/sesori_tool_pr_monitor`. The app side is in
  [questions and permissions](questions-and-permissions.md#agent-question-pages).
- Plugin contract: `SesoriMcpAccess` and `SesoriMcpLaunch` in `bridge/sesori_plugin_interface`.
- Agents: `AgentToolGroup` (`routing/sesori_mcp/groups/agents/`), `SesoriAgentService`, `LearningRepository`,
  `SesoriAgentRepository` and `GetAgentsHandler`. Messages: `MessageToolGroup` (`routing/sesori_mcp/groups/messages/`),
  `SesoriMessageService` and `SesoriMessageRepository`, with
  `sesori_message_service_test.dart`. Work lists: `WorkToolGroup` (`routing/sesori_mcp/groups/work/`),
  `WorkListService`, `WorkListRepository` and `GetAgentWorkHandler`, with `work_list_service_test.dart`.
  Duties: `DutyToolGroup` (`routing/sesori_mcp/groups/duties/`), `DutyService`, `DutyRepository`,
  `GetCalendarHandler` and `ScheduledTaskTimerListener`, with `duty_service_test.dart`,
  `scheduled_task_timer_listener_test.dart` and `sesori_duties_migration_test.dart`. Script duties:
  `DutyScriptService`, `DutyStateRepository` and `ScheduledCommandService.runForResult`, with
  `duty_script_service_test.dart` (one test runs a real POSIX shell). Adopting pre-pivot tasks:
  `LegacyTaskAdoptionService`, called by `SesoriSetupService`, at start and on every task change, with
  `legacy_task_adoption_service_test.dart`. Adopting Sesori's sessions' wake-ups: `WakeUpAdoptionService`, run at
  start in `_recoverSesori` and on a session takeover, with `wake_up_adoption_service_test.dart`.
  Learning: `LearningToolGroup` (`routing/sesori_mcp/groups/learning/`), `LearningService`, `LearningRepository`,
  `GetAgentSkillsHandler`, `GetSkillsHandler` and `UnshareSkillHandler`, with `learning_service_test.dart` (scope and
  profile filtering, edit rights, attach, share and Undo, the caps, the notice, the index and all three routes) and
  `learning_repository_test.dart` (round trip, a hand-written and a broken file, no path traversal, the 8 KB cap).
  Agent worktrees: `AgentWorktreeService`, `AgentWorktreeCleanupCalculator`, `AgentWorktreeCleanupService` (started
  by `ScheduledTaskTimerListener`), `AgentWorktreeRepository`, `WorktreeRepository.removeAgentWorktree` and the PR
  monitor's `GhCliApi.pullRequestForBranch`, with the tests named in the L2 row; plan in
  [.plan/completed/agent-worktrees/PLAN.md](../../.plan/completed/agent-worktrees/PLAN.md).
- Plan: [.plan/completed/sesori-mcp/PLAN.md](../../.plan/completed/sesori-mcp/PLAN.md); agents in
  [.plan/completed/sesori-pivot/PLAN.md](../../.plan/completed/sesori-pivot/PLAN.md).

