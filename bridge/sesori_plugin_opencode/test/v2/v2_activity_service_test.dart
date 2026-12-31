import "dart:async";
import "dart:convert";
import "dart:io";

import "package:opencode_plugin/src/v2/mappers/v2_form_answer_mapper.dart";
import "package:opencode_plugin/src/v2/mappers/v2_form_answer_validator.dart";
import "package:opencode_plugin/src/v2/models/openapi/form_info.g.dart";
import "package:opencode_plugin/src/v2/models/openapi/permission_request.g.dart";
import "package:opencode_plugin/src/v2/models/openapi/session_info.g.dart";
import "package:opencode_plugin/src/v2/models/openapi/session_message_info.g.dart";
import "package:opencode_plugin/src/v2/models/v2_agent_names.dart";
import "package:opencode_plugin/src/v2/models/v2_event.g.dart";
import "package:opencode_plugin/src/v2/models/v2_message_filter.dart";
import "package:opencode_plugin/src/v2/repositories/opencode_v2_activity_tracker.dart";
import "package:opencode_plugin/src/v2/repositories/opencode_v2_command_echo_tracker.dart";
import "package:opencode_plugin/src/v2/repositories/opencode_v2_compaction_tracker.dart";
import "package:opencode_plugin/src/v2/repositories/opencode_v2_repository.dart";
import "package:opencode_plugin/src/v2/repositories/opencode_v2_turn_usage_tracker.dart";
import "package:opencode_plugin/src/v2/repositories/v2_message_mapper.dart";
import "package:opencode_plugin/src/v2/repositories/v2_model_mapper.dart";
import "package:opencode_plugin/src/v2/services/opencode_v2_service.dart";
import "package:opencode_plugin/src/v2/services/v2_mcp_authentication_service.dart";
import "package:opencode_plugin/src/v2/sse/v2_event_mapper.dart";
import "package:sesori_plugin_interface/plugin_interface_testing.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart" as shared;
import "package:test/test.dart";

import "support/v2_fixtures.dart";

const project = "/fixture/project";
const worktree = "/fixture/worktree";
const names = V2AgentNames(namesById: {"build": "Build"});
const models = V2ModelMapper(pluginId: "fixture-plugin");
const messages = V2MessageMapper();
final root = models.mapSessionMetadata(session: SessionInfo.fromJson(v2SessionFixture), projectId: project);
final child = root.copyWith(id: "child", parentID: root.id, directory: worktree);
final permission = PermissionRequest.fromJson(const <String, dynamic>{
  "id": "permission",
  "sessionID": "child",
  "action": "shell",
  "resources": <String>["pwd"],
});
final form = FormInfo.fromJson(const <String, dynamic>{
  "id": "form",
  "sessionID": "child",
  "fields": <Object>[
    <String, dynamic>{"type": "boolean", "key": "flag"},
  ],
});
final assistant =
    messages.mapMessage(
      sessionId: "child",
      agentNames: names,
      message: SessionMessageInfo.fromJson(const <String, dynamic>{
        "id": "m",
        "type": "assistant",
        "agent": "build",
        "model": <String, String>{"id": "m", "providerID": "p"},
        "time": <String, int>{"created": 1, "completed": 2},
        "content": <Object>[
          <String, dynamic>{"type": "text", "text": "Unrelated snapshot text"},
          <String, dynamic>{
            "type": "tool",
            "id": "tool",
            "name": "shell",
            "time": <String, int>{"created": 1},
            "state": <String, dynamic>{
              "status": "completed",
              "input": <String, String>{"command": "pwd"},
              "content": <Object>[
                <String, String>{"type": "text", "text": "Fixture output"},
              ],
            },
          },
        ],
      }),
    ) ??
    fail("expected a mapped assistant message");

V2EventEnvelope frame({required String type, required Map<String, dynamic> data}) => V2EventEnvelope.fromJson(
  <String, dynamic>{
    "id": "evt_fixture",
    "created": 42,
    "type": type,
    "data": data,
    "location": <String, String>{"directory": "/fixture/envelope"},
  },
);

/// Input, cache read, cache write and output tokens.
typedef _Counts = (int, int?, int?, int);

