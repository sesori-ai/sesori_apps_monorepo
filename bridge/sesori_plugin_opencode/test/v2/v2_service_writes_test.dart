import "dart:async";
import "dart:io";

import "package:fake_async/fake_async.dart";
import "package:opencode_plugin/src/v2/mappers/v2_form_answer_mapper.dart";
import "package:opencode_plugin/src/v2/mappers/v2_form_answer_validator.dart";
import "package:opencode_plugin/src/v2/models/openapi/form_info.g.dart";
import "package:opencode_plugin/src/v2/models/openapi/form_reply.g.dart";
import "package:opencode_plugin/src/v2/models/openapi/permission_request.g.dart";
import "package:opencode_plugin/src/v2/models/openapi/session_info.g.dart";
import "package:opencode_plugin/src/v2/models/v2_event.g.dart";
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
import "package:test/test.dart";

import "support/v2_fixtures.dart";

const directory = "/fixture/project";
const models = V2ModelMapper(pluginId: "fixture-plugin");
final native = SessionInfo.fromJson(v2SessionFixture);
final root = models.mapSessionMetadata(session: native, projectId: directory);
final child = root.copyWith(id: "child", parentID: root.id);
final other = root.copyWith(id: "other");
final session = models.mapSession(session: native, projectId: directory);
final form = FormInfo.fromJson(const <String, dynamic>{
  "id": "form",
  "sessionID": "child",
  "fields": <Object>[
    <String, dynamic>{"type": "integer", "key": "count", "minimum": 1, "maximum": 3},
  ],
});
final permission = PermissionRequest.fromJson(const <String, dynamic>{
  "id": "permission",
  "sessionID": "child",
  "action": "shell",
  "resources": <String>["pwd"],
});
const parts = <PluginPromptPart>[
  PluginPromptPart.text(text: "Fixture"),
  PluginPromptPart.fileData(mime: "image/png", base64: "AQID", filename: "fixture.png"),
];

