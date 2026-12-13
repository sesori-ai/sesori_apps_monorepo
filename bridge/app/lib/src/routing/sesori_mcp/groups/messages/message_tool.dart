import "package:sesori_tool_interface/sesori_tool_interface.dart" show SesoriToolDefinition;

/// The tools Sesori's orchestrator and its agents message each other with.
enum MessageTool({
  required final String wireName,
  required final String description,

  /// Advertised as MCP's `readOnlyHint`.
  required final bool readOnly,

  /// The JSON Schema of the tool's arguments, as MCP's `inputSchema`.
  required final Map<String, Object?> inputSchema,
}) {
  messageAgent(
    wireName: "message_agent",
    readOnly: false,
    description:
        "Send a message to one of your agents. It reaches the agent's running turn where its harness allows, "
        "otherwise once that turn ends. A paused agent takes no messages until it is resumed. Find ids with list_agents. Sesori only. "
        "To hand work over, pass work_item: it lands on the agent's work list in the same call, the message names "
        "it, and the result gives its id so you can block your own wait on it. Use add_work_item with agent_id only "
        "for list edits that need no message. Include the outcome, decisions, limits and how "
        "to check it is done; keep lasting context in the item's details.",
    inputSchema: {
      "type": "object",
      "properties": {
        "agent_id": {"type": "string"},
        "text": {"type": "string", "description": "The message, in up to 16,000 characters."},
        "work_item": {
          "type": "object",
          "description": "The work this message hands over, added to the agent's work list.",
          "properties": {
            "name": {"type": "string", "description": "A short title, up to 200 characters."},
            "summary": {"type": "string", "description": "What done looks like, up to 2,000 characters."},
            "details": {"type": "string", "description": "Anything else worth keeping, up to 16,000 characters."},
            "subtasks": {
              "type": "array",
              "items": {"type": "string"},
              "description": "Steps, in order, each up to 500 characters.",
            },
          },
          "required": ["name"],
          "additionalProperties": false,
        },
      },
      "required": ["agent_id", "text"],
      "additionalProperties": false,
    },
  ),
  messageSesori(
    wireName: "message_sesori",
    readOnly: false,
    description:
        "Send a message to Sesori, your orchestrator: to report, to ask, or to answer its message. It reaches "
        "Sesori's running turn where its harness allows, otherwise once that turn ends. Report what affects another "
        "owner's work, a commitment or a user decision, with its impact; skip routine events. Agents only.",
    inputSchema: {
      "type": "object",
      "properties": {
        "text": {"type": "string", "description": "The message, in up to 16,000 characters."},
      },
      "required": ["text"],
      "additionalProperties": false,
    },
  );

  SesoriToolDefinition get definition =>
      SesoriToolDefinition(name: wireName, description: description, readOnly: readOnly, inputSchema: inputSchema);
}
