// `muse serve` frames recorded live from Muse 1.4.28 (trimmed to the fields
// the plugin reads, values kept). Not recorded: the approval request, which
// follows the 1.4.28 schema (`muse schema generate-ts`), and the `"hyper"`
// effort variant, a made-up value that checks the unknown fallback.

const String fixtureSessionId = "01a26bf6-c2d1-7b0a-9d3e-5b1f0e2a4c11";
const String fixtureTurnId = "01a26bf6-d3c7-7242-a114-1ed8c245e742";

Map<String, dynamic> initializeResult() => {
  "experimentalApi": true,
  "grantedCapabilities": ["sessionMcp", "someFutureCapability"],
  "museHome": "/home/user/.local/share/muse",
  "platformFamily": "unix",
  "platformOs": "macos",
  "userAgent": "muse/1.4.28",
};

Map<String, dynamic> session() => {
  "activeTurnId": null,
  "createdAt": "2026-12-12T20:34:24.348397Z",
  "forkedFrom": null,
  "kind": "root",
  "modelId": "test-oai",
  "path": "/home/user/.local/share/muse/sessions/2026/12/12/$fixtureSessionId/session.jsonl",
  "providerId": "meta",
  "sessionId": fixtureSessionId,
  "status": "idle",
  "turnCount": 0,
  "updatedAt": "2026-12-12T20:34:24.368Z",
  "workspaceRoot": "/work/repo",
};

/// A session after its first turn: Muse has named it and titled it from the
/// first prompt.
Map<String, dynamic> namedSession() => {
  ...session(),
  "name": "vivid-umbra",
  "nameOrigin": "automatic",
  "title": "/compact",
  "firstUserPrompt": "/compact",
  "updatedAt": "2026-12-12T20:46:50.465837Z",
};

Map<String, dynamic> sessionListResult() => {
  "nextCursor": "cursor-2",
  "sessions": [namedSession()],
};

/// `session/read` with its items (`excludeItems: false`).
Map<String, dynamic> sessionReadResult() => {
  "session": namedSession(),
  "viewCursor": "v13:$fixtureSessionId:9",
  "pendingRequests": <Object?>[],
  "history": {
    "mode": "inline",
    "snapshot": null,
    "items": [
      {
        "itemId": "d45c2495-f3ab-4552-9e56-3c16748a1f45",
        "kind": "userMessage",
        "revision": 1,
        "status": "completed",
        "text": "/compact",
        "turnId": fixtureTurnId,
      },
    ],
  },
};

Map<String, dynamic> toolCallCompleted() => {
  "item": {
    "args": "{}",
    "callId": "call_4a0b2a3575794771b6cd1d0134b575f7",
    "itemId": "01a26bf8-465f-7a90-b76b-c38feb4013f0",
    "kind": "toolCall",
    "revision": 3,
    "status": "completed",
    "tool": "mcp__sesori_bridge__list_tasks",
    "turnId": fixtureTurnId,
    "visibleOutput": "TASKS: alpha-task, beta-task",
  },
  "sessionId": fixtureSessionId,
  "viewCursor": "v13:$fixtureSessionId:17",
};

Map<String, dynamic> nameChanged() => {
  "name": "flax-mirfak",
  "nameOrigin": "automatic",
  "sessionId": fixtureSessionId,
  "viewCursor": "v13:$fixtureSessionId:2",
};

Map<String, dynamic> sessionStartResult() => {
  "session": session(),
  "viewCursor": "v13:$fixtureSessionId:1",
  "admittedSessionMcpServers": ["sesori_bridge"],
};

/// A `session/resume` answer with inline history: a prompt, a Sesori tool
/// call, the reply, and a kind the plugin doesn't map.
Map<String, dynamic> sessionResumeResult() => {
  "session": session(),
  "viewCursor": "v13:$fixtureSessionId:9",
  "pendingRequests": <Object?>[],
  "admittedSessionMcpServers": ["sesori_bridge"],
  "history": {
    "mode": "inline",
    "snapshot": null,
    "items": [
      {
        "itemId": "d45c2495-f3ab-4552-9e56-3c16748a1f45",
        "kind": "userMessage",
        "revision": 1,
        "status": "completed",
        "text": "Call mcp__sesori_bridge.list_tasks once.",
        "turnId": fixtureTurnId,
      },
      {
        "args": "{}",
        "callId": "call_cc2dc1d938394d9bba9a34230477a2ad",
        "itemId": "01a26bf6-e322-7860-a411-4fdcd4f23458",
        "kind": "toolCall",
        "revision": 2,
        "status": "completed",
        "tool": "mcp__sesori_bridge__list_tasks",
        "turnId": fixtureTurnId,
        "visibleOutput": "TASKS: alpha-task, beta-task",
      },
      {
        "itemId": "348f0ddb-f777-4664-8c69-85d5336fe4cb",
        "kind": "agentMessage",
        "messagePhase": "finalAnswer",
        "revision": 2,
        "status": "completed",
        "text": "Tasks: alpha-task, beta-task",
        "turnId": fixtureTurnId,
      },
      {
        "itemId": "01a26bf7-0713-7b82-9c11-11e994b40195",
        "kind": "reminderChild",
        "revision": 2,
        "status": "cancelled",
        "failureReason": "main run cancelled",
        "turnId": fixtureTurnId,
      },
    ],
  },
};