void main() {
  late WritableRepository repository;
  late OpenCodeV2ActivityTracker tracker;
  late OpenCodeV2CommandEchoTracker commandEchoes;
  late OpenCodeV2Service service;
  setUp(() {
    repository = WritableRepository();
    commandEchoes = OpenCodeV2CommandEchoTracker();
    tracker = OpenCodeV2ActivityTracker();
    tracker.seed(sessions: [root, child], activeSessionIds: {}, permissions: [], forms: []);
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
      mapper: const V2EventMapper(modelMapper: models, messageMapper: V2MessageMapper()),
      modelMapper: models,
      formAnswerMapper: const V2FormAnswerMapper(),
      formAnswerValidator: const V2FormAnswerValidator(),
      pathAccess: const AllPathsReadable(),
    );
  });

  test("a session for a symlinked project opens the project by its real path", () async {
    final root = Directory.systemTemp.createTempSync("sesori-opencode-symlink-");
    addTearDown(() => root.deleteSync(recursive: true));
    final real = Directory("${root.path}/real")..createSync();
    final link = Link("${root.path}/link")..createSync(real.path);
    await service.createSession(
      directory: link.path,
      parentSessionId: null,
      parts: [],
      agent: null,
      model: null,
      variant: null,
    );
    expect(repository.createdDirectory, real.resolveSymbolicLinksSync());
  });

  test("explicit child creation fails before mutation; an empty standalone session is allowed", () async {
    await expectLater(
      service.createSession(
        directory: directory,
        parentSessionId: root.id,
        parts: [],
        agent: null,
        model: null,
        variant: null,
      ),
      throwsA(isA<PluginOperationException>().having((e) => e.statusCode, "status", 501)),
    );
    expect(repository.calls, isEmpty);
    expect(
      await service.createSession(
        directory: directory,
        parentSessionId: null,
        parts: [],
        agent: null,
        model: null,
        variant: null,
      ),
      session,
    );
    expect(repository.calls, ["create"]);
  });

  test("creation sends exact first-prompt parts and finishes on acceptance without fabricating busy", () async {
    final promptAccepted = Completer<void>();
    repository.promptAccepted = promptAccepted;
    var completed = false;
    final result = service
        .createSession(
          directory: directory,
          parentSessionId: null,
          parts: parts,
          agent: null,
          model: null,
          variant: null,
        )
        .then((value) {
          completed = true;
          return value;
        });
    await repository.promptEntered.future;
    expect(completed, isFalse);
    tracker.apply(event: V2SessionExecutionStarted(sessionID: root.id));
    tracker.apply(event: V2SessionExecutionSucceeded(sessionID: root.id));
    promptAccepted.complete();
    expect(await result, session);
    expect(repository.calls, ["create", "prompt"]);
    expect(repository.parts, parts);
    expect(service.workState, PluginWorkState.idle);
  });

  test("explicit selections are checked and switched before prompt acceptance", () async {
    await service.sendPrompt(
      sessionId: root.id,
      promptId: "fixture-prompt",
      parts: parts,
      agent: "Build",
      model: (providerID: "p", modelID: "m"),
      variant: const PluginSessionVariant(id: "high"),
    );
    expect(repository.calls, ["providers", "agent:Build", "model", "prompt"]);
    expect(repository.selectedModel, const PluginAgentModel(providerID: "p", modelID: "m", variant: "high"));
    repository.calls.clear();
    await expectLater(
      service.sendPrompt(
        sessionId: root.id,
        promptId: "fixture-prompt",
        parts: parts,
        agent: "Build",
        model: (providerID: "p", modelID: "gone"),
        variant: null,
      ),
      throwsA(isA<PluginStaleOptionsException>()),
    );
    expect(repository.calls, ["providers", "providers"]);
  });

  Future<void> send({required String? agent, required ({String providerID, String modelID})? model, String? variant}) =>
      service.sendPrompt(
        sessionId: root.id,
        promptId: "fixture-prompt",
        parts: parts,
        agent: agent,
        model: model,
        variant: variant == null ? null : PluginSessionVariant(id: variant),
      );

  test("a loading folder keeps the picked agent, model and effort, and the prompt goes out once", () async {
    repository.loadingReads = 3;
    await send(agent: "Custom", model: (providerID: "p", modelID: "m"), variant: "high");
    expect(repository.loadingReads, 0);
    expect(repository.calls, ["providers", "providers", "agent:Custom", "model", "prompt"]);
    expect(repository.selectedModel, const PluginAgentModel(providerID: "p", modelID: "m", variant: "high"));
  });

  test("an agent alone that is not loaded yet is switched to once the folder loaded", () async {
    repository.loadingReads = 1;
    await send(agent: "Custom", model: null);
    expect(repository.calls, ["agent:Custom", "prompt"]);
    repository.calls.clear();
    repository.loadingReads = 1;
    await service.createSession(
      directory: directory,
      parentSessionId: null,
      parts: [],
      agent: "Custom",
      model: null,
      variant: null,
    );
    expect(repository.calls, ["create"]);
  });

  test("a choice a loaded folder lists needs no load check; a withdrawn one is refused after it", () async {
    await send(agent: "Build", model: (providerID: "p", modelID: "m"));
    expect(repository.folderReads, 0);
    repository.calls.clear();
    await expectLater(
      send(agent: "Build", model: (providerID: "p", modelID: "gone")),
      throwsA(isA<PluginStaleOptionsException>()),
    );
    expect(repository.folderReads, 1);
    expect(repository.calls, isNot(contains("prompt")));
  });

  test("a folder that never loads refuses as still starting, never as stale, and changes nothing", () {
    fakeAsync((async) {
      repository.loadingReads = 1000;
      final refusals = <Object>[];
      for (final action in [
        () => send(agent: "Custom", model: null),
        () => send(agent: null, model: (providerID: "p", modelID: "m"), variant: "high"),
      ]) {
        unawaited(action().then<void>((_) => fail("expected a refusal"), onError: refusals.add));
      }
      async.elapse(const Duration(seconds: 20));
      expect(refusals, hasLength(2));
      expect(refusals, everyElement(isA<PluginRefusalException>()));
      expect(repository.calls.toSet(), {"providers"});
    });
  });

  test("an effort alone creates the session only once the folder loaded", () async {
    repository.loadingReads = 1;
    await service.createSession(
      directory: directory,
      parentSessionId: null,
      parts: const [PluginPromptPart.text(text: "Hello")],
      agent: null,
      model: null,
      variant: const PluginSessionVariant(id: "high"),
    );
    expect(repository.loadingReadsAtCreate, 0);
  });

  test("a command waits for the folder to load", () async {
    repository.commands = [const PluginCommand(name: "review", provider: null)];
    repository.loadingReads = 1;
    await service.sendCommand(
      sessionId: root.id,
      promptId: "fixture-prompt",
      command: "review",
      arguments: "",
      userVisibleArguments: null,
      agent: null,
      model: null,
      variant: null,
    );
    expect(repository.loadingReads, 0);
    expect(repository.calls, ["commands", "command:review"]);
  });

  test("a folder OpenCode is still opening, with no models yet, is asked again before the model is checked", () async {
    repository.providerLists.addAll([
      const PluginProvidersResult(
        providers: [
          PluginProvider(
            id: "opencode",
            name: "OpenCode",
            authType: PluginProviderAuthType.unknown,
            defaultModelID: null,
            models: [],
          ),
        ],
      ),
      const PluginProvidersResult(providers: []),
    ]);
    await service.createSession(
      directory: directory,
      parentSessionId: null,
      parts: [],
      agent: null,
      model: (providerID: "p", modelID: "m"),
      variant: const PluginSessionVariant(id: "high"),
    );
    expect(repository.calls, ["providers", "providers", "providers", "create"]);
  });

  test("session options for a folder OpenCode is still opening wait for its models", () async {
    repository.providerLists.add(const PluginProvidersResult(providers: []));
    final result = await service.getSessionOptions(projectId: directory);
    final options = switch (result) {
      PluginSessionOptionsDiscoveryObserved(:final options) => options,
      _ => fail("expected observed options"),
    };
    expect(options.providers.providers.single.models, isNotEmpty);
    expect(repository.calls.where((call) => call == "providers"), hasLength(2));
  });

  test("variant-only selection uses the effective native model; omission makes no catalog queries", () async {
    await service.sendPrompt(
      sessionId: root.id,
      promptId: "fixture-prompt",
      parts: parts,
      agent: null,
      model: null,
      variant: const PluginSessionVariant(id: "high"),
    );
    expect(repository.calls, ["current-model", "providers", "model", "prompt"]);
    repository.calls.clear();
    await service.sendPrompt(
      sessionId: root.id,
      promptId: "fixture-prompt",
      parts: parts,
      agent: null,
      model: null,
      variant: null,
    );
    expect(repository.calls, ["prompt"]);
  });

  test("compaction guides the model first without displaying private guidance", () async {
    expect((await service.getCommands(projectId: null)).single.name, "compact");
    repository.calls.clear();
    await service.sendCommand(
      sessionId: root.id,
      promptId: "fixture-prompt",
      command: "compact",
      arguments: "Internal fixture context",
      userVisibleArguments: null,
      agent: null,
      model: null,
      variant: null,
    );
    expect(repository.calls, ["commands", "synthetic", "compact"]);
    expect(repository.synthetic, (
      text: "Internal fixture context",
      description: "Compaction instructions",
      resume: false,
    ));
    repository.commands = [PluginCommand.compaction(name: "compact")];
    repository.calls.clear();
    await service.sendCommand(
      sessionId: root.id,
      promptId: "fixture-prompt",
      command: "compact",
      arguments: "Custom arguments",
      userVisibleArguments: "Custom arguments",
      agent: null,
      model: null,
      variant: null,
    );
    expect(repository.calls, ["commands", "command:compact"]);
  });

  test("unknown commands fail before native mutation", () async {
    await expectLater(
      service.sendCommand(
        sessionId: root.id,
        promptId: "fixture-prompt",
        command: "gone",
        arguments: "Fixture",
        userVisibleArguments: "Fixture",
        agent: null,
        model: null,
        variant: null,
      ),
      throwsA(isA<PluginStaleOptionsException>()),
    );
    expect(repository.calls, ["commands", "skills"]);
  });

  test("skills are listed as skill commands and run as a prompt with the skill attached", () async {
    const skill = PluginCommand(name: "fixture-skill", provider: null, source: PluginCommandSource.skill);
    repository.commands = [const PluginCommand(name: "review", provider: null)];
    repository.skills = [
      skill,
      const PluginCommand(name: "review", provider: null, source: PluginCommandSource.skill),
      const PluginCommand(name: "compact", provider: null, source: PluginCommandSource.skill),
    ];
    expect(
      [for (final command in await service.getCommands(projectId: null)) (command.name, command.source)],
      [("review", null), ("compact", PluginCommandSource.command), ("fixture-skill", PluginCommandSource.skill)],
    );
    repository.calls.clear();
    await service.sendCommand(
      sessionId: root.id,
      promptId: "fixture-prompt",
      command: "fixture-skill",
      arguments: "Fixture arguments",
      userVisibleArguments: null,
      agent: null,
      model: null,
      variant: null,
    );
    expect(repository.calls, ["commands", "skills", "skill:fixture-skill:fixture-prompt:Fixture arguments"]);
  });

  test("a native command claims the next admitted message unless OpenCode refused it", () async {
    repository.commands = [const PluginCommand(name: "review", provider: null)];
    Future<void> send({required String promptId}) => service.sendCommand(
      sessionId: root.id,
      promptId: promptId,
      command: "review",
      arguments: "Fixture arguments",
      userVisibleArguments: "Fixture arguments",
      agent: null,
      model: null,
      variant: null,
    );

    await send(promptId: "sent-prompt");
    commandEchoes.observeAdmitted(sessionId: root.id, messageId: "msg_sent");
    expect(commandEchoes.promptIdFor(messageId: "msg_sent"), "sent-prompt");

    repository.commandFailure = const PluginOperationException(
      operation: "sendCommand",
      statusCode: 404,
      message: "Fixture refusal",
    );
    await expectLater(send(promptId: "refused-prompt"), throwsA(isA<PluginOperationException>()));
    commandEchoes.observeAdmitted(sessionId: root.id, messageId: "msg_typed");
    expect(commandEchoes.promptIdFor(messageId: "msg_typed"), isNull);

    // A timeout or 5xx doesn't prove the command didn't run, so its echo still names it.
    repository.commandFailure = const PluginOperationException(operation: "sendCommand", statusCode: 504);
    await expectLater(send(promptId: "uncertain-prompt"), throwsA(isA<PluginOperationException>()));
    commandEchoes.observeAdmitted(sessionId: root.id, messageId: "msg_late");
    expect(commandEchoes.promptIdFor(messageId: "msg_late"), "uncertain-prompt");
  });

  test("pending children retain root attribution; only a successful reply consumes native constraints", () async {
    tracker.seed(sessions: [root, child], activeSessionIds: {}, permissions: [permission], forms: [form]);
    expect((await service.getPendingQuestions(sessionId: root.id)).single.displaySessionId, root.id);
    expect((await service.getPendingPermissions(sessionId: root.id)).single.sessionID, "child");
    await expectLater(
      service.replyToQuestion(
        questionId: "form",
        sessionId: "child",
        answers: [
          ["9"],
        ],
      ),
      throwsA(isA<PluginOperationException>()),
    );
    expect(repository.calls, isEmpty);
    final failure = StateError("Fixture reply failure");
    repository.replyFailure = failure;
    await expectLater(
      service.replyToQuestion(
        questionId: "form",
        sessionId: "child",
        answers: [
          ["2"],
        ],
      ),
      throwsA(same(failure)),
    );
    expect(tracker.forms.single, same(form));
    repository.replyFailure = null;
    await service.replyToQuestion(
      questionId: "form",
      sessionId: root.id,
      answers: [
        ["2"],
      ],
    );
    expect(repository.calls.last, "reply:child/form");
    expect((repository.reply ?? fail("expected a form reply")).answer.toJson(), {"count": 2});
    expect(tracker.forms, isEmpty);
    await service.replyToPermission(requestId: "permission", sessionId: "child", reply: PluginPermissionReply.always);
    expect(tracker.permissions, isEmpty);
    expect(repository.calls.last, "permission:child/permission:always");
  });

  test("form replies can fetch an uncached request; cancellation resolves a known native owner", () async {
    tracker.reset();
    await service.replyToQuestion(
      questionId: "form",
      sessionId: "child",
      answers: [
        ["1"],
      ],
    );
    expect(repository.calls, ["session", "forms", "reply:child/form"]);
    tracker.seed(sessions: [root, child], activeSessionIds: {}, permissions: [], forms: [form]);
    await service.rejectQuestion(questionId: "form", sessionId: null);
    expect(repository.calls.last, "cancel:child/form");
    expect(tracker.forms, isEmpty);
    await expectLater(
      service.rejectQuestion(questionId: "gone", sessionId: null),
      throwsA(isA<PluginOperationException>()),
    );
  });

  group("a form of an MCP server", () {
    // As OpenCode 2.7.0 sent it, with made-up ids: the owner names no session.
    Map<String, dynamic> cityForm({required String id}) => {
      "id": id,
      "sessionID": "global",
      "title": "team_notes is requesting input",
      "metadata": {"kind": "mcp-elicitation", "server": "team_notes", "message": "Which city?"},
      "fields": [
        {"key": "city", "title": "City", "required": true, "type": "string"},
      ],
    };

    // As OpenCode 2.7.0 sent it for a link, with made-up ids.
    Map<String, dynamic> linkForm({required String owner, List<Map<String, Object>> others = const []}) => {
      "id": "frm_link",
      "sessionID": owner,
      "title": "team_notes is requesting input",
      "metadata": {"kind": "mcp-elicitation", "server": "team_notes", "elicitationID": "e1", "message": "Sign in"},
      "fields": [
        {"key": "elicitation", "type": "external", "url": "https://notes.example.com/in"},
        ...others,
      ],
    };

    Future<List<BridgeSseEvent>> send({required String type, required Map<String, dynamic> data}) async {
      final events = await service.handleEvent(
        envelope: V2EventEnvelope.fromJson({
          "id": "evt_form",
          "created": 42,
          "type": type,
          "location": {"directory": root.directory},
          "data": data,
        }),
      );
      await pumpEventQueue();
      return events;
    }

    Future<List<BridgeSseEvent>> ask({required Map<String, dynamic> form}) =>
        send(type: "form.created", data: {"form": form});

    Future<void> admit({required String messageId, String? sessionId}) => send(
      type: "session.inbox.enqueued",
      data: {"sessionID": sessionId ?? root.id, "inboxID": messageId},
    );

    Future<void> prompt({String? sessionId}) async {
      await service.sendPrompt(
        sessionId: sessionId ?? root.id,
        promptId: null,
        parts: const [PluginPromptPart.text(text: "Go")],
        agent: null,
        model: null,
        variant: null,
      );
      await admit(messageId: "msg_sent", sessionId: sessionId);
    }

    void run({required Set<String> sessionIds}) =>
        tracker.seed(sessions: [root, child, other], activeSessionIds: sessionIds, permissions: [], forms: []);

    Iterable<String> declined() => repository.calls.where((call) => call.startsWith("cancel:"));

    for (final (name, running) in [
      ("alone", {root.id}),
      ("with its sub-agent", {root.id, child.id}),
      ("only through its sub-agent", {child.id}),
    ]) {
      test("shows in the one chat at work $name, and its answer names the folder", () async {
        await prompt();
        run(sessionIds: running);
        final asked = (await ask(form: cityForm(id: "frm_city"))).whereType<BridgeSseQuestionAsked>().single;
        expect((asked.sessionID, asked.displaySessionId), (root.id, root.id));
        expect((await service.getPendingQuestions(sessionId: root.id)).single.id, "frm_city");
        await service.replyToQuestion(
          questionId: "frm_city",
          sessionId: root.id,
          answers: [
            ["Berlin"],
          ],
        );
        expect(repository.calls.last, "reply:global/frm_city in ${root.directory}");
        final settled = await send(
          type: "form.replied",
          data: {
            "sessionID": "global",
            "id": "frm_city",
            "answer": {"city": "Berlin"},
          },
        );
        expect(settled.whereType<BridgeSseQuestionReplied>().single.sessionID, root.id);
        expect(await service.getPendingQuestions(sessionId: root.id), isEmpty);
        expect(declined(), isEmpty);
      });
    }

    test("names the folder when the user declines it", () async {
      await prompt();
      run(sessionIds: {root.id});
      await ask(form: cityForm(id: "frm_city"));
      await service.rejectQuestion(questionId: "frm_city", sessionId: root.id);
      expect(declined(), ["cancel:global/frm_city in ${root.directory}"]);
      final settled = await send(type: "form.cancelled", data: {"sessionID": "global", "id": "frm_city"});
      expect(settled.whereType<BridgeSseQuestionRejected>().single.sessionID, root.id);
    });

    test("is declined, never guessed, when several chats of this bridge are at work", () async {
      await prompt();
      await prompt(sessionId: other.id);
      run(sessionIds: {root.id, other.id});
      await ask(form: cityForm(id: "frm_city"));
      expect(declined(), ["cancel:global/frm_city in ${root.directory}"]);
      for (final id in [root.id, other.id]) {
        expect(await service.getPendingQuestions(sessionId: id), isEmpty);
      }
    });

    test("stays open when another client's chat, or one nobody knows, may have asked", () async {
      await prompt();
      for (final running in [
        {other.id},
        {root.id, other.id},
        {root.id, "unknown"},
      ]) {
        run(sessionIds: running);
        await ask(form: cityForm(id: "frm_city"));
        expect(await service.getPendingQuestions(sessionId: root.id), isEmpty);
      }
      expect(declined(), isEmpty);
    });

    test("goes with the chat that stops, and a late answer reaches no other form", () async {
      await prompt();
      run(sessionIds: {root.id});
      await ask(form: cityForm(id: "frm_first"));
      final stopped = await send(
        type: "session.execution.interrupted",
        data: {"sessionID": root.id, "reason": "user"},
      );
      expect(stopped.whereType<BridgeSseQuestionRejected>().single.requestID, "frm_first");
      expect(declined(), ["cancel:global/frm_first in ${root.directory}"]);

      await prompt(sessionId: other.id);
      await send(type: "session.execution.started", data: {"sessionID": other.id});
      await ask(form: cityForm(id: "frm_second"));
      await expectLater(
        service.replyToQuestion(
          questionId: "frm_first",
          sessionId: root.id,
          answers: [
            ["Berlin"],
          ],
        ),
        throwsA(isA<PluginOperationException>()),
      );
      expect(repository.calls.where((call) => call.startsWith("reply:")), isEmpty);
      expect((await service.getPendingQuestions(sessionId: other.id)).single.id, "frm_second");
    });

    test("without a field to show is declined, for the session or a sub-agent of it", () async {
      await prompt();
      for (final running in [
        {root.id},
        {root.id, child.id},
      ]) {
        run(sessionIds: running);
        repository.calls.clear();
        expect((await ask(form: linkForm(owner: "global"))).whereType<BridgeSseQuestionAsked>(), isEmpty);
        expect(declined(), ["cancel:global/frm_link in ${root.directory}"]);
      }
    });

    test("without a field to show is declined when its session asked", () async {
      await prompt();
      run(sessionIds: {root.id});
      await ask(form: linkForm(owner: root.id));
      expect(declined(), ["cancel:${root.id}/frm_link in ${root.directory}"]);
    });

    test("without a field to show stays when work of another client may have asked", () async {
      run(sessionIds: {root.id});
      await ask(form: linkForm(owner: "global"));
      await ask(form: linkForm(owner: root.id));
      await prompt();
      run(sessionIds: {root.id, other.id});
      await ask(form: linkForm(owner: "global"));
      run(sessionIds: {});
      await ask(form: linkForm(owner: "global"));
      run(sessionIds: {root.id, "not loaded yet"});
      await ask(form: linkForm(owner: "global"));
      expect(declined(), isEmpty);
    });

    test("stays once its session goes on in another client", () async {
      await prompt();
      run(sessionIds: {root.id});
      await admit(messageId: "msg_elsewhere");
      await ask(form: linkForm(owner: "global"));

      await send(type: "session.execution.succeeded", data: {"sessionID": root.id});
      run(sessionIds: {root.id});
      await admit(messageId: "msg_elsewhere_2");
      await ask(form: linkForm(owner: "global"));
      await ask(form: linkForm(owner: root.id));
      expect(declined(), isEmpty);

      await send(type: "session.execution.succeeded", data: {"sessionID": root.id});
      run(sessionIds: {root.id});
      await admit(
        messageId: V2MessageMapper.withPromptId(messageId: "msg_3", promptId: "p3"),
      );
      await ask(form: linkForm(owner: "global"));
      expect(declined(), hasLength(1));
    });

    test("with one field to show among others still asks", () async {
      await prompt();
      run(sessionIds: {root.id});
      final events = await ask(
        form: linkForm(
          owner: root.id,
          others: const [
            {"key": "city", "title": "City", "required": true, "type": "string"},
          ],
        ),
      );
      expect(events.whereType<BridgeSseQuestionAsked>().single.questions, hasLength(1));
      expect(declined(), isEmpty);
    });
  });

  test("scoped stop confirms children, preserves keep and dispatches stop without invented settlement", () async {
    tracker.seed(sessions: [root, child], activeSessionIds: {root.id, "child"}, permissions: [], forms: []);
    expect(
      await service.abortSession(sessionId: root.id, subAgents: PluginAbortSubAgentPolicy.confirm),
      isA<PluginAbortRejectedSubAgentsRunning>(),
    );
    expect(
      await service.abortSession(sessionId: root.id, subAgents: PluginAbortSubAgentPolicy.keep),
      isA<PluginAbortRejectedSubAgentsRunning>(),
    );
    expect(repository.calls, isEmpty);
    tracker.apply(event: V2SessionExecutionSucceeded(sessionID: root.id));
    final kept = await service.abortSession(
      sessionId: root.id,
      subAgents: PluginAbortSubAgentPolicy.keep,
    ) as PluginAbortAccepted;
    expect(kept.workKept, isTrue);
    expect(repository.calls, isEmpty);
    await service.abortSession(sessionId: root.id, subAgents: PluginAbortSubAgentPolicy.stop);
    expect(repository.calls, ["interrupt:${root.id}:false", "interrupt:child:false"]);
    expect(service.workState, PluginWorkState.busy);
  });

  test("a working grandchild whose parent finished is confirmed, kept and stopped like a child", () async {
    final grandchild = root.copyWith(id: "grandchild", parentID: "child");
    tracker.seed(
      sessions: [root, child, grandchild],
      activeSessionIds: {root.id, "grandchild"},
      permissions: [],
      forms: [],
    );

    for (final policy in [PluginAbortSubAgentPolicy.confirm, PluginAbortSubAgentPolicy.keep]) {
      expect(
        await service.abortSession(sessionId: root.id, subAgents: policy),
        isA<PluginAbortRejectedSubAgentsRunning>().having((r) => r.runningSubAgentCount, "count", 1),
      );
    }
    tracker.apply(event: V2SessionExecutionSucceeded(sessionID: root.id));
    expect(
      await service.abortSession(sessionId: root.id, subAgents: PluginAbortSubAgentPolicy.keep),
      isA<PluginAbortAccepted>().having((r) => r.workKept, "workKept", isTrue),
    );
    expect(repository.calls, isEmpty);

    await service.abortSession(sessionId: root.id, subAgents: PluginAbortSubAgentPolicy.stop);
    expect(repository.calls, ["interrupt:${root.id}:false", "interrupt:grandchild:false"]);
  });

  test("rename/delete/workspace removal delegate; archival stays bridge-owned", () async {
    await service.renameSession(sessionId: root.id, title: "Renamed");
    await service.deleteSession(sessionId: root.id);
    await service.deleteWorkspace(projectId: directory, worktreePath: "/fixture/worktree");
    await service.archiveSession(sessionId: root.id);
    expect(repository.calls, ["rename:Renamed", "delete", "workspace:/fixture/worktree:false"]);
  });
}

