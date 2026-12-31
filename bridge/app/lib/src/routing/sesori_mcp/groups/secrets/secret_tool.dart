import "package:sesori_shared/sesori_shared.dart" show UpdateSecretRequest;
import "package:sesori_tool_interface/sesori_tool_interface.dart" show SesoriToolDefinition;

import "../../../../services/secret_run_service.dart";
import "secret_label_texts.dart";

/// The tools agents use the secrets users gave them with.
enum SecretTool({
  required final String wireName,
  required final String description,

  /// Advertised as MCP's `readOnlyHint`.
  required final bool readOnly,

  /// The JSON Schema of the tool's arguments, as MCP's `inputSchema`.
  required final Map<String, Object?> inputSchema,
}) {
  runWithSecret(
    wireName: "run_with_secret",
    readOnly: false,
    description:
        "Run a shell command in your session's folder with a secret the user gave you on a secret question, by its "
        "id. The command reads it from the environment: SESORI_SECRET for a key, SESORI_USERNAME and "
        "SESORI_PASSWORD for a login. Never print or save it. Ask for a secret only with a secret question on a "
        "question page, never in chat, a text question or a To-do. Returns at once: the user approves the run first "
        "unless they let you use that secret without asking, and Sesori then messages this session with the exit "
        "code and output, "
        "the secret hidden in it, or with their denial. A run waiting for approval has a run id; withdraw it with "
        "withdraw_secret_run if you no longer need it. When you will run more commands with this secret, name how long "
        "you need it in allow_for_minutes and why in reason: the user can then allow it once, for that time or "
        "always. Ask for no longer than the work takes. Runs stop after ${SecretRunService.timeoutMinutes} minutes. "
        "Sesori and its agents only.",
    inputSchema: {
      "type": "object",
      "properties": {
        "secret_id": {"type": "string", "description": "The id the answer gave for the secret."},
        "command": {
          "type": "string",
          "description":
              "The command, up to ${SecretRunService.maxCommandLength} characters, for example "
              r'curl -u "$SESORI_USERNAME:$SESORI_PASSWORD" https://example.com',
        },
        "allow_for_minutes": {
          "type": "integer",
          "minimum": SecretRunService.minAskedMinutes,
          "maximum": SecretRunService.maxAskedMinutes,
          "description":
              "How long you need the secret without asking again, from 5 minutes to 7 days (10080). Needs a reason. "
              "Leave it out for a single command.",
        },
        "reason": {
          "type": "string",
          "description":
              "Why you need it, shown to the user in the request: one short sentence, up to "
              "${SecretRunService.maxReasonLength} characters.",
        },
      },
      "required": ["secret_id", "command"],
      "additionalProperties": false,
    },
  ),
  saveSecretFromCommand(
    wireName: "save_secret_from_command",
    readOnly: false,
    description:
        "Save what a shell command prints as a new key secret for this session, without the value ever reaching "
        "you, the chat or a file, for example sops -d --extract '[\"API_TOKEN\"]' env/prod.env. Use it instead of "
        "asking the user for a value you can read yourself. The command runs in your session's folder, with nothing "
        "added to its environment, once the user approves it; there is no Always allow. Its stdout, with outer "
        "whitespace trimmed, becomes the secret's value, read by run_with_secret as SESORI_SECRET; at most "
        "${SecretRunService.maxSavedSecretBytes} bytes, and a login can't be saved this way. Returns at once with a "
        "run id: Sesori then messages this session with the new secret's id, name and length, or with why nothing "
        "was saved (denied, empty or too long output, a non-zero exit with the start of its stderr, the secret "
        "hidden in it, or a timeout after ${SecretRunService.timeoutMinutes} minutes). Withdraw a save still "
        "waiting for approval with withdraw_secret_run. Sesori and its agents only.",
    inputSchema: {
      "type": "object",
      "properties": {
        "command": {
          "type": "string",
          "description":
              "The command, up to ${SecretRunService.maxCommandLength} characters, that prints only the value on "
              "stdout.",
        },
        "name": {
          "type": "string",
          "description":
              "The secret's name in Settings › Secrets, up to ${UpdateSecretRequest.maxTitleLength} characters. $secretNameAdvice",
        },
        "note": {"type": "string", "description": secretNoteAdvice},
        "retention": {
          "type": "string",
          "enum": ["ephemeral", "persistent"],
          "description":
              "ephemeral: kept 1 day in the bridge's memory and lost when it restarts. persistent: kept in this "
              "computer's secret store until the user removes it in Settings › Secrets, where the computer offers "
              "one; the inbox instructions say whether this one does.",
        },
      },
      "required": ["command", "name", "retention"],
      "additionalProperties": false,
    },
  ),
  listSecrets(
    wireName: "list_secrets",
    readOnly: true,
    description:
        "List the secrets the user gave you: ids, names, notes and who asked for each, never the values. Sesori sees "
        "those of every agent. Sesori and its agents only.",
    inputSchema: {"type": "object", "properties": <String, Object?>{}, "additionalProperties": false},
  ),
  updateSecret(
    wireName: "update_secret",
    readOnly: false,
    description:
        "Change a secret's name or note, for example when the name doesn't say what it is for. An agent changes its "
        "own secrets, Sesori those of every agent. The user reads the name when approving a run, so it must say what "
        "the secret really is, and no other secret may have or have had it. The value and the user's permission stay as "
        "they are. Sesori and its agents only.",
    inputSchema: {
      "type": "object",
      "properties": {
        "secret_id": {"type": "string", "description": "The secret's id; list_secrets shows it."},
        "name": {
          "type": "string",
          "description":
              "The new name, up to ${UpdateSecretRequest.maxTitleLength} characters; leave it out to keep the old one. "
              "$secretNameAdvice",
        },
        "note": {
          "type": "string",
          "description":
              "The new note, or none to take it away; leave it out to keep the old one. It is "
              "$secretNoteAdvice",
        },
      },
      "required": ["secret_id"],
      "additionalProperties": false,
    },
  ),
  forgetSecret(
    wireName: "forget_secret",
    readOnly: false,
    description:
        "Forget an ephemeral secret you no longer need, so nothing can use it again, and cancel its runs still "
        "waiting for the user. Ephemeral secrets are also forgotten a day after the user gave them, and when the "
        "bridge restarts. Persistent secrets stay until the user removes them in Settings › Secrets; you can't "
        "forget them.",
    inputSchema: {
      "type": "object",
      "properties": {
        "secret_id": {"type": "string"},
      },
      "required": ["secret_id"],
      "additionalProperties": false,
    },
  ),
  withdrawSecretRun(
    wireName: "withdraw_secret_run",
    readOnly: false,
    description:
        "Withdraw a run_with_secret or save_secret_from_command request of yours that still waits for the user's "
        "approval, by the run id it gave, so its approval To-do leaves their inbox. Use it for a run you no longer "
        "need or asked for twice. A run that already started, ended or was answered can't be withdrawn.",
    inputSchema: {
      "type": "object",
      "properties": {
        "run_id": {
          "type": "string",
          "description": "The run id run_with_secret or save_secret_from_command gave.",
        },
      },
      "required": ["run_id"],
      "additionalProperties": false,
    },
  );

  SesoriToolDefinition get definition =>
      SesoriToolDefinition(name: wireName, description: description, readOnly: readOnly, inputSchema: inputSchema);
}
