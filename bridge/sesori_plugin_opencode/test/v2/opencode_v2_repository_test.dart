import "dart:io";

import "package:opencode_plugin/src/v2/api/opencode_v2_api.dart";
import "package:opencode_plugin/src/v2/models/openapi/agent_info.g.dart";
import "package:opencode_plugin/src/v2/models/openapi/command_info.g.dart";
import "package:opencode_plugin/src/v2/models/openapi/form_answer.g.dart";
import "package:opencode_plugin/src/v2/models/openapi/form_info.g.dart";
import "package:opencode_plugin/src/v2/models/openapi/form_reply.g.dart";
import "package:opencode_plugin/src/v2/models/openapi/location_public_info.g.dart";
import "package:opencode_plugin/src/v2/models/openapi/location_public_ref.g.dart";
import "package:opencode_plugin/src/v2/models/openapi/model_info.g.dart";
import "package:opencode_plugin/src/v2/models/openapi/model_ref.g.dart";
import "package:opencode_plugin/src/v2/models/openapi/permission_reply.g.dart";
import "package:opencode_plugin/src/v2/models/openapi/permission_request.g.dart";
import "package:opencode_plugin/src/v2/models/openapi/project.g.dart";
import "package:opencode_plugin/src/v2/models/openapi/provider_info.g.dart";
import "package:opencode_plugin/src/v2/models/openapi/session_active.g.dart";
import "package:opencode_plugin/src/v2/models/openapi/session_inbox_compaction.g.dart";
import "package:opencode_plugin/src/v2/models/openapi/session_inbox_synthetic.g.dart";
import "package:opencode_plugin/src/v2/models/openapi/session_inbox_user.g.dart";
import "package:opencode_plugin/src/v2/models/openapi/session_info.g.dart";
import "package:opencode_plugin/src/v2/models/openapi/session_interrupt_response.g.dart";
import "package:opencode_plugin/src/v2/models/openapi/session_message_info.g.dart";
import "package:opencode_plugin/src/v2/models/openapi/skill_info.g.dart";
import "package:opencode_plugin/src/v2/models/openapi/worktree_remove_input.g.dart";
import "package:opencode_plugin/src/v2/models/v2_message_filter.dart";
import "package:opencode_plugin/src/v2/models/v2_request_bodies.dart";
import "package:opencode_plugin/src/v2/repositories/opencode_v2_repository.dart";
import "package:opencode_plugin/src/v2/repositories/v2_message_mapper.dart";
import "package:opencode_plugin/src/v2/repositories/v2_model_mapper.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart" show jsonCastMap, jsonDecodeMap;
import "package:test/test.dart";

const directory = "/fixture/project";
const worktree = "/fixture/worktree";

