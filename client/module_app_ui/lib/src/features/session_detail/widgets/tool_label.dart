import "package:sesori_shared/sesori_shared.dart";

import "../../../l10n/app_localizations.dart";

/// The label a tool row shows: what one of Sesori's own tools did once it
/// completed (until then `Sesori › tool`, beside the row's status), an MCP
/// tool as `server › tool`, OpenCode's code mode in words, or any other tool's
/// name as the harness gave it.
String toolLabel({required AppLocalizations loc, required MessagePartTool part}) {
  final sesoriTool = part.sesoriTool;
  if (sesoriTool != null) {
    return part.state.status == ToolStatus.completed
        ? _sesoriToolLabel(loc: loc, tool: sesoriTool, detail: part.sesoriDetail)
        : loc.sesoriToolCalling(_inWords(name: sesoriTool));
  }
  if (part.tool.isEmpty) return loc.sessionDetailToolUnknown;
  if (part.tool == _codeModeTool) {
    return switch (part.state.status) {
      ToolStatus.running => loc.sessionDetailWorking,
      ToolStatus.completed || ToolStatus.error => loc.sessionDetailToolRanScript,
      ToolStatus.pending || ToolStatus.cancelled || ToolStatus.unknown => loc.sessionDetailToolRunScript,
    };
  }
  final mcp = parseMcpToolName(name: part.tool);
  return switch (mcp) {
    null => part.tool,
    (server: null, :final tool) => _inWords(name: tool),
    (:final String server, :final tool) => "${_inWords(name: server)} › ${_inWords(name: tool)}",
  };
}

/// Splits a harness's name for an MCP tool into its server and tool, for
/// display only: Claude, Codex, DeepSeek, Pi and Hermes write
/// `mcp__server__tool`, Grok `server__tool`, code-mode calls `server.tool`,
/// and Oh My Pi `mcp__server_tool`, whose server cannot be told apart from
/// its tool. Null for a name in none of these forms. OpenCode and Antigravity
/// write `server_tool`, which reads the same as a built-in tool's name, so
/// those stay as the harness wrote them.
({String? server, String tool})? parseMcpToolName({required String name}) {
  final isMcp = name.startsWith(_mcpPrefix);
  final rest = isMcp ? name.substring(_mcpPrefix.length) : name;
  final split = rest.indexOf("__");
  if (split > 0 && split + 2 < rest.length) return (server: rest.substring(0, split), tool: rest.substring(split + 2));
  if (isMcp) return rest.isEmpty ? null : (server: null, tool: rest);
  final dot = rest.indexOf(".");
  if (dot > 0 && dot + 1 < rest.length) return (server: rest.substring(0, dot), tool: rest.substring(dot + 1));
  return null;
}

/// OpenCode's code-mode tool: a script that calls other tools. Its bare name
/// says nothing to the user.
const _codeModeTool = "execute";

const _mcpPrefix = "mcp__";

String _inWords({required String name}) => name.replaceAll("_", " ");

/// Specific labels for the Sesori tools a transcript shows most; the rest
/// read as "Used Sesori: `tool in words`".
String _sesoriToolLabel({
  required AppLocalizations loc,
  required String tool,
  required SesoriToolDetail? detail,
}) => switch (tool) {
  "message_agent" => switch (detail) {
    SesoriToolDetailMessageAgent(:final agentName) => loc.sesoriToolMessagedAgent(agentName),
    null ||
    SesoriToolDetailShareSkill() ||
    SesoriToolDetailWatchPr() ||
    SesoriToolDetailFiledQuestionPage() ||
    SesoriToolDetailCreatedDuty() ||
    SesoriToolDetailStartedOneOffTask() ||
    SesoriToolDetailUnknown() => loc.sesoriToolMessagedAnAgent,
  },
  "message_sesori" => loc.sesoriToolMessagedSesori,
  "send_page" => loc.sesoriToolSentPage,
  "file_question_page" => switch (detail) {
    SesoriToolDetailFiledQuestionPage(:final title) => loc.sesoriToolFiledNamedQuestionPage(title),
    null ||
    SesoriToolDetailMessageAgent() ||
    SesoriToolDetailShareSkill() ||
    SesoriToolDetailWatchPr() ||
    SesoriToolDetailCreatedDuty() ||
    SesoriToolDetailStartedOneOffTask() ||
    SesoriToolDetailUnknown() => loc.sesoriToolFiledQuestionPage,
  },
  "file_todo" => loc.sesoriToolFiledTodo,
  "create_duty" => switch (detail) {
    SesoriToolDetailCreatedDuty(:final name) => loc.sesoriToolCreatedNamedDuty(name),
    null ||
    SesoriToolDetailMessageAgent() ||
    SesoriToolDetailShareSkill() ||
    SesoriToolDetailWatchPr() ||
    SesoriToolDetailFiledQuestionPage() ||
    SesoriToolDetailStartedOneOffTask() ||
    SesoriToolDetailUnknown() => loc.sesoriToolCreatedDuty,
  },
  "create_agent" || "create_agent_from_session" => loc.sesoriToolCreatedAgent,
  "set_agent_model" => loc.sesoriToolSetAgentModel,
  "watch_pr" => switch (detail) {
    SesoriToolDetailWatchPr(:final pr) => loc.sesoriToolWatchingPrNumber("$pr"),
    null ||
    SesoriToolDetailMessageAgent() ||
    SesoriToolDetailShareSkill() ||
    SesoriToolDetailFiledQuestionPage() ||
    SesoriToolDetailCreatedDuty() ||
    SesoriToolDetailStartedOneOffTask() ||
    SesoriToolDetailUnknown() => loc.sesoriToolWatchingPr,
  },
  "reply_on_pr" => loc.sesoriToolRepliedOnPr,
  "schedule_wakeup" => loc.sesoriToolScheduledWakeup,
  "get_brief" => loc.sesoriToolReadBrief,
  _ => loc.sesoriToolUsed(_inWords(name: tool)),
};