class WritableRepository() implements OpenCodeV2Repository {
  final calls = <String>[];
  final promptEntered = Completer<void>();
  Completer<void>? promptAccepted;
  Object? replyFailure;
  Object? commandFailure;
  List<PluginCommand> commands = [];
  List<PluginCommand> skills = [];
  List<PluginPromptPart>? parts;
  PluginAgentModel? selectedModel;
  String? createdDirectory;
  FormReply? reply;
  ({String text, String? description, bool resume})? synthetic;

  /// Lists answered before the usual one, first to last.
  final providerLists = <PluginProvidersResult>[];

  @override
  Future<PluginSession> createSession({
    required String directory,
    required String? title,
    required String? agent,
    required PluginAgentModel? model,
  }) async {
    _requireListedAgent(agent: agent);
    calls.add("create");
    loadingReadsAtCreate = loadingReads;
    createdDirectory = directory;
    selectedModel = model;
    return session;
  }

  @override
  Future<String> sendPrompt({
    required String sessionId,
    required String? promptId,
    required List<PluginPromptPart> parts,
  }) async {
    calls.add("prompt");
    this.parts = parts;
    if (!promptEntered.isCompleted) promptEntered.complete();
    await promptAccepted?.future;
    return "msg_sent";
  }

  @override
  Future<PluginSession> getSession({required String sessionId}) async {
    calls.add("session");
    return session;
  }