void main() {
  final fixture = jsonDecodeMap(File("test/v2/fixtures/native_2_0_16.json").readAsStringSync());
  Map<String, dynamic> native({required String key}) => jsonCastMap(fixture[key]);
  late FakeV2Api api;
  late OpenCodeV2Repository repository;
  setUp(() {
    api = FakeV2Api(
      project: Project.fromJson(native(key: "project")),
      initialSession: SessionInfo.fromJson(native(key: "session")),
      agent: AgentInfo.fromJson(native(key: "agent")),
      provider: ProviderInfo.fromJson(native(key: "provider")),
      model: ModelInfo.fromJson(native(key: "model")),
    );
    repository = OpenCodeV2Repository(
      api: api,
      modelMapper: const V2ModelMapper(pluginId: "fixture-plugin"),
      messageMapper: const V2MessageMapper(),
    );
  });

  test("derives project activity from root sessions across worktrees", () async {
    api.projects = [
      api.project.copyWith(sandboxes: [worktree]),
      api.project.copyWith(id: "unused", canonical: "/unused"),
    ];
    api.sessions = [
      api.initialSession.copyWith(time: api.initialSession.time.copyWith(created: 10, updated: 20)),
      api.initialSession.copyWith(
        id: "worktree-root",
        location: const LocationPublicRef(directory: worktree),
        time: api.initialSession.time.copyWith(created: 5, updated: 40),
      ),
      api.initialSession.copyWith(
        id: "child",
        parentID: "session-fixture",
        time: api.initialSession.time.copyWith(created: 1, updated: 999),
      ),
    ];
    final projects = await repository.getProjects();
    expect(projects.first.id, directory);
    final activity = projects.first.activity ?? fail("expected project activity");
    expect(activity.createdAt, 5);
    expect(activity.updatedAt, 40);
    expect(projects.last.activity, isNull);
    expect(api.rootQueries, <String?>[null]);
  });

  test("keeps opened worktree directory separate from canonical project identity", () async {
    final project = await repository.getProject(directory: worktree);
    expect(project.id, directory);
    expect(project.directory, worktree);
  });

  test("reads project roots and direct children with native identity filters", () async {
    api.sessions = [api.initialSession, api.initialSession.copyWith(id: "child", parentID: "session-fixture")];
    final roots = await repository.getSessions(directory: directory);
    expect(api.rootQueries.single, "project-fixture");
    expect(roots.map((session) => session.id), ["session-fixture"]);
    final children = await repository.getChildSessions(sessionId: "session-fixture");
    expect(children.single.parentID, "session-fixture");
    expect(children.single.projectID, directory);
    expect(api.sessionQueries.single, (directory: null, parentId: "session-fixture"));
  });

  test("reads global activity metadata without fetching directory option catalogs", () async {
    api.sessions = [
      api.initialSession,
      api.initialSession.copyWith(
        id: "child",
        parentID: "session-fixture",
        location: const LocationPublicRef(directory: worktree),
      ),
    ];
    final sessions = await repository.getSessionMetadata();
    expect(api.sessionQueries, [(directory: null, parentId: null)]);
    expect(sessions.map((session) => session.id), ["session-fixture", "child"]);
    expect(sessions.last.projectID, directory);
    expect(sessions.last.directory, worktree);
    expect(sessions.last.pluginId, "fixture-plugin");
    expect(sessions.last.promptDefaults, isNull);
    expect(api.agentDirectories, isEmpty);
  });

  test("reads the catalog snapshot from one global listing, children included", () async {
    api.sessions = [
      api.initialSession.copyWith(time: api.initialSession.time.copyWith(created: 10, updated: 20)),
      api.initialSession.copyWith(
        id: "child",
        parentID: "session-fixture",
        location: const LocationPublicRef(directory: worktree),
        time: api.initialSession.time.copyWith(created: 1, updated: 999),
        agent: "build",
        model: const ModelRef(id: "deepseek-flash", providerID: "deepseek", variant: "max"),
      ),
      api.initialSession.copyWith(id: "grandchild", parentID: "child"),
      api.initialSession.copyWith(id: "archived-project-root", projectID: "archived-project"),
    ];

    final result = await repository.readCatalogSnapshot(cancellation: const _NeverCancelled());

    expect(api.allSessionQueries, 1);
    expect(api.sessionQueries, isEmpty);
    expect(api.rootQueries, isEmpty);
    final family = (result as PluginCatalogSnapshotAvailable).snapshot.projects.single;
    expect(family.project.id, directory);
    expect(family.project.activity?.createdAt, 10);
    expect(family.project.activity?.updatedAt, 20, reason: "activity comes from roots only");
    expect(family.sessions.map((session) => (session.id, session.parentID)), [
      ("session-fixture", null),
      ("child", "session-fixture"),
      ("grandchild", "child"),
    ]);
    expect(family.sessions.map((session) => session.projectID).toSet(), {directory});
    expect(family.sessions[1].directory, worktree);
    // Only the model: agent display names would need every folder's agents.
    expect(family.selections["child"]?.agent, isNull);
    expect(
      family.selections["child"]?.model,
      const PluginAgentModel(providerID: "deepseek", modelID: "deepseek-flash", variant: "max"),
    );
    expect(api.agentDirectories, isEmpty);
  });

  test("skips sessions of archived projects that OpenCode omits from the project list", () async {
    api.sessions = [
      api.initialSession,
      api.initialSession.copyWith(id: "archived", parentID: "session-fixture", projectID: "archived-project"),
    ];
    final metadata = await repository.getSessionMetadata();
    expect(metadata.map((session) => session.id), ["session-fixture"]);
    final children = await repository.getChildSessions(sessionId: "session-fixture");
    expect(children, isEmpty);
  });

  test("reads no details for a session of an archived project", () async {
    api.currentSession = api.initialSession.copyWith(id: "archived", projectID: "archived-project");
    expect(await repository.getSessionDetails(sessionId: "archived"), isNull);
  });

  test("uses the session location for display names and preserves native transcript identities", () async {
    api.currentSession = api.initialSession.copyWith(
      agent: "build",
      location: const LocationPublicRef(directory: worktree),
    );
    api.messages = [
      SessionMessageInfo.fromJson(const <String, dynamic>{
        "type": "assistant",
        "id": "message",
        "agent": "build",
        "model": <String, dynamic>{"id": "model", "providerID": "opencode"},
        "time": <String, int>{"created": 1},
        "content": <Object>[
          <String, dynamic>{"type": "text", "text": "Fixture"},
        ],
      }),
    ];
    final details = await repository.getSessionDetails(sessionId: "session-fixture") ?? fail("expected details");
    expect(details.projectID, directory);
    expect(details.directory, worktree);
    expect((details.promptDefaults ?? fail("expected prompt defaults")).agent, "Build");
    expect(details.pluginId, "fixture-plugin");
    final messages = await repository.getMessages(sessionId: "session-fixture");
    expect((messages.single.info as PluginMessageAssistant).agent, "Build");
    expect(messages.single.parts.single.id, "message:text:0");
    expect(api.agentDirectories, [worktree, worktree]);
  });

  test("a newest turn finished only when it succeeded after it started", () async {
    Future<DateTime?> finishedAt({required SessionInfoOutcome? outcome, required double? busy, required double? idle}) {
      final json = api.initialSession.toJson()
        ..remove("outcome")
        ..["time"] = {"created": 1, "updated": 1, "busy": ?busy, "idle": ?idle};
      if (outcome != null) json["outcome"] = outcome.toJson();
      api.currentSession = SessionInfo.fromJson(json);
      return repository.newestTurnFinishedAt(sessionId: "session-fixture");
    }

    const succeeded = SessionInfoOutcome.succeeded;
    expect(
      await finishedAt(outcome: succeeded, busy: 100, idle: 200),
      DateTime.fromMillisecondsSinceEpoch(200, isUtc: true),
    );
    // Still running, or its server died: the outcome is the previous turn's.
    expect(await finishedAt(outcome: succeeded, busy: 300, idle: 200), isNull);
    for (final outcome in [
      SessionInfoOutcome.failed,
      SessionInfoOutcome.interrupted,
      SessionInfoOutcome.unknown,
      null,
    ]) {
      expect(await finishedAt(outcome: outcome, busy: 100, idle: 200), isNull, reason: "$outcome");
    }
    expect(await finishedAt(outcome: succeeded, busy: null, idle: 200), isNull);
    expect(await finishedAt(outcome: succeeded, busy: 100, idle: null), isNull);
  });

  test("composes catalogs without inventing a separate identity or default", () async {
    expect((await repository.getAgents(directory: worktree)).single.name, "Build");
    final providers = await repository.getProviders(directory: worktree);
    expect(providers.providers.single.defaultModelID, api.model.id);
    expect(providers.providers.single.models.single.id, api.model.id);
    expect((await repository.getCommands(directory: worktree)).single.name, "review");
    expect(api.catalogDirectories, [worktree, worktree, worktree, worktree]);
  });

  test("reads global activity and preserves location-scoped native input constraints", () async {
    final permissions = await repository.getPendingPermissions(directory: worktree);
    final forms = await repository.getPendingForms(directory: worktree);
    expect(identical(permissions, api.permissions), isTrue);
    expect(identical(forms, api.forms), isTrue);
    expect(api.pendingDirectories, [worktree, worktree]);
    expect(await repository.getActiveSessionIds(), {"session-fixture", "child"});
  });

  test("translates display selections before native creation and selection writes", () async {
    const model = PluginAgentModel(providerID: "opencode", modelID: "model", variant: "high");
    final created = await repository.createSession(directory: worktree, title: "New", agent: "Build", model: model);
    expect(created.projectID, directory);
    expect(created.directory, worktree);
    final createBody = api.createBody ?? fail("expected a create body");
    expect(createBody.agent, "build");
    expect(createBody.location.directory, worktree);
    expect((createBody.model ?? fail("expected a model selection")).variant, "high");
    await repository.switchAgent(sessionId: created.id, directory: worktree, agent: "Build");
    await repository.switchModel(sessionId: created.id, model: model);
    expect((api.agentBody ?? fail("expected an agent body")).agent, "build");
    expect((api.modelBody ?? fail("expected a model body")).model.id, "model");
    api.agents = [];
    await expectLater(
      repository.switchAgent(sessionId: created.id, directory: worktree, agent: "Build"),
      throwsA(isA<PluginStaleOptionsException>()),
    );
    expect(api.calls.where((call) => call == "agent:session-fixture"), hasLength(1));
  });

  test("preserves native defaults without fetching an agent catalog", () async {
    api.agents = [];
    await repository.createSession(directory: directory, title: null, agent: null, model: null);
    final createBody = api.createBody ?? fail("expected a create body");
    expect(createBody.agent, isNull);
    expect(createBody.model, isNull);
    expect(createBody.title, isNull);
    expect(api.agentDirectories, isEmpty);
  });

  test("serializes text and supported file parts without adding inbox behavior", () async {
    await repository.sendPrompt(
      sessionId: "session-fixture",
      promptId: null,
      parts: const [
        PluginPromptPart.text(text: "First"),
        PluginPromptPart.text(text: "Second"),
        PluginPromptPart.fileUrl(mime: "image/png", url: "https://fixture.invalid/image.png", filename: "image.png"),
        PluginPromptPart.fileData(mime: "image/png", base64: "AQID", filename: "fixture.png"),
      ],
    );
    final body = api.promptBody ?? fail("expected a prompt body");
    expect(body.text, "First\n\nSecond");
    final files = body.files ?? fail("expected prompt files");
    expect(files.map((file) => file.uri), [
      "https://fixture.invalid/image.png",
      "data:image/png;base64,AQID",
    ]);
    expect(files.first.name, "image.png");
    expect(body.id, isNull);
    expect(body.delivery, isNull);
    await repository.sendCommand(sessionId: "session-fixture", command: "review", arguments: "fixture args");
    final commandBody = api.commandBody ?? fail("expected a command body");
    expect(commandBody.name, "review");
    expect(commandBody.text, "fixture args");
  });

  test("lists skills as skill commands and sends a skill as a prompt attachment", () async {
    final skills = await repository.getSkills(directory: directory);
    expect(skills.map((skill) => (skill.name, skill.description, skill.source)), [
      ("fixture-skill", "Fixture skill", PluginCommandSource.skill),
    ]);
    await repository.sendSkill(
      sessionId: "session-fixture",
      promptId: null,
      skillId: "fixture-skill",
      arguments: "fixture args",
    );
    final body = api.promptBody ?? fail("expected a prompt body");
    expect(body.text, "fixture args");
    expect(body.skills?.map((skill) => skill.id), ["fixture-skill"]);
  });

  test("routes mutations with native IDs and leaves synthetic presentation explicit", () async {
    final renamed = await repository.renameSession(sessionId: "session-fixture", title: "Renamed");
    expect(renamed.title, "Renamed");
    await repository.deleteSession(sessionId: "session-fixture");
    await repository.deleteWorktree(directory: directory, worktreePath: worktree, force: true);
    final worktreeBody = api.worktreeBody ?? fail("expected a worktree body");
    expect(worktreeBody.projectID, "project-fixture");
    expect(worktreeBody.directory, worktree);
    expect(worktreeBody.force, isTrue);
    expect(await repository.interrupt(sessionId: "session-fixture", resume: false), isTrue);
    expect(api.interruptResume, isFalse);
    await repository.addSyntheticMessage(
      sessionId: "session-fixture",
      text: "Internal fixture",
      description: "Visible fixture",
      resume: false,
    );
    final syntheticBody = api.syntheticBody ?? fail("expected a synthetic body");
    expect(syntheticBody.text, "Internal fixture");
    expect(syntheticBody.description, "Visible fixture");
    expect(syntheticBody.resume, isFalse);
    await repository.compact(sessionId: "session-fixture", promptId: null);
    for (final reply in PluginPermissionReply.values) {
      await repository.replyToPermission(sessionId: "session-fixture", requestId: "permission", reply: reply);
    }
    expect(api.decisions, [PermissionReply.once, PermissionReply.always, PermissionReply.reject]);
    final form = FormReply(answer: FormAnswer.fromJson(const <String, dynamic>{"count": 2}));
    await repository.replyToForm(sessionId: "session-fixture", formId: "form", body: form, directory: null);
    expect(api.formBody, same(form));
    await repository.cancelForm(sessionId: "session-fixture", formId: "form", directory: null);
    expect(
      api.calls,
      containsAll([
        "delete:session-fixture",
        "compact:session-fixture",
        "permission:session-fixture/permission",
        "form:session-fixture/form",
        "cancel:session-fixture/form",
      ]),
    );
  });

  test("maps targeted snapshots with the supplied session directory", () async {
    api.messages = [
      SessionMessageInfo.fromJson(const <String, dynamic>{
        "id": "message",
        "type": "assistant",
        "agent": "build",
        "model": <String, dynamic>{"id": "m", "providerID": "p"},
        "time": <String, int>{"created": 1},
        "content": <Object>[],
      }),
    ];
    final message = await repository.getMessage(
      sessionId: "session-fixture",
      messageId: "message",
      directory: worktree,
    );
    expect(((message ?? fail("expected the message")).info as PluginMessageAssistant).agent, "Build");
    expect(
      (await repository.getLatestMessage(
                sessionId: "session-fixture",
                filter: V2MessageFilter.assistant,
                directory: worktree,
              ) ??
              fail("expected the latest message"))
          .info
          .id,
      "message",
    );
    expect(api.calls, ["message:session-fixture/message", "latest:assistant"]);
    api.messages = [];
    expect(
      await repository.getLatestMessage(
        sessionId: "session-fixture",
        filter: V2MessageFilter.compaction,
        directory: worktree,
      ),
      isNull,
    );
    expect(api.agentDirectories, [worktree, worktree]);
  });

  test("distinguishes an absent inbox projection from a failed read", () async {
    expect(await repository.getMessage(sessionId: "s", messageId: "m", directory: directory), isNull);
    final failure = StateError("Fixture read failure");
    api.historyFailure = failure;
    await expectLater(
      repository.getMessage(sessionId: "s", messageId: "m", directory: directory),
      throwsA(same(failure)),
    );
    expect(api.agentDirectories, isEmpty);
  });

  test("variant selection resolves a native session override or the directory default", () async {
    api.currentSession = api.initialSession.copyWith(
      model: const ModelRef(providerID: "p", id: "m", variant: "high"),
    );
    expect(
      await repository.getSessionModel(sessionId: "session-fixture"),
      const PluginAgentModel(providerID: "p", modelID: "m", variant: "high"),
    );
    expect(api.catalogDirectories, isEmpty);
    api.currentSession = SessionInfo.fromJson({...api.initialSession.toJson(), "model": null});
    expect(
      await repository.getSessionModel(sessionId: "session-fixture"),
      PluginAgentModel(providerID: api.model.providerID, modelID: api.model.id, variant: null),
    );
    expect(api.catalogDirectories, [api.initialSession.location.directory]);
  });

  test("propagates history failures rather than returning an empty transcript", () async {
    final failure = StateError("Fixture transport failure");
    api.historyFailure = failure;
    await expectLater(repository.getMessages(sessionId: "session-fixture"), throwsA(same(failure)));
  });
}