void main() {
  late OpenCodeV2ActivityTracker tracker;
  late FakeRepository repository;
  late OpenCodeV2CommandEchoTracker commandEchoes;
  late OpenCodeV2Service service;
  setUp(() {
    tracker = OpenCodeV2ActivityTracker();
    repository = FakeRepository();
    commandEchoes = OpenCodeV2CommandEchoTracker();
    service = OpenCodeV2Service(
      repository: repository,
      mcpAuthentication: V2McpAuthenticationService(
        repository: repository,
        pollInterval: const Duration(milliseconds: 1),
      ),
      sesoriTools: null,
      tracker: tracker,
      compactions: OpenCodeV2CompactionTracker(),
      commandEchoes: commandEchoes,
      turnUsage: OpenCodeV2TurnUsageTracker(),
      mapper: const V2EventMapper(modelMapper: models, messageMapper: messages),
      modelMapper: models,
      formAnswerMapper: const V2FormAnswerMapper(),
      formAnswerValidator: const V2FormAnswerValidator(),
      pathAccess: const AllPathsReadable(),
    );
  });

  void seed() => tracker.seed(sessions: [root, child], activeSessionIds: {}, permissions: [], forms: []);

  group("standalone tracker", () {
    test("requires a complete baseline, then follows native execution and retry transitions", () {
      expect(tracker.workState, PluginWorkState.unknown);
      seed();
      expect(tracker.workState, PluginWorkState.idle);
      final started = frame(type: "session.execution.started", data: {"sessionID": "child"}).data;
      expect(tracker.apply(event: started), isTrue);
      expect(tracker.apply(event: started), isFalse);
      expect(tracker.workState, PluginWorkState.busy);
      tracker.apply(
        event: frame(
          type: "session.retry.scheduled",
          data: {
            "sessionID": "child",
            "assistantMessageID": "m",
            "attempt": 2,
            "at": 90,
            "error": {"type": "fixture", "message": "Retry fixture"},
          },
        ).data,
      );
      expect(tracker.status(sessionId: "child"), isA<PluginSessionStatusRetry>());
      tracker.apply(event: started);
      expect(tracker.status(sessionId: "child"), const PluginSessionStatus.busy());
      for (final reason in ["shutdown", "future-reason"]) {
        tracker.apply(
          event: frame(type: "session.execution.interrupted", data: {"sessionID": "child", "reason": reason}).data,
        );
        expect(tracker.workState, PluginWorkState.busy);
      }
      tracker.apply(
        event: frame(type: "session.execution.interrupted", data: {"sessionID": "child", "reason": "user"}).data,
      );
      expect(tracker.workState, PluginWorkState.idle);
    });

    test("retains native pending constraints and clears replies without inventing activity", () {
      seed();
      tracker.apply(
        event: frame(type: "permission.asked", data: permission.toJson()).data,
      );
      final created = frame(type: "form.created", data: {"form": form.toJson()}).data as V2FormCreated;
      tracker.apply(event: created);
      expect(tracker.forms.single, same(created.form));
      expect(tracker.permissions.single.resources, ["pwd"]);
      expect(tracker.status(sessionId: "child"), isNull);
      expect(tracker.rootSessionId(sessionId: "child"), root.id);
      expect(tracker.rootSessionId(sessionId: "missing"), isNull);
      expect(tracker.workState, PluginWorkState.busy);
      tracker.apply(
        event: frame(
          type: "permission.replied",
          data: {
            "sessionID": "child",
            "requestID": "permission",
            "reply": "once",
          },
        ).data,
      );
      expect(tracker.workState, PluginWorkState.busy);
      tracker.apply(
        event: frame(
          type: "form.replied",
          data: {
            "sessionID": "child",
            "id": "form",
            "answer": <String, dynamic>{},
          },
        ).data,
      );
      expect(tracker.workState, PluginWorkState.idle);
      tracker.apply(event: created);
      tracker.apply(
        event: frame(type: "form.cancelled", data: {"sessionID": "child", "id": "form"}).data,
      );
      expect(tracker.forms, isEmpty);
    });

    test("deletion removes only the named session's state; reset also revokes baseline trust", () {
      tracker.seed(sessions: [root, child], activeSessionIds: {"child"}, permissions: [permission], forms: [form]);
      tracker.apply(
        event: frame(type: "session.deleted", data: {"sessionID": "child"}).data,
      );
      expect(tracker.session(sessionId: root.id), root);
      expect(tracker.session(sessionId: "child"), isNull);
      expect(tracker.workingSessionIds, isEmpty);
      expect(tracker.workState, PluginWorkState.idle);
      tracker.reset();
      expect(tracker.session(sessionId: root.id), isNull);
      expect(tracker.workState, PluginWorkState.unknown);
    });
  });

  Future<List<(String, _Counts)>> replay(String capture) async {
    seed();
    final reported = <(String, _Counts)>[];
    for (final line in File("test/fixtures/v2_turn_usage/$capture.jsonl").readAsLinesSync()) {
      final envelope = V2EventEnvelope.fromJson(jsonDecode(line) as Map<String, dynamic>);
      final events = await service.handleEvent(envelope: envelope);
      for (final BridgeSseTurnUsage(:usage) in events.whereType<BridgeSseTurnUsage>()) {
        final idle = events.whereType<BridgeSseSessionIdle>().single;
        reported.add((
          idle.sessionID,
          (usage.inputTokens, usage.cacheReadTokens, usage.cacheWriteTokens, usage.outputTokens),
        ));
      }
    }
    return reported;
  }

  test("each captured turn reports its usage once, failed and interrupted ones included", () async {
    // OpenCode 2.5.1, in order: completed, completed, interrupted while a tool
    // ran, interrupted mid-reply, failed on its first call, failed after a call
    // (400), a call retried after 429s, completed, completed.
    expect(await replay("turns"), [
      ("session-1", (8603, 4548, 0, 42)),
      ("session-1", (2017, 4597, 0, 5)),
      ("session-1", (2035, 4611, 0, 38)),
      // Nothing for the reply cut off mid-way or the call that failed outright.
      ("session-1", (2102, 4813, 0, 37)),
      ("session-1", (4120, 9889, 0, 42)),
      ("session-1", (2017, 5026, 0, 5)),
      ("session-1", (4134, 10119, 0, 132)),
    ]);
  });

  test("a sub-agent's session reports its own usage, apart from its parent's", () async {
    expect(await replay("sub_agent"), [
      ("session-2", (8632, 4454, 0, 128)),
      ("session-3", (7902, 3847, 0, 42)),
      ("session-2", (2063, 4626, 0, 5)),
    ]);
  });

  test("a turn that ended during a stream gap still reports the steps seen", () async {
    seed();
    repository.active = {"child"};
    await service.coldStart();
    Future<void> step(String type, Map<String, dynamic> extra) => service.handleEvent(
      envelope: frame(type: type, data: {"sessionID": "child", "assistantMessageID": "step", ...extra}),
    );
    await step("session.step.started", {
      "agent": "build",
      "model": {"id": "m", "providerID": "p"},
      "started": 1,
    });
    await step("session.step.ended", {
      "cost": 0,
      "tokens": {
        "input": 10,
        "output": 5,
        "reasoning": 0,
        "cache": {"read": 0, "write": 0},
      },
    });
    repository.active = {};
    final usage = (await service.coldStart()).whereType<BridgeSseTurnUsage>().single.usage;
    expect((usage.inputTokens, usage.outputTokens), (10, 5));
  });

  test("cold start and reconnect use global activity and loaded directories", () async {
    repository.sessions.add(child.copyWith(id: "sibling"));
    repository.active = {"child"};
    repository.permissions = [permission];
    await service.coldStart();
    expect(
      repository.calls,
      containsAll([
        "metadata",
        "active",
        "loaded",
        "permissions:$project",
        "permissions:$worktree",
        "forms:$project",
        "forms:$worktree",
      ]),
    );
    expect(repository.calls.where((call) => call == "permissions:$worktree"), hasLength(1));
    final summary = service.buildSummary().single;
    expect(summary.id, project);
    expect(
      summary.activeSessions.single,
      PluginActiveSession(
        id: root.id,
        mainAgentRunning: false,
        awaitingInput: true,
        isRetrying: false,
        childSessionIds: ["child"],
      ),
    );
    repository.active = {};
    repository.permissions = [];
    await service.coldStart();
    expect(service.workState, PluginWorkState.idle);
    expect(service.buildSummary(), isEmpty);
  });

  test("a session that starts during the cold start's metadata read still counts as running", () async {
    // Live activity is read after the session listing, so a session created in
    // between is active with no listed metadata.
    repository.unlisted = [root.copyWith(id: "fresh")];
    repository.active = {"fresh"};
    final events = await service.coldStart();

    expect(events.whereType<BridgeSseSessionStatus>().single.sessionID, "fresh");
    expect(service.buildSummary().single.activeSessions.single.id, "fresh");
  });

  test("a refresh settles a turn that ended unseen with idle and its newest reply", () async {
    final idle = isA<BridgeSseSessionIdle>().having((event) => event.sessionID, "sessionID", "child");
    repository.active = {"child"};
    expect(await service.coldStart(), [
      isA<BridgeSseSessionStatus>()
          .having((event) => event.sessionID, "sessionID", "child")
          .having((event) => event.status, "status", const PluginSessionStatus.busy()),
    ]);
    expect(await service.coldStart(), isEmpty);
    repository.latest[V2MessageFilter.assistant] = assistant;
    repository.active = {};
    repository.calls.clear();
    final settled = await service.coldStart();
    expect(settled.first, idle);
    expect(settled.whereType<BridgeSseMessageUpdated>().single.info.id, "m");
    expect(
      settled.whereType<BridgeSseMessagePartUpdated>().map((event) => event.part),
      contains(isA<PluginMessagePartText>().having((part) => part.text, "text", "Unrelated snapshot text")),
    );
    expect(repository.calls.where((call) => call.startsWith("latest:")), ["latest:assistant:$worktree"]);
    expect(service.workState, PluginWorkState.idle);

    // A failed reply read must not withhold the idle.
    repository.active = {"child"};
    await service.coldStart();
    repository.active = {};
    repository.messageFailure = StateError("Fixture reply failure");
    expect(await service.coldStart(), [idle]);
  });

  test("pending input is read only for loaded directories, never for every session folder", () async {
    // Live state follows the slow metadata read, so a folder loaded meanwhile is included.
    final gate = repository.metadataGate = Completer<void>();
    final starting = service.coldStart();
    await pumpEventQueue();
    expect(repository.calls, isNot(anyOf(contains("loaded"), contains("active"))));
    repository.loaded = {worktree};
    gate.complete();
    await starting;
    expect(repository.calls.where((call) => call.contains(project)), isEmpty);
    expect(repository.calls, containsAll(["permissions:$worktree", "forms:$worktree"]));

    repository.calls.clear();
    repository.loaded = {};
    await service.coldStart();
    expect(repository.calls.where((call) => call.startsWith("permissions:") || call.startsWith("forms:")), isEmpty);
    expect(service.workState, PluginWorkState.idle);
  });

  test("failed refresh retains useful state but cannot claim a trusted baseline", () async {
    repository.active = {"child"};
    await service.coldStart();
    final previous = service.buildSummary();
    final failure = StateError("Fixture pending-input failure");
    repository.pendingFailure = failure;
    repository.active = {};
    await expectLater(service.coldStart(), throwsA(same(failure)));
    expect(service.workState, PluginWorkState.unknown);
    expect(service.buildSummary(), previous);
    repository.pendingFailure = null;
    await service.coldStart();
    expect(service.workState, PluginWorkState.idle);
    service.reset();
    expect(service.workState, PluginWorkState.unknown);
  });

  test("a reconnect keeps a form in its chat, and leaves one that opened meanwhile open", () async {
    FormInfo cityForm({required String id}) => FormInfo.fromJson(<String, dynamic>{
      "id": id,
      "sessionID": "global",
      "fields": const <Object>[
        <String, dynamic>{"type": "string", "key": "city"},
      ],
    });
    await service.coldStart();
    await service.sendPrompt(
      sessionId: root.id,
      promptId: null,
      parts: const [PluginPromptPart.text(text: "Go")],
      agent: null,
      model: null,
      variant: null,
    );
    for (final envelope in [
      frame(type: "session.inbox.enqueued", data: {"sessionID": root.id, "inboxID": "msg_sent"}),
      frame(type: "session.execution.started", data: {"sessionID": root.id}),
      V2EventEnvelope.fromJson(<String, dynamic>{
        "id": "evt_form",
        "created": 42,
        "type": "form.created",
        "location": <String, String>{"directory": root.directory},
        "data": {"form": cityForm(id: "frm_known").toJson()},
      }),
    ]) {
      await service.handleEvent(envelope: envelope);
    }
    repository.active = {root.id};
    repository.folderForms = {
      root.directory: [cityForm(id: "frm_known"), cityForm(id: "frm_new")],
    };
    await service.coldStart();
    await pumpEventQueue();
    expect((await service.getPendingQuestions(sessionId: root.id)).single.id, "frm_known");
    expect(repository.calls.where((call) => call.startsWith("cancel:")), isEmpty);

    repository.active = {};
    final events = await service.coldStart();
    await pumpEventQueue();
    expect(events.whereType<BridgeSseQuestionRejected>().single.requestID, "frm_known");
    expect(
      repository.calls.where((call) => call.startsWith("cancel:")),
      ["cancel:global/frm_known in ${root.directory}"],
    );
  });

  test("a turn that ran through a reconnect may be another client's, so its form stays", () async {
    await service.coldStart();
    Future<void> admit() async {
      await service.sendPrompt(
        sessionId: root.id,
        promptId: null,
        parts: const [PluginPromptPart.text(text: "Go")],
        agent: null,
        model: null,
        variant: null,
      );
      await service.handleEvent(
        envelope: frame(type: "session.inbox.enqueued", data: {"sessionID": root.id, "inboxID": "msg_sent"}),
      );
    }

    await admit();
    repository.active = {root.id};
    await service.coldStart();
    await admit();
    await service.handleEvent(
      envelope: frame(
        type: "form.created",
        data: {
          "form": {
            "id": "frm_link",
            "sessionID": root.id,
            "fields": [
              {"type": "external", "key": "elicitation", "url": "https://notes.example.com/in"},
            ],
          },
        },
      ),
    );
    await pumpEventQueue();
    expect(repository.calls.where((call) => call.startsWith("cancel:")), isEmpty);
  });

  test("input-only children surface under an idle root with their native ownership", () async {
    await service.coldStart();
    final events = await service.handleEvent(
      envelope: frame(type: "form.created", data: {"form": form.toJson()}),
    );
    final asked = events.whereType<BridgeSseQuestionAsked>().single;
    expect(asked.sessionID, "child");
    expect(asked.displaySessionId, root.id);
    expect(service.buildSummary().single.activeSessions.single.awaitingInput, isTrue);
    expect(service.buildSummary().single.activeSessions.single.mainAgentRunning, isFalse);
    expect(events.whereType<BridgeSseProjectUpdated>(), hasLength(1));
    await service.handleEvent(
      envelope: frame(type: "form.cancelled", data: {"sessionID": "child", "id": "form"}),
    );
    expect(service.buildSummary(), isEmpty);
  });

  test("session lifecycle enriches created/renamed rows and deletes from retained metadata", () async {
    await service.coldStart();
    final fresh = child.copyWith(id: "fresh");
    repository.sessions.add(fresh);
    final created = await service.handleEvent(
      envelope: frame(
        type: "session.created",
        data: {
          "sessionID": "fresh",
          "projectID": "native",
          "location": {"directory": worktree},
          "slug": "fresh",
          "version": "2.0.16",
        },
      ),
    );
    expect(created.whereType<BridgeSseSessionCreated>().single.info["projectID"], project);
    repository.sessions[2] = fresh.copyWith(title: "Renamed");
    await service.handleEvent(
      envelope: frame(type: "session.renamed", data: {"sessionID": "fresh", "title": "Renamed"}),
    );
    repository.calls.clear();
    repository.sessions.removeLast();
    final deleted = await service.handleEvent(
      envelope: frame(type: "session.deleted", data: {"sessionID": "fresh"}),
    );
    expect(deleted.whereType<BridgeSseSessionDeleted>().single.info["title"], "Renamed");
    expect(repository.calls, isEmpty);
    expect(tracker.session(sessionId: "fresh"), isNull);
  });

  test("known text deltas need no I/O; assistant headers use the session's actual directory", () async {
    await service.coldStart();
    repository.calls.clear();
    final delta = await service.handleEvent(
      envelope: frame(
        type: "session.text.delta",
        data: {
          "sessionID": "child",
          "assistantMessageID": "m",
          "ordinal": 2,
          "delta": "Fixture",
        },
      ),
    );
    expect((delta.single as BridgeSseMessagePartDelta).partID, "m:text:2");
    expect(repository.calls, isEmpty);
    final started = await service.handleEvent(
      envelope: frame(
        type: "session.step.started",
        data: {
          "sessionID": "child",
          "assistantMessageID": "m",
          "agent": "build",
          "started": 10,
          "model": {"id": "m", "providerID": "p"},
        },
      ),
    );
    expect((started.whereType<BridgeSseMessageUpdated>().single.info as PluginMessageAssistant).agent, "Build");
    expect(repository.calls, ["agents:$worktree"]);
    expect(service.buildSummary().single.activeSessions.single.childSessionIds, ["child"]);
  });

  test("creation retains a refresh signal when session enrichment fails", () async {
    await service.coldStart();
    repository.calls.clear();
    repository.metadataFailure = StateError("Fixture creation metadata failure");
    final events = await service.handleEvent(
      envelope: frame(
        type: "session.created",
        data: {
          "sessionID": "fresh",
          "projectID": "native",
          "location": {"directory": worktree},
          "slug": "fresh",
          "version": "2.0.16",
        },
      ),
    );
    expect(events, [const BridgeSseProjectUpdated()]);
    expect(repository.calls, ["session:fresh"]);
    expect(tracker.session(sessionId: "fresh"), isNull);
  });

  test("metadata failures do not suppress a native permission request", () async {
    repository.sessions = [];
    await service.coldStart();
    repository.metadataFailure = StateError("Fixture metadata failure");
    final events = await service.handleEvent(
      envelope: frame(type: "permission.asked", data: permission.toJson()),
    );
    expect(events.whereType<BridgeSsePermissionAsked>().single.displaySessionId, isNull);
    expect(tracker.permissions.single.id, "permission");
    expect(service.workState, PluginWorkState.busy);
  });

  group("a shell approval", () {
    // Recorded from OpenCode 2.7.0, with neutral paths.
    const command = "cd /work/out && echo \\*one\\* > a.txt\ncat a.txt | tr a-z A-Z";
    const summary = r"    echo \*one\* > a.txt, cat a.txt, tr a-z A-Z";
    PermissionRequest request({required String callId}) => PermissionRequest.fromJson({
      "id": "permission",
      "sessionID": "child",
      "action": "shell",
      "resources": const [r"echo \*one\* > a.txt", "cat a.txt", "tr a-z A-Z"],
      "save": const ["echo *", "cat *", "tr *"],
      "source": {"type": "tool", "messageID": "asking", "id": callId},
    });

    setUp(() async {
      await service.coldStart();
      repository.message = PluginMessageWithParts(
        info: assistant.info,
        parts: [
          for (final (id, tool, input) in [("other-call", "shell", "ls"), ("call", "shell", command)])
            PluginMessagePart.tool(
              id: id,
              sessionID: "child",
              messageID: "asking",
              tool: tool,
              state: PluginToolState(
                status: PluginToolStatus.running,
                title: null,
                shellCommand: input,
                output: null,
                error: null,
                attachments: const [],
              ),
              sesoriTool: null,
            ),
        ],
      );
    });

    Future<(String?, String?)> descriptions({required PermissionRequest request}) async {
      final events = await service.handleEvent(
        envelope: frame(type: "permission.asked", data: request.toJson()),
      );
      final pending = await service.getPendingPermissions(sessionId: "child");
      return (events.whereType<BridgeSsePermissionAsked>().single.description, pending.single.description);
    }

    test("shows the whole command of the call it names, live and after a reload", () async {
      const whole = "    cd /work/out && echo \\*one\\* > a.txt\n    cat a.txt | tr a-z A-Z";
      expect(await descriptions(request: request(callId: "call")), (whole, whole));
      expect(repository.calls, contains(startsWith("message:child/asking:")));
    });

    test("says that it shows OpenCode's summary when the command is not found", () async {
      const labelled = "OpenCode's summary of the command:\n\n$summary";
      expect(await descriptions(request: request(callId: "gone")), (labelled, labelled));
      repository.messageFailure = StateError("Fixture message failure");
      expect(await descriptions(request: request(callId: "call")), (labelled, labelled));
    });
  });

  group("a server's tool approval", () {
    // Recorded from OpenCode 2.7.0.
    PermissionRequest request({List<String> resources = const ["*"]}) => PermissionRequest.fromJson({
      "id": "permission",
      "sessionID": "child",
      "action": "notes_delete_note",
      "resources": resources,
      "save": const ["*"],
      "metadata": const {
        "input": {"id": "n_1_", "note": "Keep *this*\nsecond line", "api_token": "made-up-value"},
      },
    });
    const arguments = "    id: n_1_\n    note: Keep *this*\n      second line\n    api_token: [REDACTED]";

    setUp(() => service.coldStart());

    Future<(String?, String?)> descriptions({required PermissionRequest request}) async {
      final events = await service.handleEvent(
        envelope: frame(type: "permission.asked", data: request.toJson()),
      );
      final pending = await service.getPendingPermissions(sessionId: "child");
      return (events.whereType<BridgeSsePermissionAsked>().single.description, pending.single.description);
    }

    test("shows the server, the tool and its arguments, live and after a reload", () async {
      repository.mcpServer = "notes";
      const text = "    notes: delete_note\n$arguments";
      expect(await descriptions(request: request()), (text, text));
    });

    test("keeps OpenCode's joined name when the server is not known", () async {
      const text = "    notes_delete_note\n$arguments";
      expect(await descriptions(request: request()), (text, text));
      repository.mcpServerFailure = StateError("Fixture server list failure");
      expect(await descriptions(request: request()), (text, text));
    });

    test("leaves a request that names what it is about as it is", () async {
      const text = "    /work/a.txt";
      expect(await descriptions(request: request(resources: const ["/work/a.txt"])), (text, text));
      expect(repository.calls, isNot(contains(startsWith("mcp-server:"))));
    });
  });

  test("an interrupted execution retires the session's pending permissions", () async {
    tracker.seed(
      sessions: [root, child],
      activeSessionIds: {"child"},
      permissions: [
        permission,
        PermissionRequest.fromJson(<String, dynamic>{
          "id": "root-permission",
          "sessionID": root.id,
          "action": "shell",
          "resources": const <String>["ls"],
        }),
      ],
      forms: [],
    );
    final events = await service.handleEvent(
      envelope: frame(type: "session.execution.interrupted", data: {"sessionID": "child", "reason": "user"}),
    );
    final retired = events.whereType<BridgeSsePermissionReplied>().single;
    expect(retired.requestID, "permission");
    expect(retired.sessionID, "child");
    expect(retired.displaySessionId, root.id);
    expect(retired.reply, PluginPermissionReply.reject.name);
    expect(tracker.permissions.map((request) => request.id), ["root-permission"]);
    expect(await service.getPendingPermissions(sessionId: root.id), hasLength(1));
  });

  test("tool and assistant snapshot hydration never replays unrelated text", () async {
    await service.coldStart();
    repository.calls.clear();
    repository.message = assistant;
    final tool = await service.handleEvent(
      envelope: frame(
        type: "session.tool.progress",
        data: {
          "sessionID": "child",
          "assistantMessageID": "m",
          "id": "tool",
          "metadata": <String, dynamic>{},
        },
      ),
    );
    expect((tool.single as BridgeSseMessagePartUpdated).part.id, "tool");
    final ended = await service.handleEvent(
      envelope: frame(
        type: "session.step.failed",
        data: {
          "sessionID": "child",
          "assistantMessageID": "m",
          "error": {"type": "fixture", "message": "Fixture failure"},
        },
      ),
    );
    expect(ended.whereType<BridgeSseMessagePartUpdated>(), isEmpty);
    expect(ended.whereType<BridgeSseMessageUpdated>().single.info.id, "m");
    expect(ended.whereType<BridgeSseMessagePartRemoved>().single.partID, "m:retry");
    expect(repository.calls, ["message:child/m:$worktree", "message:child/m:$worktree"]);
  });

  test("execution and compaction terminal events request only their newest message type", () async {
    repository.active = {"child"};
    repository.latest[V2MessageFilter.assistant] = assistant;
    repository.latest[V2MessageFilter.compaction] =
        messages.mapMessage(
          sessionId: "child",
          agentNames: names,
          message: SessionMessageInfo.fromJson(const <String, dynamic>{
            "id": "msg_compaction",
            "type": "compaction",
            "status": "completed",
            "reason": "manual",
            "summary": "Fixture summary",
            "recent": "",
            "time": <String, int>{"created": 1},
          }),
        ) ??
        fail("expected a mapped compaction message");
    await service.coldStart();
    repository.calls.clear();
    final settled = await service.handleEvent(
      envelope: frame(type: "session.execution.succeeded", data: {"sessionID": "child"}),
    );
    expect(settled.whereType<BridgeSseMessageUpdated>().single.info.id, "m");
    expect(service.workState, PluginWorkState.idle);
    final compacted = await service.handleEvent(
      envelope: frame(
        type: "session.compaction.ended",
        data: {
          "sessionID": "child",
          "text": "Fixture summary",
          "recent": "",
        },
      ),
    );
    expect(compacted.whereType<BridgeSseMessagePartUpdated>().single.part.id, "msg_compaction:0");
    expect(compacted.whereType<BridgeSseSessionCompacted>(), hasLength(1));
    expect(repository.calls, ["latest:assistant:$worktree", "latest:compaction:$worktree"]);
  });

  test("a compaction streams its words into the running row until it settles in place", () async {
    void snapshot({required String status}) => repository.latest[V2MessageFilter.compaction] =
        messages.mapMessage(
          sessionId: "child",
          agentNames: names,
          message: SessionMessageInfo.fromJson(<String, dynamic>{
            "id": "msg_compaction",
            "type": "compaction",
            "status": status,
            "reason": "auto",
            "summary": status == "running" ? "" : "Fixture summary",
            "recent": "",
            "time": const <String, int>{"created": 1},
          }),
        ) ??
        fail("expected a mapped compaction message");
    Future<List<BridgeSseEvent>> handle({required String type, required Map<String, dynamic> data}) =>
        service.handleEvent(
          envelope: frame(type: type, data: {"sessionID": "child", ...data}),
        );
    Future<List<BridgeSseEvent>> delta() => handle(type: "session.compaction.delta", data: {"text": "Fixture"});

    await service.coldStart();
    expect(await delta(), isEmpty);
    snapshot(status: "running");
    final started = await handle(type: "session.compaction.started", data: {});
    expect(
      started.whereType<BridgeSseMessagePartUpdated>().single.part,
      isA<PluginMessagePartCompaction>().having(
        (part) => part.compactionState,
        "state",
        const PluginCompactionState.running(summary: null),
      ),
    );
    expect(started.whereType<BridgeSseSessionCompacted>(), isEmpty);
    final streamed = (await delta()).single as BridgeSseMessagePartDelta;
    expect((streamed.messageID, streamed.partID, streamed.delta), ("msg_compaction", "msg_compaction:0", "Fixture"));

    snapshot(status: "completed");
    final ended = await handle(type: "session.compaction.ended", data: {"text": "Fixture summary", "recent": ""});
    expect(
      ended.whereType<BridgeSseMessagePartUpdated>().single.part,
      isA<PluginMessagePartCompaction>()
          .having((part) => part.id, "id", "msg_compaction:0")
          .having(
            (part) => part.compactionState,
            "state",
            const PluginCompactionState.completed(
              summary: "Fixture summary",
              freedTokens: null,
              trigger: PluginCompactionTrigger.auto,
            ),
          ),
    );
    expect(await delta(), isEmpty);
  });

  test("after a reconnect mid-compaction the first delta loads the running row", () async {
    repository.latest[V2MessageFilter.compaction] =
        messages.mapMessage(
          sessionId: "child",
          agentNames: names,
          message: SessionMessageInfo.fromJson(const <String, dynamic>{
            "id": "msg_compaction",
            "type": "compaction",
            "status": "running",
            "reason": "auto",
            "summary": "",
            "recent": "",
            "time": <String, int>{"created": 1},
          }),
        ) ??
        fail("expected a mapped compaction message");
    await service.coldStart();
    Future<List<BridgeSseEvent>> delta({required String text}) => service.handleEvent(
      envelope: frame(type: "session.compaction.delta", data: {"sessionID": "child", "text": text}),
    );

    final first = await delta(text: "Fixture");
    expect(first.whereType<BridgeSseMessageUpdated>().single.info.id, "msg_compaction");
    expect(
      first.whereType<BridgeSseMessagePartUpdated>().single.part,
      isA<PluginMessagePartCompaction>().having(
        (part) => part.compactionState,
        "state",
        const PluginCompactionState.running(summary: null),
      ),
    );
    expect(first.last, isA<BridgeSseMessagePartDelta>().having((delta) => delta.partID, "part", "msg_compaction:0"));
    expect((await delta(text: " summary")).single, isA<BridgeSseMessagePartDelta>());
    expect(repository.calls.where((call) => call.startsWith("latest:compaction")), hasLength(1));
  });

  test("inbox delivery uses its message identity and absent control rows remain absent", () async {
    await service.coldStart();
    repository.calls.clear();
    final delivery = frame(type: "session.inbox.delivered", data: {"sessionID": "child", "inboxID": "msg_input"});
    expect(await service.handleEvent(envelope: delivery), isEmpty);
    repository.message = messages.mapMessage(
      sessionId: "child",
      agentNames: names,
      message: SessionMessageInfo.fromJson(const <String, dynamic>{
        "id": "msg_input",
        "type": "user",
        "text": "Fixture",
        "time": <String, int>{"created": 1},
      }),
    );
    final events = await service.handleEvent(envelope: delivery);
    expect(events.whereType<BridgeSseMessageUpdated>().single.info.id, "msg_input");
    expect(repository.calls, ["message:child/msg_input:$worktree", "message:child/msg_input:$worktree"]);
  });

  test("a native command's admitted message is delivered with the command's prompt id", () async {
    await service.coldStart();
    commandEchoes.expect(sessionId: "child", promptId: "command-prompt");
    Future<String?> deliver({required String id}) async {
      repository.message = messages.mapMessage(
        sessionId: "child",
        agentNames: names,
        message: SessionMessageInfo.fromJson(<String, dynamic>{
          "id": id,
          "type": "user",
          "text": "Expanded fixture template",
          "time": const <String, int>{"created": 1},
        }),
      );
      final data = {"sessionID": "child", "inboxID": id};
      await service.handleEvent(
        envelope: frame(type: "session.inbox.enqueued", data: data),
      );
      final events = await service.handleEvent(
        envelope: frame(type: "session.inbox.delivered", data: data),
      );
      return switch (events.whereType<BridgeSseMessageUpdated>().single.info) {
        PluginMessageUser(:final promptId) => promptId,
        _ => fail("expected a user message"),
      };
    }

    expect(await deliver(id: "msg_command"), "command-prompt");
    // The command is matched once; a later message stays the TUI's.
    expect(await deliver(id: "msg_typed"), isNull);
  });

  test("notice projection uses display names without fetching names for synthetic text", () async {
    await service.coldStart();
    repository.calls.clear();
    final notice = await service.handleEvent(
      envelope: frame(type: "session.agent.selected", data: {"sessionID": "child", "agent": "build"}),
    );
    expect(notice.whereType<BridgeSseMessagePartUpdated>().single.part.agentName, "Build");
    final synthetic = await service.handleEvent(
      envelope: frame(
        type: "session.synthetic",
        data: {
          "sessionID": "child",
          "text": "Internal fixture",
          "description": "Visible fixture",
        },
      ),
    );
    expect(synthetic.whereType<BridgeSseMessagePartUpdated>().single.part.text, "Visible fixture");
    expect(repository.calls, ["agents:$worktree"]);
  });

  test("a failed snapshot read preserves native settlement and later event processing", () async {
    repository.active = {"child"};
    await service.coldStart();
    repository.messageFailure = StateError("Fixture snapshot failure");
    final settled = await service.handleEvent(
      envelope: frame(type: "session.execution.succeeded", data: {"sessionID": "child"}),
    );
    expect(settled.whereType<BridgeSseSessionIdle>().single.sessionID, "child");
    expect(service.workState, PluginWorkState.idle);
    expect(
      await service.handleEvent(
        envelope: frame(type: "server.connected", data: {}),
      ),
      [const BridgeSseServerConnected()],
    );
  });
}