  @override
  Future<PluginAgentModel?> getSessionModel({required String sessionId}) async {
    calls.add("current-model");
    return const PluginAgentModel(providerID: "p", modelID: "m", variant: null);
  }

  /// How often the folder still reads back as loading. Until then it lists
  /// neither the `Custom` agent nor the model `m`.
  int loadingReads = 0;
  int folderReads = 0;
  int? loadingReadsAtCreate;

  void _requireListedAgent({required String? agent}) {
    if (agent != "Custom" || loadingReads == 0) return;
    throw const PluginStaleOptionsException(operation: "resolveAgent", message: "Fixture");
  }

  @override
  Future<bool> isFolderLoaded({required String directory}) async {
    folderReads++;
    if (loadingReads == 0) return true;
    loadingReads--;
    return false;
  }

  @override
  Future<PluginProvidersResult> getProviders({required String directory}) async {
    calls.add("providers");
    if (providerLists.isNotEmpty) return providerLists.removeAt(0);
    return PluginProvidersResult(
      providers: [
        PluginProvider(
          id: "p",
          name: "Provider",
          authType: PluginProviderAuthType.apiKey,
          defaultModelID: "m",
          models: [
            const PluginModel(id: "other", name: "Other", variants: ["low"], fastMode: null),
            if (loadingReads == 0) const PluginModel(id: "m", name: "Model", variants: ["high"], fastMode: null),
          ],
        ),
      ],
    );
  }

