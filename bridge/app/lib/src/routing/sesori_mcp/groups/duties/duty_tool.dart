import "package:sesori_tool_interface/sesori_tool_interface.dart" show SesoriToolDefinition;

import "../../models/duty_tool_arguments.dart" show relativeScheduleKind;
import "../schedule_tool_schema.dart";

/// The `owner` value that gives a duty to Sesori itself.
const String sesoriOwner = "sesori";

/// The update_duty `secret_id` value that takes a duty's secret away.
const String noSecret = "none";

/// The update_duty `command` value that takes a duty's command away.
const String noCommand = "none";

const Map<String, Object?> _dutyId = {"type": "string"};
const Map<String, Object?> _category = {
  "type": "string",
  "description":
      "The generic, reusable kind of work the duty is, such as Development, Maintenance, Monitoring, Support, SEO, "
      "Marketing or Growth; never the task's name. Reuse a category list_duties shows. Up to 40 characters.",
};
const String _projectsDescription =
    "The projects the duty targets, each a folder from the known projects list_duties shows: the folders of your "
    "agents' sessions.";
const String _ownerDescription = 'An agent id from list_agents, or "$sesoriOwner" for Sesori.';
const Map<String, Object?> _owner = {"type": "string", "description": _ownerDescription};
const Map<String, Object?> _itemSummary = {
  "type": "string",
  "description": "The item's summary: what done looks like, up to 2,000 characters.",
};
const Map<String, Object?> _itemDetails = {
  "type": "string",
  "description": "The item's details, up to 16,000 characters.",
};
const Map<String, Object?> _script = {
  "type": "string",
  "description":
      "Instead of a schedule: a shell command line run every every_minutes minutes in the owner's folder, with a "
      "60-second limit. Each time it exits 0 and prints something, the duty fires with what it printed (its first "
      "4 KB, or its last lines when it prints over 16 KB) after the item's details; otherwise nothing happens, so print only what is new. It can keep what it "
      "has seen in the folder the environment variable SESORI_DUTY_STATE_DIR names; SESORI_DUTY_ID holds the "
      "duty's id. Three failed runs in a row tell Sesori once. Only a session set to approve everything can set "
      "it, and it runs only while its owner's session approves everything. Up to 16,000 characters.",
};
const String _secretDescription =
    "With script only: the id of a persistent secret the duty's owner received on a secret question, which each "
    "run gets in its environment as run_with_secret gives it (SESORI_SECRET for a key, SESORI_USERNAME and "
    "SESORI_PASSWORD for a login). Unless the user always allows the secret, each run first asks the user to "
    "approve it, and runs that come due meanwhile are skipped; once the user denies one, the duty stops asking "
    "until its script or secret changes. The secret is hidden in what the script prints.";
const Map<String, Object?> _everyMinutes = {
  "type": "integer",
  "minimum": 1,
  "maximum": 10080,
  "description": "How often script runs, in minutes, up to a week. Required with script.",
};
const String _commandDescription =
    "With schedule only: a shell command Sesori runs right before each fire, through a login shell in the owner's "
    "session folder (its worktree when it has one), stopped after 10 minutes. Each fire runs it at most once. The "
    "exit code, stdout and stderr are added after the item's details; a stream over 500 words comes as its file's "
    "path and its last 20 lines. Only a session set to approve everything can set it. Up to 16,000 characters.";
const Map<String, Object?> _itemSubtasks = {
  "type": "array",
  "items": {"type": "string"},
  "description": "The item's steps, in order, each up to 500 characters.",
};

