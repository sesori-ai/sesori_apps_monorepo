// ACP frames from Muse Code 1.4.28 (`MUSE_EXPERIMENTAL_ACP=on muse acp`).
//
// RECORDED: captured live on 2026-12-11 (darwin-aarch64, sha256 matching the
// ACP registry) in a throwaway HOME with no Muse account. The device code in
// the `authenticate` error is replaced with a fixture value.
//
// SYNTHESIZED: there was no Muse account, so the logged-in frames are built
// from the ACP v1 schema and Muse's documented `muse-login` method. The `mode`
// option and the commands come from a live `muse acp --provider echo` session;
// the `model` and `thought_level` options are invented placeholders.
//
// Step 7 of the competitor-ideas plan ran Muse live with `META_API_KEY` and a
// custom `endpoint_transport.base_url`, still with no Muse account. There the
// `session/new` `mode` and `model` options had exactly these shapes, and Muse
// sent no `thought_level` option. The effort option and the browser-login
// frames stay unverified until someone records them on a Meta account.

/// RECORDED. Muse lists `muse-login` whether or not it is logged in.
const Map<String, dynamic> museInitializeResult = {
  "agentCapabilities": {
    "loadSession": true,
    "mcpCapabilities": {"http": true, "sse": false},
    "promptCapabilities": {"audio": false, "embeddedContext": true, "image": true},
    "sessionCapabilities": {
      "additionalDirectories": <String, dynamic>{},
      "list": <String, dynamic>{},
      "resume": <String, dynamic>{},
    },
  },
  "agentInfo": {"name": "muse", "version": "1.4.28"},
  "authMethods": [
    {
      "description": "Sign in with a device code shown in your browser.",
      "id": "muse-login",
      "name": "Log in to Muse",
    },
  ],
  "protocolVersion": 1,
};

/// RECORDED. Logged out, `authenticate {methodId: muse-login}` answered after
/// 1.4 s: Muse minted a device code at Meta, then refused because the client
/// cannot show a URL. No browser opened.
const Map<String, dynamic> museLoggedOutAuthenticateError = {
  "code": -32603,
  "data": {
    "reason": "url_elicitation_unsupported",
    "userCode": "ABCD-EFGH",
    "verificationUrl": "https://auth.meta.com/oauth/device/?code=ABCD-EFGH",
  },
  "message":
      "This editor cannot show the Muse login link: open https://auth.meta.com/oauth/device/?code=ABCD-EFGH "
      "and enter the code ABCD-EFGH there.",
};

/// SYNTHESIZED. A logged-in `authenticate` answer, per the ACP schema's empty
/// `AuthenticateResponse`.
const Map<String, dynamic> museLoggedInAuthenticateResult = <String, dynamic>{};

/// RECORDED. Logged out, `session/new` fails at once with ACP `auth_required`.
const Map<String, dynamic> museLoggedOutSessionNewError = {
  "code": -32000,
  "message": "log in to Muse before opening a session",
};

/// SYNTHESIZED around a RECORDED `mode` option: a logged-in `session/new`.
Map<String, dynamic> museLoggedInSessionNewResult({
  required String sessionId,
  required String model,
  required List<String> thoughtLevels,
  required String selectedThoughtLevel,
}) => {
  "configOptions": [
    {
      "category": "mode",
      "currentValue": "onRequest",
      "id": "mode",
      "name": "Mode",
      "options": [
        {"description": "Run every action without asking for approval", "name": "Allow all", "value": "allowAll"},
        {
          "description": "Ask for approval when no permission rule covers the action",
          "name": "Ask before unmatched actions",
          "value": "promptUnmatched",
        },
        {
          "description": "Ask for approval only when the action requires it",
          "name": "Ask on request",
          "value": "onRequest",
        },
        {
          "description": "Refuse any action no permission rule covers",
          "name": "Deny unmatched actions",
          "value": "denyUnmatched",
        },
      ],
      "type": "select",
    },
    {
      "category": "model",
      "currentValue": model,
      "id": "model",
      "name": "Model",
      "options": [
        {"name": "Muse Spark 1.2", "value": "muse-spark-1.2"},
        {"name": "Muse Spark 1.2 Mini", "value": "muse-spark-1.2-mini"},
      ],
      "type": "select",
    },
    {
      "category": "thought_level",
      "currentValue": selectedThoughtLevel,
      "id": "effort",
      "name": "Reasoning effort",
      "options": [
        for (final level in thoughtLevels) {"name": level, "value": level},
      ],
      "type": "select",
    },
  ],
  "modes": {
    "availableModes": [
      {"description": "Run every action without asking for approval", "id": "allowAll", "name": "Allow all"},
      {
        "description": "Ask for approval when no permission rule covers the action",
        "id": "promptUnmatched",
        "name": "Ask before unmatched actions",
      },
      {"description": "Ask for approval only when the action requires it", "id": "onRequest", "name": "Ask on request"},
      {
        "description": "Refuse any action no permission rule covers",
        "id": "denyUnmatched",
        "name": "Deny unmatched actions",
      },
    ],
    "currentModeId": "onRequest",
  },
  "sessionId": sessionId,
};

/// RECORDED (echo provider), descriptions shortened: the commands Muse
/// advertises after `session/new`.
Map<String, dynamic> museAvailableCommandsUpdate({required String sessionId}) => {
  "jsonrpc": "2.0",
  "method": "session/update",
  "params": {
    "sessionId": sessionId,
    "update": {
      "sessionUpdate": "available_commands_update",
      "availableCommands": [
        {"description": "Compact the conversation's context", "name": "compact"},
        {
          "description": "Import a Claude Code, Codex, or Grok session",
          "input": {"hint": "<session-id-or-path>"},
          "name": "import",
        },
        {"description": "Any explicit Muse Code setting question or change", "name": "manage-settings"},
        {
          "description": "Continue a Codex session here",
          "input": {"hint": "[session-id-or-log-path]"},
          "name": "resume-codex",
        },
      ],
    },
  },
};
