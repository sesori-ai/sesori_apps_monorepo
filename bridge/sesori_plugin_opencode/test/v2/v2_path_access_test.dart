import "dart:io";

import "package:opencode_plugin/src/v2/mappers/v2_form_answer_mapper.dart";
import "package:opencode_plugin/src/v2/mappers/v2_form_answer_validator.dart";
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
import "package:path/path.dart" as p;
import "package:sesori_plugin_interface/plugin_interface_testing.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

const _models = V2ModelMapper(pluginId: "fixture-plugin");

void main() {
  late String documents;
  late String thesis;
  late String alias;
  late _Repository repository;

  setUp(() {
    final root = Directory.systemTemp.createTempSync("opencode_v2_path_access_").resolveSymbolicLinksSync();
    addTearDown(() => Directory(root).deleteSync(recursive: true));
    documents = p.join(root, "Documents");
    thesis = p.join(documents, "thesis");
    Directory(thesis).createSync(recursive: true);
    alias = p.join(root, "thesis-link");
    Link(alias).createSync(thesis);
    repository = _Repository();
  });

  OpenCodeV2Service service({required PathAccessGuard pathAccess}) => OpenCodeV2Service(
    repository: repository,
    mcpAuthentication: V2McpAuthenticationService(
      repository: repository,
      pollInterval: const Duration(milliseconds: 1),
    ),
    sesoriTools: null,
    tracker: OpenCodeV2ActivityTracker(),
    compactions: OpenCodeV2CompactionTracker(),
    commandEchoes: OpenCodeV2CommandEchoTracker(),
    turnUsage: OpenCodeV2TurnUsageTracker(),
    mapper: const V2EventMapper(modelMapper: _models, messageMapper: V2MessageMapper()),
    modelMapper: _models,
    formAnswerMapper: const V2FormAnswerMapper(),
    formAnswerValidator: const V2FormAnswerValidator(),
    pathAccess: pathAccess,
  );

  test("a folder the guard refuses is asked about as reported, and nothing in it is touched", () async {
    final guarded = service(
      pathAccess: _Refusing(folder: documents, alias: alias),
    );
    final touches = RecordingIOOverrides();

    await IOOverrides.runWithIOOverrides(() async {
      await guarded.getSessions(projectId: alias);
      await guarded.getProject(projectId: thesis);
    }, touches);

    expect(touches.touchedUnder(folder: documents), isEmpty);
    expect(touches.touchedUnder(folder: alias), isEmpty);
    expect(repository.directories, [alias, thesis]);
  });

  test("a folder the guard allows is resolved through its links, as OpenCode watches only real paths", () async {
    await service(pathAccess: const AllPathsReadable()).getSessions(projectId: alias);

    expect(repository.directories, [thesis]);
  });

  test(
    "a session the user creates resolves its folder through links even where background reads are refused",
    () async {
      await service(
        pathAccess: _Refusing(folder: documents, alias: alias),
      ).createSession(
        directory: alias,
        parentSessionId: null,
        parts: const [],
        agent: null,
        model: null,
        variant: null,
      );

      expect(repository.created, [thesis]);
    },
  );
}

/// Refuses [folder] and anything in it, and [alias], which links into it.
class _Refusing({required final String folder, required final String alias}) implements PathAccessGuard {
  @override
  Future<bool> mayRead({required String path}) async =>
      !(path == alias || p.equals(folder, path) || p.isWithin(folder, path));
}

/// Records the folder each project and session lookup is sent for.
class _Repository() implements OpenCodeV2Repository {
  final directories = <String>[];
  final created = <String>[];

  @override
  Future<PluginSession> createSession({
    required String directory,
    required String? title,
    required String? agent,
    required PluginAgentModel? model,
  }) async {
    created.add(directory);
    return PluginSession(
      id: "ses_1",
      projectID: directory,
      directory: directory,
      parentID: null,
      title: null,
      time: null,
    );
  }

  @override
  Future<List<PluginSession>> getSessions({required String directory}) async {
    directories.add(directory);
    return const [];
  }

  @override
  Future<PluginProject> getProject({required String directory}) async {
    directories.add(directory);
    return PluginProject(id: directory, directory: directory);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