class FakeRepository() implements OpenCodeV2Repository {
  List<shared.Session> sessions = [root, child];

  /// Sessions only a details read finds, such as one created after the
  /// metadata listing.
  List<shared.Session> unlisted = [];
  Set<String> active = {};
  Set<String> loaded = {project, worktree};
  List<PermissionRequest> permissions = [];
  List<FormInfo> forms = [];

  /// The forms of MCP servers, which name no session, by folder.
  Map<String, List<FormInfo>> folderForms = {};

  final calls = <String>[];
  final latest = <V2MessageFilter, PluginMessageWithParts>{};
  PluginMessageWithParts? message;
  Object? pendingFailure;
  Object? metadataFailure;
  Object? messageFailure;
  Completer<void>? metadataGate;

  @override
  Future<List<shared.Session>> getSessionMetadata() async {
    calls.add("metadata");
    await metadataGate?.future;
    return sessions;
  }

  @override
  Future<shared.Session?> getSessionDetails({required String sessionId}) async {
    calls.add("session:$sessionId");
    if (metadataFailure case final failure?) throw failure;
    return [...sessions, ...unlisted].firstWhere((session) => session.id == sessionId);
  }

  @override
  Future<Set<String>> getActiveSessionIds() async {
    calls.add("active");
    return active;
  }

