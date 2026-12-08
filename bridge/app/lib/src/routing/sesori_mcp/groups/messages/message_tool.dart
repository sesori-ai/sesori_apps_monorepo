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
        "otherwise once that turn ends, and waits while the agent is paused. Find ids with list_agents. Sesori only.",
    inputSchema: {
      "type": "object",
      "properties": {
        "agent_id": {"type": "string"},
        "text": {"type": "string", "description": "The message, in up to 16,000 characters."},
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
        "Sesori's running turn where its harness allows, otherwise once that turn ends. Agents only.",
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
