// Local smoke test for the Cursor backend. Drives CursorPlugin directly
// against a real `agent acp` — no relay, no Sesori account needed.
//
// Prereqs: the Cursor CLI (`agent`) on PATH, authenticated (`agent login`),
// and recent enough to expose the `acp` subcommand (`agent update`).
//
// Usage:
//   dart run tool/cursor_smoke.dart "Reply with exactly: hello world"
import "dart:io";

import "package:cursor_plugin/cursor_plugin.dart";
import "package:sesori_bridge/src/server/api/runtime_file_api.dart";
import "package:sesori_bridge/src/server/host/bridge_host_json_store.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart"
    show IoHostExecutableLocator, resolveUserHomeDirectory;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

Future<void> main(List<String> args) async {
  final stateDirectory = Directory.systemTemp.createTempSync("cursor-smoke");
  try {
    await _smoke(args: args, stateDirectory: stateDirectory);
  } finally {
    stateDirectory.deleteSync(recursive: true);
  }
  exit(0);
}

Future<void> _smoke({required List<String> args, required Directory stateDirectory}) async {
  final prompt = args.isEmpty ? "Reply with exactly: hello world" : args.first;
  final cwd = Directory.current.path;
  final binary =
      const IoHostExecutableLocator(platformIsWindows: null).resolve(
        executable: CursorBinary.defaultBinary,
        environment: Platform.environment,
        workingDirectory: cwd,
      ) ??
      CursorBinary.defaultBinary;
  final plugin = CursorPlugin(
    binaryPath: binary,
    sesoriMcp: null,
    launchDirectory: cwd,
    apiEndpoint: null,
    processFactory: defaultAcpProcessFactory,
    workspaceTrust: CursorWorkspaceTrustService(
      repository: CursorWorkspaceTrustRepository(
        api: CursorAcpApi(
          launchSpec: CursorBinary.launchSpec(binary: binary, cwd: cwd, apiEndpoint: null),
          processFactory: defaultAcpProcessFactory,
          pluginId: CursorPlugin.pluginId,
        ),
      ),
      homeDirectory: resolveUserHomeDirectory(environment: Platform.environment),
      pluginId: CursorPlugin.pluginId,
    ),
    sessionCleanupService: CursorSessionCleanupService(
      repository: CursorSessionStorageRepository(
        api: const CursorSessionStorageApi(),
      ),
      environment: Platform.environment,
    ),
    sesoriServerNames: await CursorSesoriServerNameRepository.load(
      store: BridgeHostJsonStore(
        fileApi: RuntimeFileApi(runtimeDirectory: stateDirectory.path),
      ),
    ),
  );
  final assistant = StringBuffer();

  plugin.events.listen((e) {
    if (e is BridgeSseMessagePartDelta) assistant.write(e.delta);
    if (e is BridgeSsePermissionAsked) {
      stdout.writeln("[permission asked] ${e.tool}: ${e.description}");
    }
    if (e is BridgeSseQuestionAsked) {
      stdout.writeln("[question asked] ${e.questions}");
    }
  });

  stdout.writeln("connected: ${await plugin.ensureConnected()}");

  final session = await plugin.createSession(
    accountId: null,
    origin: PluginPromptOrigin.user,
    fastMode: false,
    directory: cwd,
    parentSessionId: null,
    parts: [PluginPromptPart.text(text: prompt)],
    userVisibleText: prompt,
    variant: null,
    agent: null,
    model: null,
  );
  stdout.writeln("session: ${session.id}");

  // Wait for the turn to finish (status flips back to idle).
  final statuses = await _waitIdle(plugin, sessionId: session.id, timeout: const Duration(seconds: 90));
  stdout.writeln("status: $statuses");
  stdout.writeln("assistant: ${assistant.toString().trim()}");

  final agents = await plugin.getAgents(projectId: cwd);
  stdout.writeln("agents: ${agents.map((a) => '${a.name} (${a.model?.modelID})').toList()}");
  final providers = await plugin.getProviders(projectId: cwd);
  stdout.writeln(
    "providers: ${providers.providers.length}, "
    "models: ${providers.providers.isEmpty ? 0 : providers.providers.first.models.length}",
  );

  await plugin.dispose();
}

Future<String> _waitIdle(BridgePluginApi plugin, {required String sessionId, required Duration timeout}) async {
  final deadline = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(deadline)) {
    final statuses = await plugin.getSessionStatuses();
    final status = statuses[sessionId];
    if (status is PluginSessionStatusIdle) return "idle";
    await Future<void>.delayed(const Duration(milliseconds: 250));
  }
  return "timeout";
}
