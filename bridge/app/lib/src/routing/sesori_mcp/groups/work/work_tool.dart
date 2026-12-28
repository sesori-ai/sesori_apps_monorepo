import "package:sesori_tool_interface/sesori_tool_interface.dart" show SesoriToolDefinition;

const Map<String, Object?> _agentId = {
  "type": "string",
  "description": "Sesori only: the agent whose list to use. Leave it out for your own list.",
};
const Map<String, Object?> _itemId = {"type": "string"};
const Map<String, Object?> _subtaskId = {"type": "string"};

/// The tools Sesori's orchestrator and its agents keep their work lists with.
enum WorkTool({
  required final String wireName,
  required final String description,

  /// Advertised as MCP's `readOnlyHint`.
  required final bool readOnly,

  /// The JSON Schema of the tool's arguments, as MCP's `inputSchema`.
  required final Map<String, Object?> inputSchema,
}) {
  listWork(
    wireName: "list_work",
    readOnly: true,
    description:
        "List the open and blocked items on your work list, or on one of your agents' lists (Sesori only), one line "
        "each: name, id, state, subtask progress, and a blocked item's reason and waits. get_work_item shows an "
        "item's summary and details. include_completed also lists the newest 50 completed items.",
    inputSchema: {
      "type": "object",
      "properties": {
        "agent_id": _agentId,
        "include_completed": {"type": "boolean", "description": "Defaults to false."},
      },
      "additionalProperties": false,
    },
  ),
  getWorkItem(
    wireName: "get_work_item",
    readOnly: true,
    description:
        "Read one work item in full: its summary, details, subtasks, and its block or completion. For an item about a "
        "question page or To-do the user acted on, also what they sent.",
    inputSchema: {
      "type": "object",
      "properties": {"agent_id": _agentId, "item_id": _itemId},
      "required": ["item_id"],
      "additionalProperties": false,
    },
  ),
  addWorkItem(
    wireName: "add_work_item",
    readOnly: false,
    description:
        "Add an item to your work list, or to one of your agents' lists (Sesori only; the agent is told). The work "
        "list is your own record of what you are doing and what is next; it is not the user's To-dos. When an item "
        "has to wait, block it with block_work_item instead of writing ON HOLD, PAUSED or blocked into its name. To "
        "hand an agent new work, use message_agent with work_item instead, so the item and the message go together.",
    inputSchema: {
      "type": "object",
      "properties": {
        "agent_id": _agentId,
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
  ),
  updateWorkItem(
    wireName: "update_work_item",
    readOnly: false,
    description: "Change a work item's name, summary or details. Left-out fields keep their value.",
    inputSchema: {
      "type": "object",
      "properties": {
        "agent_id": _agentId,
        "item_id": _itemId,
        "name": {"type": "string"},
        "summary": {"type": "string"},
        "details": {"type": "string"},
      },
      "required": ["item_id"],
      "additionalProperties": false,
    },
  ),
  completeWorkItem(
    wireName: "complete_work_item",
    readOnly: false,
    description:
        "Mark a work item done, with an optional note on the outcome. Complete it once the outcome is checked; put "
        "the evidence and any gap in the note. An item about the user's answer on a question page or To-do needs the "
        "note: one short line in plain words on what was done or which work item carries it on. The user reads it in "
        "their inbox. When they have to do or answer more, use update_question_page or update_todo instead, which "
        "completes the item. Several such items can share one call and one note with item_ids; all complete or none.",
    inputSchema: {
      "type": "object",
      "properties": {
        "agent_id": _agentId,
        "item_id": _itemId,
        "item_ids": {
          "type": "array",
          "items": {"type": "string"},
          "description": "Several items of one list to complete with the same note, instead of item_id.",
        },
        "note": {"type": "string", "description": "Up to 4,000 characters."},
      },
      "additionalProperties": false,
    },
  ),
  deleteWorkItem(
    wireName: "delete_work_item",
    readOnly: false,
    description:
        "Remove a work item that is no longer wanted. Complete finished work instead. An item about the user's answer "
        "can't be removed, only completed.",
    inputSchema: {
      "type": "object",
      "properties": {"agent_id": _agentId, "item_id": _itemId},
      "required": ["item_id"],
      "additionalProperties": false,
    },
  ),
  blockWorkItem(
    wireName: "block_work_item",
    readOnly: false,
    description:
        "Block an open or blocked work item that has to wait, with the reason and what it waits on. It unblocks "
        "once everything in waiting_on resolved, and its owner is told how each wait ended; leave waiting_on out "
        "when only Sesori can decide, and Sesori lifts it with unblock_work_item. Blocking a blocked item "
        "replaces its block.",
    inputSchema: {
      "type": "object",
      "properties": {
        "agent_id": _agentId,
        "item_id": _itemId,
        "reason": {"type": "string", "description": "Why it waits, up to 500 characters."},
        "waiting_on": {
          "type": "array",
          "description":
              'Each of {"kind":"work_item","agent_id":ID,"item_id":ID}, another open item (agent_id: whose list, '
              'left out for the same list); {"kind":"todo","todo_id":ID}, an open To-do; '
              '{"kind":"question_page","page_id":ID}, a waiting question page; {"kind":"pull_request","pr":PR}, '
              "a PR as owner/repo#123 or its URL that a session of your profile watches with watch_pr, which resolves "
              'when its current head is approved, or it is merged or closed (beside another wait, it also holds the PR '
              'back from being marked ready while the item has an open subtask); or {"kind":"time","at":DATE_TIME}, '
              "an ISO 8601 date-time with its UTC offset in the future, such as 2026-12-14T09:00:00+02:00. An agent's "
              "item may wait only on a To-do or page filed for that agent. The item unblocks when all resolved; a "
              "rejected page or a To-do the user can't do keeps it blocked until Sesori decides. A withdrawn page or "
              "To-do resolves nothing: relink the item to what replaced it.",
          "items": {
            "type": "object",
            "properties": {
              "kind": {
                "type": "string",
                "enum": ["work_item", "todo", "question_page", "pull_request", "time"],
              },
              "agent_id": {"type": "string", "description": "work_item: whose list it is on."},
              "item_id": {"type": "string", "description": "work_item: the item."},
              "todo_id": {"type": "string", "description": "todo: the To-do."},
              "page_id": {"type": "string", "description": "question_page: the page."},
              "pr": {"type": "string", "description": "pull_request: the PR, as owner/repo#123 or its URL."},
              "at": {"type": "string", "description": "time: when the wait ends."},
            },
            "required": ["kind"],
          },
        },
      },
      "required": ["item_id", "reason"],
      "additionalProperties": false,
    },
  ),
  unblockWorkItem(
    wireName: "unblock_work_item",
    readOnly: false,
    description:
        "Lift a work item's block by hand: to end a wait early, or, for Sesori, to decide an item that waits on "
        "it. The item is open again.",
    inputSchema: {
      "type": "object",
      "properties": {
        "agent_id": _agentId,
        "item_id": _itemId,
        "note": {"type": "string", "description": "Why, up to 4,000 characters."},
      },
      "required": ["item_id"],
      "additionalProperties": false,
    },
  ),
  addSubtask(
    wireName: "add_subtask",
    readOnly: false,
    description: "Add a subtask at the end of a work item's subtasks.",
    inputSchema: {
      "type": "object",
      "properties": {
        "agent_id": _agentId,
        "item_id": _itemId,
        "text": {"type": "string", "description": "Up to 500 characters."},
      },
      "required": ["item_id", "text"],
      "additionalProperties": false,
    },
  ),
  updateSubtask(
    wireName: "update_subtask",
    readOnly: false,
    description: "Reword a subtask of a work item.",
    inputSchema: {
      "type": "object",
      "properties": {
        "agent_id": _agentId,
        "item_id": _itemId,
        "subtask_id": _subtaskId,
        "text": {"type": "string", "description": "Up to 500 characters."},
      },
      "required": ["item_id", "subtask_id", "text"],
      "additionalProperties": false,
    },
  ),
  completeSubtask(
    wireName: "complete_subtask",
    readOnly: false,
    description: "Mark a subtask of a work item done.",
    inputSchema: {
      "type": "object",
      "properties": {"agent_id": _agentId, "item_id": _itemId, "subtask_id": _subtaskId},
      "required": ["item_id", "subtask_id"],
      "additionalProperties": false,
    },
  ),
  deleteSubtask(
    wireName: "delete_subtask",
    readOnly: false,
    description: "Remove a subtask from a work item.",
    inputSchema: {
      "type": "object",
      "properties": {"agent_id": _agentId, "item_id": _itemId, "subtask_id": _subtaskId},
      "required": ["item_id", "subtask_id"],
      "additionalProperties": false,
    },
  );

  SesoriToolDefinition get definition =>
      SesoriToolDefinition(name: wireName, description: description, readOnly: readOnly, inputSchema: inputSchema);
}