class FakeV2Api({
  required final Project project,
  required final SessionInfo initialSession,
  required final AgentInfo agent,
  required final ProviderInfo provider,
  required final ModelInfo model,
}) implements OpenCodeV2Api {
  late List<Project> projects = [project];
  late List<SessionInfo> sessions = [initialSession];
  late SessionInfo currentSession = initialSession;
  late List<AgentInfo> agents = [agent];
  List<SessionMessageInfo> messages = [];
  final sessionQueries = <({String? directory, String? parentId})>[];
  final agentDirectories = <String>[];
  final catalogDirectories = <String?>[];
  final pendingDirectories = <String>[];
  final calls = <String>[];
  final decisions = <PermissionReply>[];
  final permissions = [
    PermissionRequest.fromJson(const <String, dynamic>{
      "id": "permission",
      "sessionID": "session-fixture",
      "action": "shell",
      "resources": <String>["pwd"],
    }),
  ];
  final forms = [
    FormInfo.fromJson(const <String, dynamic>{
      "id": "form",
      "sessionID": "session-fixture",
      "fields": <Object>[
        <String, dynamic>{"type": "integer", "key": "count"},
      ],
    }),
  ];
  final rootQueries = <String?>[];
  Object? historyFailure;
  V2CreateSessionBody? createBody;
  V2SwitchAgentBody? agentBody;
  V2SwitchModelBody? modelBody;
  V2PromptBody? promptBody;
  V2CommandBody? commandBody;
  WorktreeRemoveInput? worktreeBody;
  V2SyntheticBody? syntheticBody;
  FormReply? formBody;
  bool? interruptResume;

  @override
  Future<List<Project>> listProjects() async => projects;
  @override
  Future<LocationPublicInfo> getLocation({required String directory}) async => LocationPublicInfo(
    directory: directory,
    project: LocationPublicInfoProject(id: project.id, directory: directory, canonical: project.canonical),
  );
  @override
  Future<List<SessionInfo>> listSessions({required String? directory, required String? parentId}) async {
    sessionQueries.add((directory: directory, parentId: parentId));
    return parentId == null ? sessions : sessions.where((session) => session.parentID == parentId).toList();
  }

  int allSessionQueries = 0;

  @override
  Future<List<SessionInfo>> listAllSessions({required PluginCatalogCancellationSignal cancellation}) async {
    allSessionQueries++;
    return sessions;
  }

  @override
  Future<List<SessionInfo>> listRootSessions({required String? projectId}) async {
    rootQueries.add(projectId);
    return sessions
        .where((session) => session.parentID == null && (projectId == null || session.projectID == projectId))
        .toList();
  }

  @override
  Future<SessionInfo> getSession({required String sessionId}) async => currentSession;
  @override
  Future<List<SessionMessageInfo>> listMessages({required String sessionId}) async {
    if (historyFailure case final failure?) throw failure;
    return messages;
  }

  @override
  Future<SessionMessageInfo?> getMessage({required String sessionId, required String messageId}) async {
    if (historyFailure case final failure?) throw failure;
    calls.add("message:$sessionId/$messageId");
    return messages.firstOrNull;
  }

  @override
  Future<SessionMessageInfo?> getLatestMessage({required String sessionId, required V2MessageFilter filter}) async {
    if (historyFailure case final failure?) throw failure;
    calls.add("latest:${filter.name}");
    return messages.firstOrNull;
  }

  @override
  Future<List<AgentInfo>> listAgents({required String directory}) async {
    agentDirectories.add(directory);
    return agents;
  }

  @override
  Future<List<ProviderInfo>> listProviders({required String directory}) async {
    catalogDirectories.add(directory);
    return [provider];
  }

  @override
  Future<List<ModelInfo>> listModels({required String directory}) async {
    catalogDirectories.add(directory);
    return [model];
  }

  @override
  Future<ModelInfo?> getDefaultModel({required String directory}) async {
    catalogDirectories.add(directory);
    return model;
  }

  @override
  Future<List<SkillInfo>> listSkills({required String? directory}) async => [
    SkillInfo.fromJson(const <String, dynamic>{
      "id": "fixture-skill",
      "name": "Fixture skill name",
      "description": "Fixture skill",
      "path": "/fixture/project/.opencode/skills/fixture-skill/SKILL.md",
      "content": "Fixture instructions",
    }),
  ];

  @override
  Future<List<CommandInfo>> listCommands({required String? directory}) async {
    catalogDirectories.add(directory);
    return [
      CommandInfo.fromJson(const <String, dynamic>{"name": "review"}),
    ];
  }

  @override
  Future<Map<String, SessionActive>> getActiveSessions() async => {
    "session-fixture": const SessionActive(type: "running"),
    "child": const SessionActive(type: "running"),
  };
  @override
  Future<List<PermissionRequest>> listPermissions({required String directory}) async {
    pendingDirectories.add(directory);
    return permissions;
  }

  @override
  Future<List<FormInfo>> listForms({required String directory}) async {
    pendingDirectories.add(directory);
    return forms;
  }

  @override
  Future<SessionInfo> createSession({required V2CreateSessionBody body}) async {
    createBody = body;
    return initialSession.copyWith(title: body.title, agent: body.agent, model: body.model, location: body.location);
  }

  @override
  Future<void> switchAgent({required String sessionId, required V2SwitchAgentBody body}) async {
    calls.add("agent:$sessionId");
    agentBody = body;
  }

  @override
  Future<void> switchModel({required String sessionId, required V2SwitchModelBody body}) async {
    modelBody = body;
  }

  @override
  Future<SessionInboxUser> prompt({required String sessionId, required V2PromptBody body}) async {
    promptBody = body;
    return SessionInboxUser.fromJson(_ack(payload: <String, dynamic>{"text": body.text}));
  }

  @override
  Future<void> command({required String sessionId, required V2CommandBody body}) async {
    commandBody = body;
  }

  @override
  Future<void> renameSession({required String sessionId, required V2RenameSessionBody body}) async {
    currentSession = currentSession.copyWith(title: body.title);
  }

  @override
  Future<void> deleteSession({required String sessionId}) async {
    calls.add("delete:$sessionId");
  }

  @override
  Future<void> removeWorktree({required WorktreeRemoveInput body}) async {
    worktreeBody = body;
  }

  @override
  Future<SessionInterruptResponse> interrupt({required String sessionId, required bool resume}) async {
    interruptResume = resume;
    return const SessionInterruptResponse(interrupted: true);
  }

  @override
  Future<SessionInboxSynthetic> synthetic({required String sessionId, required V2SyntheticBody body}) async {
    syntheticBody = body;
    return SessionInboxSynthetic.fromJson(_ack(payload: <String, dynamic>{"text": body.text}));
  }

  @override
  Future<SessionInboxCompaction> compact({required String sessionId, required V2CompactBody body}) async {
    calls.add("compact:$sessionId");
    return SessionInboxCompaction.fromJson(_ack(payload: const <Object?>[]));
  }

  @override
  Future<void> replyPermission({
    required String sessionId,
    required String requestId,
    required V2PermissionReplyBody body,
  }) async {
    calls.add("permission:$sessionId/$requestId");
    decisions.add(body.decision);
  }

  @override
  Future<void> replyForm({
    required String sessionId,
    required String formId,
    required FormReply body,
    required String? directory,
  }) async {
    calls.add("form:$sessionId/$formId");
    formBody = body;
  }

  @override
  Future<void> cancelForm({required String sessionId, required String formId, required String? directory}) async {
    calls.add("cancel:$sessionId/$formId");
  }

  Map<String, dynamic> _ack({required Object payload}) => <String, dynamic>{
    "id": "inbox-fixture",
    "sessionID": "session-fixture",
    "time": <String, int>{"created": 1},
    "delivery": "queue",
    "payload": payload,
  };

  @override
  dynamic noSuchMethod(Invocation invocation) => throw StateError("Unexpected API call: ${invocation.memberName}");
}

class const _NeverCancelled() implements PluginCatalogCancellationSignal {
  @override
  bool get isCancelled => false;
}