/// The tools Sesori's orchestrator keeps its profile's duties with; an agent
/// lists, creates, edits and deletes the duties it owns.
enum DutyTool({
  required final String wireName,
  required final String description,

  /// Advertised as MCP's `readOnlyHint`.
  required final bool readOnly,

  /// The JSON Schema of the tool's arguments, as MCP's `inputSchema`.
  required final Map<String, Object?> inputSchema,
}) {
  listDuties(
    wireName: "list_duties",
    readOnly: true,
    description:
        "List duties with their ids, categories, projects, owners, schedules or scripts and next fire: every duty of "
        "your profile for Sesori, the duties you own for an agent. Also lists the categories in use and the known "
        "projects.",
    inputSchema: {"type": "object", "properties": {}, "additionalProperties": false},
  ),
  createDuty(
    wireName: "create_duty",
    readOnly: false,
    description:
        "Create a duty: recurring or one-off work that, each time it is due, adds one item to its owner's work list "
        "and tells the owner right away, into its running turn when its harness allows it. A one-off (schedule kind $relativeScheduleKind or "
        "once) is deleted once it fires; its item stays. It is due on a schedule, or when its script reports "
        "something new; while a script duty's item is not completed, new output is added to that item instead. The "
        "user sees duties in their Calendar. It needs no user approval: when the user asks for a reminder, just "
        "create it. An agent creates duties only for itself.",
    inputSchema: {
      "type": "object",
      "properties": {
        "name": {"type": "string", "description": "The duty's name, up to 200 characters."},
        "category": _category,
        "projects": {
          "type": "array",
          "items": {"type": "string"},
          "description": "$_projectsDescription Defaults to the owner's project, or none for a duty you own.",
        },
        "owner": {
          "type": "string",
          "description": "$_ownerDescription Left out, the duty is yours. An agent can name only itself.",
        },
        "schedule": {...dutyScheduleSchema, "description": "$dutyScheduleDescription Give schedule or script."},
        "time_zone": {
          "type": "string",
          "description":
              "$timeZoneDescription Required with schedule, except kind $relativeScheduleKind, where it defaults to "
              "this computer's zone.",
        },
        "script": _script,
        "every_minutes": _everyMinutes,
        "item_name": {
          "type": "string",
          "description": "The name of the item each fire adds, up to 200 characters. Defaults to the duty's name.",
        },
        "item_summary": _itemSummary,
        "item_details": _itemDetails,
        "item_subtasks": _itemSubtasks,
        "secret_id": {"type": "string", "description": _secretDescription},
        "command": {"type": "string", "description": _commandDescription},
      },
      "required": ["name"],
      "additionalProperties": false,
    },
  ),
  updateDuty(
    wireName: "update_duty",
    readOnly: false,
    description:
        "Change a duty; leave out what stays. Sesori changes any duty of its profile and alone changes its owner; "
        "an agent changes the duties it owns. A new schedule, time zone, script or interval, or turning it back on, "
        "counts its next fire from now. To turn a scheduled duty into a script duty, give script and "
        "every_minutes, and the other way round schedule and time_zone (or a schedule of kind $relativeScheduleKind "
        "alone). To move a reminder, give a new schedule.",
    inputSchema: {
      "type": "object",
      "properties": {
        "duty_id": _dutyId,
        "name": {"type": "string"},
        "category": _category,
        "projects": {
          "type": "array",
          "items": {"type": "string"},
          "description": "$_projectsDescription Replaces every project; an empty list changes nothing.",
        },
        "owner": _owner,
        "schedule": {...dutyScheduleSchema, "description": "Same as create_duty."},
        "time_zone": {"type": "string", "description": "Same as create_duty."},
        "script": {"type": "string", "description": "Same as create_duty."},
        "every_minutes": _everyMinutes,
        "item_name": {"type": "string"},
        "item_summary": _itemSummary,
        "item_details": _itemDetails,
        "item_subtasks": {
          "type": "array",
          "items": {"type": "string"},
          "description": "Replaces every step; each up to 500 characters.",
        },
        "enabled": {"type": "boolean", "description": "false stops the duty firing until it is turned back on."},
        "secret_id": {
          "type": "string",
          "description": 'Same as create_duty; "$noSecret" takes the secret away.',
        },
        "command": {
          "type": "string",
          "description":
              'Same as create_duty; "$noCommand" takes the command away. A new owner runs it in their folder.',
        },
      },
      "required": ["duty_id"],
      "additionalProperties": false,
    },
  ),
  deleteDuty(
    wireName: "delete_duty",
    readOnly: false,
    description:
        "Delete a duty: Sesori any duty of its profile, an agent the duties it owns. Items it already added stay on "
        "their work lists.",
    inputSchema: {
      "type": "object",
      "properties": {"duty_id": _dutyId},
      "required": ["duty_id"],
      "additionalProperties": false,
    },
  );

  SesoriToolDefinition get definition =>
      SesoriToolDefinition(name: wireName, description: description, readOnly: readOnly, inputSchema: inputSchema);
}