  @override
  Future<String> sendPrompt({
    required String sessionId,
    required String? promptId,
    required List<PluginPromptPart> parts,
  }) async => "msg_sent";

  @override
  Future<void> cancelForm({required String sessionId, required String formId, required String? directory}) async =>
      calls.add("cancel:$sessionId/$formId in $directory");

  @override
  Future<Set<String>> getLoadedDirectories() async {
    calls.add("loaded");
    return loaded;
  }

  @override
  Future<List<PermissionRequest>> getPendingPermissions({required String directory}) async {
    calls.add("permissions:$directory");
    return permissions
        .where((request) => sessions.any((s) => s.id == request.sessionID && s.directory == directory))
        .toList();
  }

  @override
  Future<List<FormInfo>> getPendingForms({required String directory}) async {
    calls.add("forms:$directory");
    if (pendingFailure case final failure?) throw failure;
    return [
      ...forms.where((form) => sessions.any((s) => s.id == form.sessionID && s.directory == directory)),
      ...?folderForms[directory],
    ];
  }

  @override
  Future<V2AgentNames> getAgentNames({required String directory}) async {
    calls.add("agents:$directory");
    return names;
  }

  String? mcpServer;
  Object? mcpServerFailure;

  @override
  Future<String?> mcpServerForAction({required String directory, required String action}) async {
    calls.add("mcp-server:$action:$directory");
    if (mcpServerFailure case final failure?) throw failure;
    return mcpServer;
  }

  @override
  Future<PluginMessageWithParts?> getMessage({
    required String sessionId,
    required String messageId,
    required String directory,
  }) async {
    calls.add("message:$sessionId/$messageId:$directory");
    if (messageFailure case final failure?) throw failure;
    return message;
  }

  @override
  Future<PluginMessageWithParts?> getLatestMessage({
    required String sessionId,
    required V2MessageFilter filter,
    required String directory,
  }) async {
    calls.add("latest:${filter.name}:$directory");
    if (messageFailure case final failure?) throw failure;
    return latest[filter];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
