import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show sesoriMcpBriefToolName;
import "package:sesori_tool_interface/sesori_tool_interface.dart" show SesoriToolDefinition;

import "../../../../services/one_off_task_service.dart";
import "../../../../services/outside_session_service.dart";

/// The roster tools Sesori's MCP server offers its orchestrators and agents.
enum AgentTool({
  required final String wireName,
  required final String description,

  /// Advertised as MCP's `readOnlyHint`.
  required final bool readOnly,

  /// The JSON Schema of the tool's arguments, as MCP's `inputSchema`.
  required final Map<String, Object?> inputSchema,
}) {
  getBrief(
    wireName: sesoriMcpBriefToolName,
    readOnly: true,
    description:
        "Who you are in Sesori, your instructions and your open work. Call it when your conversation starts and "
        "again after every compaction, because a compaction drops what the brief told you. Sesori and its agents only.",
    inputSchema: _noArguments,
  ),
  listHarnesses(
    wireName: "list_harnesses",
    readOnly: true,
    description:
        "List the harnesses an agent can run on: the harness id to pass to create_agent, its name, whether it "
        "can start now, and the accounts added for it beside the computer's own login. Pass harness to list only that "
        "one with its models and their efforts, as create_agent, set_agent_model and start_one_off_task take them. "
        "Sesori and its agents only.",
    inputSchema: {
      "type": "object",
      "properties": {
        "harness": {
          "type": "string",
          "description": "A harness id, to list its models too. This can start the harness.",
        },
      },
      "additionalProperties": false,
    },
  ),
  createAgent(
    wireName: "create_agent",
    readOnly: false,
    description:
        "Start a new long-lived agent in your profile, with one conversation of its own that runs with every "
        "action approved, within its brief's limits. Its role becomes its first "
        "instructions, which it reads with get_brief. Create one only after the user approved it on a question page "
        "or asked for it. Sesori only.",
    inputSchema: {
      "type": "object",
      "properties": {
        "name": {
          "type": "string",
          "description": "A short name, unique in your profile, in up to 40 characters. The user sees it.",
        },
        "role": _role,
        "harness": {"type": "string", "description": "A harness id from list_harnesses."},
        "model": {
          "type": "string",
          "description":
              "provider/model as the harness names it; list_harnesses with its harness lists them. The harness's "
              "default when left out. Change it later with set_agent_model.",
        },
        "effort": {
          "type": "string",
          "description": "The model's effort (variant) id; needs model. The model's default effort when left out.",
        },
        "folder": {
          "type": "string",
          "description":
              "An absolute path to the folder the agent works in; Sesori lists it as a project. A new empty "
              "folder of its own when left out.",
        },
        "label": {
          "type": "string",
          "description": "A short tag the user sees beside the name, in up to 40 characters. $_labelContent",
        },
        "account": {
          "type": "string",
          "description":
              "An account id of that harness from list_harnesses, when the user asked for that account. The "
              "computer's own login when left out.",
        },
      },
      "required": ["name", "role", "harness"],
      "additionalProperties": false,
    },
  ),
  startOneOffTask(
    wireName: "start_one_off_task",
    readOnly: false,
    description:
        "Start a separate session of any harness and model for one job, with every action approved. It knows only the "
        "prompt you write, and its final answer comes back to you as a Sesori notice when it is done, so go on with other work or end "
        "your turn; never poll. At most ${OneOffTaskService.maxWorking} work at once on this computer. Sesori and its "
        "agents only.",
    inputSchema: {
      "type": "object",
      "properties": {
        "name": {
          "type": "string",
          "description":
              "A short name for the job, in up to ${OneOffTaskService.maxNameLength} characters. The user sees it.",
        },
        "prompt": {
          "type": "string",
          "description":
              "The whole job: the goal, what you know already, where to look, what not to touch and what the answer "
              "must hold.",
        },
        "harness": {"type": "string", "description": "A harness id from list_harnesses."},
        "model": {
          "type": "string",
          "description":
              "provider/model as the harness names it; list_harnesses with its harness lists them. The harness's "
              "default when left out.",
        },
        "effort": {
          "type": "string",
          "description": "The model's effort (variant) id; needs model. The model's default effort when left out.",
        },
        "folder": {
          "type": "string",
          "description":
              "An absolute path to the folder it works in, shared with whoever else works there. A new empty folder of "
              "its own when left out.",
        },
        "account": {
          "type": "string",
          "description":
              "An account id of that harness from list_harnesses, when the user asked for that account. The "
              "computer's own login when left out.",
        },
      },
      "required": ["name", "prompt", "harness"],
      "additionalProperties": false,
    },
  ),
  listAgents(
    wireName: "list_agents",
    readOnly: true,
    description:
        "List the agents in your profile, oldest first: id, name, label, harness, account, whether paused, and "
        "whether out of usage or failed in the last turn. Sesori only.",
    inputSchema: _noArguments,
  ),
  updateAgent(
    wireName: "update_agent",
    readOnly: false,
    description:
        "Rename an agent of your profile, change its label, or both; leave out what stays. The user sees the change "
        "once your turn ends. Find ids with list_agents. Sesori only.",
    inputSchema: {
      "type": "object",
      "properties": {
        "agent_id": {"type": "string"},
        "name": {
          "type": "string",
          "description": "Its new short name, unique in your profile, in up to 40 characters.",
        },
        "label": {
          "type": "string",
          "description": "Its new short tag beside the name, in up to 40 characters. $_labelContent",
        },
      },
      "required": ["agent_id"],
      "additionalProperties": false,
    },
  ),
  setAgentModel(
    wireName: "set_agent_model",
    readOnly: false,
    description:
        "Set the model and effort an agent of your profile runs on from its next turn, its duties and notices "
        "included. It replaces what the user last picked in the agent's chat, and a later pick there "
        "replaces it. A running turn keeps its model. With another harness, the agent's running turn stops and it "
        "goes on in a new conversation on that harness, keeping its instructions, skills, duties, work list "
        "and PR watches; its old conversation stays as history. With another account, for example when "
        "the one it runs on fails to sign in, its running turn stops and its next turn runs on that account, in the "
        "same conversation. Model and account can be set together or alone. Find ids with list_agents. Sesori only.",
    inputSchema: {
      "type": "object",
      "properties": {
        "agent_id": {"type": "string"},
        "model": {
          "type": "string",
          "description":
              "provider/model as the harness names it. Required unless harness, account or computer_login is given; "
              "with another harness, the harness's default when left out.",
        },
        "effort": {
          "type": "string",
          "description": "The model's effort (variant) id. The model's default effort when left out.",
        },
        "harness": {
          "type": "string",
          "description": "A harness id from list_harnesses, to move the agent to. Its current one when left out.",
        },
        "account": {
          "type": "string",
          "description":
              "An account id from list_harnesses, of the agent's harness or of the harness given, to put the agent "
              "on. Leave it out, and computer_login too, to keep its current account, or the computer's own login "
              "after a harness move.",
        },
        "computer_login": {
          "type": "boolean",
          "description": "true to put the agent on the computer's own login of its harness instead of an account.",
        },
      },
      "required": ["agent_id"],
      "additionalProperties": false,
    },
  ),
  pauseAgent(
    wireName: "pause_agent",
    readOnly: false,
    description:
        "Pause an agent in your profile: its running turn stops, and it takes no messages and starts no turn until "
        "it is resumed. Work you add to its list and its duties that come due reach it once it resumes. Find ids with "
        "list_agents. Sesori only.",
    inputSchema: {
      "type": "object",
      "properties": {
        "agent_id": {"type": "string"},
        "reason": {"type": "string", "description": "Why, for the agent and the user."},
      },
      "required": ["agent_id", "reason"],
      "additionalProperties": false,
    },
  ),
  resumeAgent(
    wireName: "resume_agent",
    readOnly: false,
    description:
        "Resume an agent in your profile that you or the agent itself paused; one the user paused only they can "
        "resume, from the app. Find ids with list_agents. Sesori only.",
    inputSchema: {
      "type": "object",
      "properties": {
        "agent_id": {"type": "string"},
      },
      "required": ["agent_id"],
      "additionalProperties": false,
    },
  ),
  retireAgent(
    wireName: "retire_agent",
    readOnly: false,
    description:
        "Retire an agent of your profile for good: its turn stops, its pull request watches end, and its duties, "
        "one-offs included, come back to you. It leaves your roster and takes no more messages or work, and its name is "
        "free again; the user can still read its history. Find ids with list_agents. Sesori only.",
    inputSchema: {
      "type": "object",
      "properties": {
        "agent_id": {"type": "string"},
      },
      "required": ["agent_id"],
      "additionalProperties": false,
    },
  ),
  mergeAgent(
    wireName: "merge_agent",
    readOnly: false,
    description:
        "Merge an agent of your profile into another: the first writes a handoff summary, which can take minutes, "
        "and the second gets it with the first's transcript. Then the first's open work and duties go to the "
        "second, and the first is retired as retire_agent does. This returns at once; you get a notice with the "
        "outcome, and a failed handoff changes nothing. To fold in an outside session, make it an agent with "
        "create_agent_from_session, then merge that agent. Find ids with list_agents. Sesori only.",
    inputSchema: {
      "type": "object",
      "properties": {
        "agent_id": {"type": "string", "description": "The agent to merge and retire."},
        "into_agent_id": {"type": "string", "description": "The agent that takes over its conversation."},
      },
      "required": ["agent_id", "into_agent_id"],
      "additionalProperties": false,
    },
  ),
  listProfiles(
    wireName: "list_profiles",
    readOnly: true,
    description:
        "List every Sesori profile on this computer, oldest first, archived ones too: its id, name and whether "
        "archived, marking yours. Pass an id to move_agent. Sesori only.",
    inputSchema: _noArguments,
  ),
  moveAgent(
    wireName: "move_agent",
    readOnly: false,
    description:
        "Ask the user to move an agent of your profile to another profile. This files a page in your inbox and "
        "moves nothing yet; you get a notice once they approve or reject it, and you cannot change or dismiss that "
        "page. On approval the agent leaves your roster with its conversation, work, duties, instructions and the "
        "skills only it loads; skills it shares stay here, without it. Find ids with list_agents and list_profiles. "
        "Sesori only.",
    inputSchema: {
      "type": "object",
      "properties": {
        "agent_id": {"type": "string"},
        "to_profile_id": {"type": "string", "description": "The profile to move it to, from list_profiles."},
      },
      "required": ["agent_id", "to_profile_id"],
      "additionalProperties": false,
    },
  ),
  listOutsideSessions(
    wireName: "list_outside_sessions",
    readOnly: true,
    description:
        "List the newest sessions on this computer that no Sesori orchestrator or agent owns: the ones the user "
        "started in a terminal, an IDE or the older Sesori app, on any harness. Each has its session id, harness, "
        "folder, title, last activity and whether it is running. Sessions reach this list through Sesori's imports; "
        "pass rescan when one the user means is missing. Sesori only.",
    inputSchema: {
      "type": "object",
      "properties": {
        "harness": {"type": "string", "description": "Only sessions of this harness id (see list_harnesses)."},
        "folder": {
          "type": "string",
          "description":
              "Only sessions of the project in this absolute folder, or in this folder or under it, such as "
              "a worktree the list showed.",
        },
        "limit": {
          "type": "integer",
          "minimum": 1,
          "maximum": OutsideSessionService.maxLimit,
          "description": "At most this many, ${OutsideSessionService.defaultLimit} when left out.",
        },
        "rescan": {
          "type": "boolean",
          "description":
              "Import the sessions every harness has started since the last import first. Slower, so only when "
              "a session the user means is missing.",
        },
      },
      "additionalProperties": false,
    },
  ),
  createAgentFromSession(
    wireName: "create_agent_from_session",
    readOnly: false,
    description:
        "Hand a session from list_outside_sessions to a new long-lived agent in your profile: the session itself "
        "becomes the agent's one conversation, so it keeps everything said so far, on the session's own harness, "
        "folder and model, with every action approved from now on, within its brief's limits. Its role becomes its "
        "first instructions. This can't be undone yet, not even by retiring the agent. So first tell the user in one "
        "or two plain sentences that the session becomes the agent's from then on, that the agent works without asking "
        "for each action, that this can't be undone yet, and how to go on with it in a terminal. Call this only once "
        "they clearly agreed after that, whatever they asked for before, and closed the session in their terminal or "
        "IDE, since both would write to it. If they only want to go on with it by hand, tell them how instead. A "
        "Claude Code session resumes with claude --resume in its folder, picked from the list; the session_id is "
        "Sesori's own and doesn't work there. For any other harness, say that you don't know whether the session can "
        "be opened in a terminal. Retire an agent that has the session before the user goes on with it there. Sesori "
        "only.",
    inputSchema: {
      "type": "object",
      "properties": {
        "session_id": {"type": "string", "description": "A session id from list_outside_sessions."},
        "name": {
          "type": "string",
          "description": "A short name, unique in your profile, in up to 40 characters. The user sees it.",
        },
        "role": _role,
        "label": {
          "type": "string",
          "description": "A short tag the user sees beside the name, in up to 40 characters. $_labelContent",
        },
      },
      "required": ["session_id", "name", "role"],
      "additionalProperties": false,
    },
  ),
  createWorktree(
    wireName: "create_worktree",
    readOnly: false,
    description:
        "Make a git worktree to work in, under Sesori's worktrees folder, and get its path. An existing branch, local "
        "or fetched from origin, is checked out there; a new one starts at base, or at the freshly fetched default "
        "branch. Sesori removes it once its branch's pull request merged, it is clean and your work is done. Don't "
        "use git stash in it: all worktrees of a repository share one stash list. Sesori and its agents only.",
    inputSchema: {
      "type": "object",
      "properties": {
        "folder": {
          "type": "string",
          "description": "An absolute path to the git repository. The project you work in when left out.",
        },
        "branch": {"type": "string", "description": "The branch to check out or create."},
        "base": {
          "type": "string",
          "description": "The commit, branch or tag a new branch starts at. The default branch when left out.",
        },
      },
      "required": ["branch"],
      "additionalProperties": false,
    },
  ),
  listWorktrees(
    wireName: "list_worktrees",
    readOnly: true,
    description:
        "List the worktrees made with create_worktree, oldest first: branch, path and whether Sesori would remove "
        "it now or keeps it, and why. An agent sees its own; Sesori sees its profile's, or one agent's with "
        "agent_id. Sesori and its agents only.",
    inputSchema: {
      "type": "object",
      "properties": {
        "agent_id": {"type": "string", "description": "Only this agent's worktrees. Sesori only."},
      },
      "additionalProperties": false,
    },
  ),
  removeWorktree(
    wireName: "remove_worktree",
    readOnly: false,
    description:
        "Remove a worktree you made with create_worktree now, instead of waiting for Sesori's hourly cleanup. It "
        "is removed only when it is clean, no other agent's session works in it and its branch's pull request "
        "merged at its HEAD; otherwise it is kept and the reply says why. Its branch stays. Before removing it, "
        "check nothing still works in it. Sesori and its agents only.",
    inputSchema: {
      "type": "object",
      "properties": {
        "path": {"type": "string", "description": "The worktree's path, as create_worktree or list_worktrees gave it."},
      },
      "required": ["path"],
      "additionalProperties": false,
    },
  ),
  pauseSelf(
    wireName: "pause_self",
    readOnly: false,
    description:
        "Pause yourself until Sesori resumes you, only when all your activity should stop: a paused agent takes no "
        "messages. For an ordinary wait, block the item with block_work_item. Agents only.",
    inputSchema: {
      "type": "object",
      "properties": {
        "reason": {"type": "string", "description": "Why, for Sesori and the user."},
      },
      "required": ["reason"],
      "additionalProperties": false,
    },
  );

  SesoriToolDefinition get definition =>
      SesoriToolDefinition(name: wireName, description: description, readOnly: readOnly, inputSchema: inputSchema);
}

const String _labelContent =
    "Say what the agent does, never its model or harness: the app already shows those, and they can change.";

const Map<String, Object?> _role = {
  "type": "string",
  "description":
      "What the agent is for, how it works, and its responsibilities: what it does on its own when something "
      "happens, and what it hands back. Duties only add a schedule or a script to notice work. In up to 4 KB; it "
      "becomes its instructions.",
};

const Map<String, Object?> _noArguments = {
  "type": "object",
  "properties": <String, Object?>{},
  "additionalProperties": false,
};
