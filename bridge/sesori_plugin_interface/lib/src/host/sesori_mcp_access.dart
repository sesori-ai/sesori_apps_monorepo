/// The MCP server name every harness sees for Sesori's own tools.
///
/// Lowercase with an underscore, so harnesses that treat `-` and `_` alike or
/// restrict names to `[A-Za-z0-9_-]` all see the same name.
const String sesoriMcpServerName = "sesori_bridge";

/// The agent tool every Sesori agent calls first, so a harness listing it
/// has Sesori's agent tools.
const String sesoriMcpBriefToolName = "get_brief";

/// Every tool Sesori's server can list, `get_guide` included. The bridge
/// asserts that its tool groups offer exactly these when it builds them, so a
/// plugin whose harness cannot tell MCP servers apart can mark only these.
const Set<String> sesoriToolNames = {
  "get_guide",
  sesoriMcpBriefToolName,
  "add_subtask",
  "add_to_question_page",
  "add_work_item",
  "attach_skill",
  "block_work_item",
  "call_added_tool",
  "cancel_wakeup",
  "complete_subtask",
  "complete_work_item",
  "configure_pr_monitor",
  "create_agent",
  "create_agent_from_session",
  "create_duty",
  "create_task",
  "create_worktree",
  "delete_duty",
  "delete_subtask",
  "delete_work_item",
  "dismiss_question_page",
  "file_question_page",
  "file_todo",
  "forget_secret",
  "get_pr_feedback",
  "get_pr_report",
  "get_task",
  "get_task_run_transcript",
  "get_work_item",
  "list_added_tools",
  "list_agents",
  "list_duties",
  "list_harnesses",
  "list_outside_sessions",
  "list_profiles",
  "list_question_pages",
  "list_secrets",
  "list_task_runs",
  "list_tasks",
  "list_todos",
  "list_wakeups",
  "list_work",
  "list_worktrees",
  "remove_worktree",
  "mark_pr_ready",
  "merge_agent",
  "message_agent",
  "message_sesori",
  "move_agent",
  "notify_user",
  "pause_agent",
  "pause_self",
  "pause_task",
  "pr_watch_status",
  "read_skill",
  "reply_on_pr",
  "report_issue",
  "request_added_server",
  "resume_agent",
  "resume_task",
  "retire_agent",
  "run_task_now",
  "run_with_secret",
  "save_secret_from_command",
  "save_skill",
  "schedule_wakeup",
  "send_page",
  "set_agent_model",
  "set_pr_auto_merge",
  "share_skill",
  "start_one_off_task",
  "unblock_work_item",
  "unmark_pr_ready",
  "unwatch_pr",
  "update_added_server",
  "update_agent",
  "update_duty",
  "update_instructions",
  "update_question_page",
  "update_secret",
  "update_subtask",
  "update_task",
  "update_todo",
  "update_work_item",
  "watch_pr",
  "withdraw_secret_run",
  "withdraw_todo",
};

/// Sesori's tool names are snake case: lowercase words joined by single
/// underscores.
final RegExp _sesoriToolNamePattern = RegExp(r"^[a-z][a-z0-9]*(_[a-z0-9]+)*$");

/// The bare Sesori tool name in [qualifiedName], a harness's name for an MCP
/// tool made of the harness's [prefix] for Sesori's server and the tool's own
/// name, such as `mcp__sesori_bridge__` and `send_page`. Null when
/// [qualifiedName] names any other tool. Where the harness puts a single
/// underscore between server and tool, a tool of a server whose own name starts
/// with `sesori_bridge_` reads as Sesori's too.
///
/// An empty [prefix] checks a bare tool name a harness reports apart from its
/// server.
String? sesoriToolNameAfter({required String prefix, required String qualifiedName}) {
  if (!qualifiedName.startsWith(prefix)) return null;
  final name = qualifiedName.substring(prefix.length);
  return _sesoriToolNamePattern.hasMatch(name) ? name : null;
}

/// What one harness launch needs to reach Sesori's MCP server.
///
/// [token] is a per-launch secret. Hand it to the harness only through its
/// process environment or a request header, never in argv or a URL, and never
/// log it. [toString] leaves it out, and [serverName] too: a harness may be
/// given a name of its own per session, which stays out of the logs.
final class const SesoriMcpLaunch({
  required final String serverName,

  /// The streamable-HTTP endpoint on the loopback interface.
  required final String url,

  /// Sent as `Authorization: Bearer <token>`.
  required final String token,

  /// Whether the grant carries Sesori's agent tools: launches minted before
  /// Sesori had a profile do not, so a session they serve that Sesori later
  /// takes over needs a fresh launch to list them.
  required final bool carriesAgentTools,
}) {
  @override
  String toString() => "SesoriMcpLaunch(url: $url)";
}

/// The skills Sesori writes for its tool groups, one per enabled group with a
/// guide, in two layouts of one folder. The paths stay the same while the
/// bridge runs, and the files hold no secrets.
final class const SesoriSkillBundle({
  /// A Claude Code plugin named `sesori`, for `--plugin-dir`: its skills
  /// surface as `sesori:<name>`.
  required final String pluginRoot,

  /// A plain skills folder holding one `sesori-<name>/SKILL.md` per skill.
  required final String skillsRoot,
});

/// Per-launch access to Sesori's MCP server, offered to plugins through
/// `PluginHost.sesoriMcp`.
///
/// A plugin always does two steps: [mint] before it launches the harness, and
/// [bind] once it knows the backend session id. Calls made with an unbound
/// launch are not attributed to any session, so the tools refuse them.
abstract class SesoriMcpAccess() {
  /// A fresh launch identity, or null when it would grant no tool group, as
  /// when the user turned agent tools off and Sesori is not set up. A null result
  /// means: inject nothing.
  SesoriMcpLaunch? mint();

  /// Attributes [launch] to [backendSessionId], the id the harness uses for
  /// the session this launch serves.
  void bind({required SesoriMcpLaunch launch, required String backendSessionId});

  /// Whether a harness completed an MCP connection with [launch]'s token (it
  /// sent `initialize`, then asked for the tools) since the launch was minted
  /// or last passed to [resetConnection]. A harness that also loads same-named servers
  /// from user configuration keeps those when Sesori's fails to load, so only
  /// a confirmed connection shows that a `sesori_bridge` tool is Sesori's.
  bool connected({required SesoriMcpLaunch launch});

  /// Forgets [launch]'s connection before it is handed to the harness again,
  /// as on a session load or resume, so [connected] waits for the harness to
  /// connect anew.
  void resetConnection({required SesoriMcpLaunch launch});

  /// The skills to load beside a launch's tools, or null when there are none:
  /// agent tools are off, or no enabled group has a guide. Read it at each
  /// launch, as [mint].
  SesoriSkillBundle? get skillBundle;
}