  @override
  Future<void> switchAgent({required String sessionId, required String directory, required String agent}) async {
    _requireListedAgent(agent: agent);
    calls.add("agent:$agent");
  }

  @override
  Future<void> switchModel({required String sessionId, required PluginAgentModel model}) async {
    calls.add("model");
    selectedModel = model;
  }

  @override
  Future<List<PluginAgent>> getAgents({required String directory}) async {
    calls.add("agents");
    return [];
  }

  @override
  Future<List<PluginCommand>> getCommands({required String? directory}) async {
    calls.add("commands");
    return commands;
  }

  @override
  Future<void> sendCommand({required String sessionId, required String command, required String arguments}) async {
    calls.add("command:$command");
    if (commandFailure case final failure?) throw failure;
  }

  @override
  Future<List<PluginCommand>> getSkills({required String? directory}) async {
    calls.add("skills");
    return skills;
  }

  @override
  Future<void> sendSkill({
    required String sessionId,
    required String? promptId,
    required String skillId,
    required String arguments,
  }) async {
    calls.add("skill:$skillId:$promptId:$arguments");
  }

  @override
  Future<void> compact({required String sessionId, required String? promptId}) async {
    calls.add("compact");
  }

  @override
  Future<void> addSyntheticMessage({
    required String sessionId,
    required String text,
    required String? description,
    required bool resume,
  }) async {
    calls.add("synthetic");
    synthetic = (text: text, description: description, resume: resume);
  }