Map<String, dynamic> modelListResult() => {
  "models": [
    {
      "contextLimit": 200000,
      "defaultReasoningEffort": "high",
      "displayLabel": "9router test-oai",
      "isActive": false,
      "isDefault": true,
      "modelId": "test-oai",
      "profileId": "tbh",
      "providerId": "meta",
      "reasoningEffortVariants": <Object?>[],
      "variants": ["minimal", "low", "medium", "high", "xhigh", "hyper"],
    },
  ],
  "profileId": "tbh",
  "providerId": "meta",
  "source": "configCatalog",
};

/// A second row whose effort capabilities are unavailable: MSP sends the
/// string `"unknown"` instead of a list (schema `UnknownModelReasoningEffortVariants`).
Map<String, dynamic> modelListResultWithUnknownVariants() => {
  "models": [
    ...(modelListResult()["models"] as List<Object?>),
    {"displayLabel": "Opaque", "isActive": true, "isDefault": false, "modelId": "opaque", "variants": "unknown"},
  ],
};

/// `session/compact` ack when there was nothing to compact (schema-based).
Map<String, dynamic> compactNoopResult() => {
  "commandId": "01a26c00-0000-7000-8000-000000000001",
  "reason": "no_compactable_history",
  "status": "noop",
};

/// `session/compact` ack that admitted the work (schema-based).
Map<String, dynamic> compactAcceptedResult() => {
  "commandId": "01a26c00-0000-7000-8000-000000000002",
  "status": "accepted",
};

/// `session/compact` ack while a run is active: the compaction runs at the
/// run's next model-call boundary (1.5.1 schema-based).
Map<String, dynamic> compactSteeredResult() => {
  "commandId": "01a26c00-0000-7000-8000-000000000004",
  "status": "steered",
};

/// The terminal `compaction` item of an admitted compaction that succeeded
/// (schema-based).
Map<String, dynamic> compactionCompacted() => {
  "item": {
    "itemId": "01a26c00-0000-7000-8000-000000000005",
    "kind": "compaction",
    "outcome": "compacted",
    "status": "completed",
    "trigger": "manual",
  },
  "sessionId": fixtureSessionId,
};

/// The terminal `compaction` item of an admitted compaction that failed
/// (schema-based).
Map<String, dynamic> compactionFailed() => {
  "item": {
    "itemId": "01a26c00-0000-7000-8000-000000000003",
    "kind": "compaction",
    "outcome": "failed",
    "reason": "summarizer_failed",
    "status": "failed",
    "trigger": "manual",
  },
  "sessionId": fixtureSessionId,
};

Map<String, dynamic> turnStartResult() => {
  "commandId": fixtureTurnId,
  "disposition": "started",
  "startedNewTurn": true,
  "status": "accepted",
  "turnId": fixtureTurnId,
};

Map<String, dynamic> reasoningDelta() => {
  "delta": "**Acknowledging compact context request**",
  "field": "summary.0",
  "itemId": "d341a01f-b866-4cb1-9d15-42abe2f58c14",
  "sessionId": fixtureSessionId,
  "viewCursor": "v13:$fixtureSessionId:6.2",
};

Map<String, dynamic> turnCompletedLoggedOut() => {
  "durationMs": 167,
  "error": {
    "kind": "authRequired",
    "message": "not logged in: run /login to add an API key",
    "retryable": false,
  },
  "reason": "not logged in: run /login to add an API key",
  "sessionId": fixtureSessionId,
  "terminal": "failed",
  "turnId": fixtureTurnId,
  "viewCursor": "v13:$fixtureSessionId:5",
};

Map<String, dynamic> approvalRequest() => {
  "approvalId": "01a26c10-0000-7000-8000-000000000001",
  "availableChoices": [
    {"choiceId": "approve", "decision": "approved", "label": "Allow once", "scope": "once"},
    {"choiceId": "session", "decision": "approvedForSession", "label": "Allow for session", "scope": "session"},
    {"choiceId": "deny", "decision": "denied", "label": "Deny", "scope": "once", "acceptsFeedback": true},
  ],
  "currentRequirementId": {"approvalId": "01a26c10-0000-7000-8000-000000000001", "sourceIndex": 0},
  "itemId": "01a26c10-0000-7000-8000-000000000002",
  "judgeEscalated": false,
  "protectedWrite": false,
  "rawArgs": '{"command":"rm -rf build"}',
  "sessionId": fixtureSessionId,
  "subject": {"kind": "shell", "command": "rm -rf build", "workspaceRoot": "/work/repo"},
  "taskId": "01a26c10-0000-7000-8000-000000000003",
  "toolCallId": "call_0001",
  "toolName": "bash",
  "turnId": fixtureTurnId,
  "viewCursor": "v13:$fixtureSessionId:12",
};
