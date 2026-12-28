import "package:sesori_tool_interface/sesori_tool_interface.dart" show SesoriToolDefinition;

import "../../../../services/added_mcp_setup_service.dart";

/// The tools agents use the tools of added MCP servers with, and Sesori
/// manages those servers with. A new server never changes this list.
enum AddedTool({
  required final String wireName,
  required final String description,

  /// Advertised as MCP's `readOnlyHint`.
  required final bool readOnly,

  /// The JSON Schema of the tool's arguments, as MCP's `inputSchema`.
  required final Map<String, Object?> inputSchema,
}) {
  listAddedTools(
    wireName: "list_added_tools",
    readOnly: true,
    description:
        "List the tools you can use in other services, such as social media, issue trackers, mail or calendars. The "
        "user added these services (MCP servers) in Sesori and is signed in already. Look here before you say that "
        "you have no access to a service, and before you try its website, API or command line. Returns each tool's "
        "name, description and inputs, for one server or for all. A long list leaves the inputs out; give the "
        "server and the tool to get them.",
    inputSchema: {
      "type": "object",
      "properties": {
        "server": {"type": "string", "description": "Name of one added server. Leave out for all."},
        "tool": {"type": "string", "description": "Name of one tool, to get its inputs."},
      },
      "additionalProperties": false,
    },
  ),
  callAddedTool(
    wireName: "call_added_tool",
    readOnly: false,
    description:
        "Call one tool of a service the user added in Sesori. Take the server, the tool name and the inputs exactly "
        "as list_added_tools gives them. If the inputs are wrong nothing is called, and the error says what to "
        "change.",
    inputSchema: {
      "type": "object",
      "properties": {
        "server": {"type": "string", "description": "Name of the added server"},
        "tool": {"type": "string", "description": "Name of the tool on that server"},
        "arguments": {
          "type": "object",
          "description": "The tool's own inputs, as list_added_tools shows them",
          "additionalProperties": true,
        },
      },
      "required": ["server", "tool"],
      "additionalProperties": false,
    },
  ),
  updateAddedServer(
    wireName: "update_added_server",
    readOnly: false,
    description:
        "Choose which agents of your profile may use a service (MCP server) the user added in Sesori, and say what it "
        "is for. It needs no approval, works at once and shows on the server's page in the user's settings. An agent "
        "that is given one is told. Returns who may use it now. Sesori only.",
    inputSchema: {
      "type": "object",
      "properties": {
        "server": {"type": "string", "description": "Name of the added server"},
        "all_agents": {
          "type": "boolean",
          "description": "true to let you and every agent use it, also ones that join later.",
        },
        "give_to": {
          "type": "array",
          "items": {"type": "string"},
          "description": "Agents to give it to, by id from list_agents; “${AddedMcpSetupService.sesoriId}” is you.",
        },
        "take_from": {
          "type": "array",
          "items": {"type": "string"},
          "description":
              "Agents to take it from, by the same ids. From one that all may use, everyone else who is here now "
              "keeps it, and agents that join later don't get it.",
        },
        "purpose": {
          "type": "string",
          "description":
              "One line on what it is for, in up to ${AddedMcpSetupService.maxPurposeLength} characters, such as "
              "“drafts and scheduling of social posts”. Each agent that may use it reads it in its brief.",
        },
      },
      "required": ["server"],
      "additionalProperties": false,
    },
  );

  SesoriToolDefinition get definition =>
      SesoriToolDefinition(name: wireName, description: description, readOnly: readOnly, inputSchema: inputSchema);
}