  @override
  Future<List<FormInfo>> getPendingForms({required String directory}) async {
    calls.add("forms");
    return [form];
  }

  @override
  Future<void> replyToForm({
    required String sessionId,
    required String formId,
    required FormReply body,
    required String? directory,
  }) async {
    calls.add(["reply:$sessionId/$formId", ?directory].join(" in "));
    if (replyFailure case final failure?) throw failure;
    reply = body;
  }

  @override
  Future<void> cancelForm({required String sessionId, required String formId, required String? directory}) async {
    calls.add(["cancel:$sessionId/$formId", ?directory].join(" in "));
  }

  @override
  Future<void> replyToPermission({
    required String sessionId,
    required String requestId,
    required PluginPermissionReply reply,
  }) async {
    calls.add("permission:$sessionId/$requestId:${reply.name}");
  }

  @override
  Future<bool> interrupt({required String sessionId, required bool resume}) async {
    calls.add("interrupt:$sessionId:$resume");
    return true;
  }

  @override
  Future<PluginSession> renameSession({required String sessionId, required String title}) async {
    calls.add("rename:$title");
    return session.copyWith(title: title);
  }

  @override
  Future<void> deleteSession({required String sessionId}) async {
    calls.add("delete");
  }

  @override
  Future<void> deleteWorktree({required String directory, required String worktreePath, required bool force}) async {
    calls.add("workspace:$worktreePath:$force");
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
