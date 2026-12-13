import "package:sesori_tool_interface/sesori_tool_interface.dart" show SesoriToolDefinition;

/// The tools Sesori's orchestrators and agents keep what they learn with.
enum LearningTool({
  required final String wireName,
  required final String description,

  /// Advertised as MCP's `readOnlyHint`.
  required final bool readOnly,

  /// The JSON Schema of the tool's arguments, as MCP's `inputSchema`.
  required final Map<String, Object?> inputSchema,
}) {
  updateInstructions(
    wireName: "update_instructions",
    readOnly: false,
    description:
        "Replace your own instructions, which get_brief returns, with new text. It only ever changes the caller's "
        "own instructions, never another agent's: to change an agent's instructions, Sesori asks that agent "
        "with message_agent. Keep them to who you are and how you work; put anything else you learn in a skill. "
        "Keep secrets and private user content out of them. Sesori and its agents only.",
    inputSchema: {
      "type": "object",
      "properties": {
        "text": {"type": "string", "description": "Your whole new instructions, in up to 4 KB."},
      },
      "required": ["text"],
      "additionalProperties": false,
    },
  ),
  readSkill(
    wireName: "read_skill",
    readOnly: true,
    description: "Read one of the skills listed in your brief. Sesori and its agents only.",
    inputSchema: {
      "type": "object",
      "properties": {
        "skill_id": {"type": "string"},
      },
      "required": ["skill_id"],
      "additionalProperties": false,
    },
  ),
  saveSkill(
    wireName: "save_skill",
    readOnly: false,
    description:
        "Save something you learned that will help again, as a skill: a new one, or a change to one you may edit. "
        "An agent's new skill is its own and Sesori and the user are told; Sesori's new skill is its own. Keep "
        "secrets and private user content out of it; it may be shared. Sesori and its agents only.",
    inputSchema: {
      "type": "object",
      "properties": {
        "skill_id": {
          "type": "string",
          "description": "The skill to change. Leave it out to save a new skill.",
        },
        "name": {
          "type": "string",
          "description": "A short name, in up to 80 characters. The user sees it.",
        },
        "description": {
          "type": "string",
          "description": "One line on when the skill helps, in up to 300 characters.",
        },
        "text": {
          "type": "string",
          "description": "The skill itself, in Markdown, in up to 8 KB. Don't repeat its name or description in it.",
        },
      },
      "required": ["name", "description", "text"],
      "additionalProperties": false,
    },
  ),
  attachSkill(
    wireName: "attach_skill",
    readOnly: false,
    description:
        "Attach an agent's skill to more agents of your profile, so they load it too, for example when you move "
        "work it helps with to another agent. Sesori only.",
    inputSchema: {
      "type": "object",
      "properties": {
        "skill_id": {"type": "string"},
        "agent_ids": {
          "type": "array",
          "items": {"type": "string"},
          "minItems": 1,
          "description": "Agent ids from list_agents.",
        },
      },
      "required": ["skill_id", "agent_ids"],
      "additionalProperties": false,
    },
  ),
  shareSkill(
    wireName: "share_skill",
    readOnly: false,
    description:
        "Share a skill of your profile with everyone in it: you and every agent load it from then on. The user "
        "sees it and can undo it. Sesori only.",
    inputSchema: {
      "type": "object",
      "properties": {
        "skill_id": {"type": "string"},
      },
      "required": ["skill_id"],
      "additionalProperties": false,
    },
  );

  SesoriToolDefinition get definition =>
      SesoriToolDefinition(name: wireName, description: description, readOnly: readOnly, inputSchema: inputSchema);
}
