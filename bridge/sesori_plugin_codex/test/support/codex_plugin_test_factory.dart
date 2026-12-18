import "dart:async";

import "package:codex_plugin/codex_plugin.dart";
import "package:codex_plugin/src/api/codex_tool_outcome_storage.dart";
import "package:codex_plugin/src/repositories/codex_tool_outcome_repository.dart";
import "package:codex_plugin/src/repositories/codex_transcript_summary_repository.dart";
import "package:codex_plugin/src/services/codex_account_server_service.dart";
import "package:codex_plugin/src/services/codex_idle_thread_release_service.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "codex_account_server_test_support.dart";
import "fake_sesori_mcp_access.dart";
import "memory_host_json_store.dart";

CodexPlugin createInjectedCodexPlugin({
  required String serverUrl,
  required Map<String, String> environment,
  required String projectCwd,
  required CodexAppServerClient Function()? clientFactory,
  required Duration keepaliveInterval,
  required CodexToolOutcomeRepository toolOutcomeRepository,
  required Future<void> runtimeExit,
  SesoriMcpAccess? sesoriMcp,
  Duration? idleThreadTimeout,
  CodexAccountServerService? accountServers,
}) {
  return buildCodexPlugin(
    serverUrl: serverUrl,
    environment: environment,
    clock: const ServerClock(),
    toolOutcomeRepository: toolOutcomeRepository,
    launchDirectory: projectCwd,
    clientFactory: clientFactory,
    onConnected: null,
    onDisconnected: null,
    runtimeExit: runtimeExit,
    keepaliveInterval: keepaliveInterval,
    idleThreadTimeout: idleThreadTimeout ?? CodexIdleThreadReleaseService.idleTimeout,
    rolloutPollInterval: const Duration(milliseconds: 10),
    sesoriMcp: sesoriMcp ?? FakeSesoriMcpAccess(enabled: false),
    accountServers: accountServers ?? unusedAccountServers(),
    summaries: CodexTranscriptSummaryRepository(
      processes: _UnusedProcesses(),
      executable: "codex",
      launchEnvironment: ({required accountId}) => throw StateError("no summary in this test"),
    ),
  );
}

/// An app-server process that keeps running.
final Future<void> runningCodexRuntime = Completer<void>().future;

/// An app-server process that has already exited.
final Future<void> exitedCodexRuntime = Future<void>.value();

CodexToolOutcomeRepository createMemoryCodexToolOutcomeRepository() {
  return CodexToolOutcomeRepository(
    storage: CodexToolOutcomeStorage(
      store: MemoryHostJsonStore(),
      clock: const ServerClock(),
    ),
  );
}

class _UnusedProcesses() implements HostProcessService {
  @override
  dynamic noSuchMethod(Invocation invocation) => throw StateError("no process in this test");
}
