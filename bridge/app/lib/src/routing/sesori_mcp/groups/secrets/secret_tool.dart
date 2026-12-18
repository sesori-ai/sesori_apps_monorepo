import "package:sesori_tool_interface/sesori_tool_interface.dart" show SesoriToolDefinition;

import "../../../../services/secret_run_service.dart";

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
        "unless they always allow that secret, and Sesori then messages this session with the exit code and output, "
        "the secret hidden in it, or with their denial. A run waiting for approval has a run id; withdraw it with "
        "withdraw_secret_run if you no longer need it. Runs stop after ${SecretRunService.timeoutMinutes} minutes. "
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
      },
      "required": ["secret_id", "command"],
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
        "Withdraw a run_with_secret request of yours that still waits for the user's approval, by the run id "
        "run_with_secret gave, so its approval To-do leaves their inbox. Use it for a run you no longer need or "
        "asked for twice. A run that already started, ended or was answered can't be withdrawn.",
    inputSchema: {
      "type": "object",
      "properties": {
        "run_id": {"type": "string", "description": "The run id run_with_secret gave."},
      },
      "required": ["run_id"],
      "additionalProperties": false,
    },
  );

  SesoriToolDefinition get definition =>
      SesoriToolDefinition(name: wireName, description: description, readOnly: readOnly, inputSchema: inputSchema);
}
