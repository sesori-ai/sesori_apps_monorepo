import "package:sesori_tool_interface/sesori_tool_interface.dart" show SesoriToolDefinition;

import "../pages/page_tool.dart";

/// The tools Sesori's orchestrator files questions and To-dos for the user
/// with.
enum InboxTool({
  required final String wireName,
  required final String description,

  /// Advertised as MCP's `readOnlyHint`.
  required final bool readOnly,

  /// The JSON Schema of the tool's arguments, as MCP's `inputSchema`.
  required final Map<String, Object?> inputSchema,
}) {
  fileQuestionPage(
    wireName: "file_question_page",
    readOnly: false,
    description:
        "File a question page in the user's Questions inbox in the Sesori app: for decisions, choices between "
        "options, or input only the user can give. It never blocks you: keep working, and the user's answers "
        "come back to you later as a Sesori notice. The user may submit with some questions unanswered. Until "
        "the user opens the page you can add questions with add_to_question_page, so collect related questions "
        "on one page instead of filing several. The page has the same sections, images, question kinds and "
        "limits as send_page. $pageWritingGuide Only urgent pages notify the user's phone. Sesori only.",
    inputSchema: {
      "type": "object",
      "properties": {
        "title": {"type": "string"},
        "intro": pageIntroSchema,
        "sections": {"type": "array", "items": pageSectionSchema},
        "priority": _prioritySchema,
        "for_agent": _forAgentSchema,
      },
      "required": ["title", "sections"],
      "additionalProperties": false,
    },
  ),
  listQuestionPages(
    wireName: "list_question_pages",
    readOnly: true,
    description:
        "List the question pages waiting for the user in your profile, oldest first, with whether the user has "
        "opened each. Sesori only.",
    inputSchema: {"type": "object", "properties": <String, Object?>{}, "additionalProperties": false},
  ),
  addToQuestionPage(
    wireName: "add_to_question_page",
    readOnly: false,
    description:
        "Add sections and questions to a waiting question page. Refused once the user has opened or answered "
        "it; then file a new page. The limits count the whole page, and question ids stay unique across it. "
        "Find ids with list_question_pages. Write as for file_question_page: short sections, bullets over "
        "paragraphs, one idea per option description. Sesori only.",
    inputSchema: {
      "type": "object",
      "properties": {
        "page_id": {"type": "string"},
        "sections": {"type": "array", "items": pageSectionSchema},
      },
      "required": ["page_id", "sections"],
      "additionalProperties": false,
    },
  ),
  fileTodo(
    wireName: "file_todo",
    readOnly: false,
    description:
        "File a To-do in the user's To-dos in the Sesori app: something only the user can do, such as signing, "
        "paying or logging in. It never blocks you; the user marks it done or says why they can't, and that "
        "comes back to you later as a Sesori notice. Only urgent To-dos notify the user's phone. Sesori only.",
    inputSchema: {
      "type": "object",
      "properties": {
        "title": {"type": "string", "minLength": 1, "description": "Up to 200 characters."},
        "details": {"type": "string", "minLength": 1, "description": "Markdown, up to 16,000 characters."},
        "priority": _prioritySchema,
        "for_agent": _forAgentSchema,
      },
      "required": ["title", "details"],
      "additionalProperties": false,
    },
  );

  SesoriToolDefinition get definition =>
      SesoriToolDefinition(name: wireName, description: description, readOnly: readOnly, inputSchema: inputSchema);
}

const Map<String, Object?> _prioritySchema = {
  "type": "string",
  "enum": ["urgent", "high", "normal", "whenever"],
  "description": "normal by default. urgent notifies the user's phone; use it only when work is blocked on it.",
};

const Map<String, Object?> _forAgentSchema = {
  "type": "string",
  "description":
      "The id of the agent this is for, shown as a tag. Answers still come to you. Find ids with list_agents.",
};
