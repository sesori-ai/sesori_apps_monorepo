import "dart:io" show HttpStatus;

import "package:sesori_tool_interface/sesori_tool_interface.dart" show SesoriToolCaller;

import "../models/added_mcp_call.dart";
import "../repositories/models/added_mcp_server.dart";
import "../repositories/models/sesori_agent.dart";
import "../repositories/sesori_agent_repository.dart";
import "added_mcp_server_service.dart";

/// Why an agent could not list or call an added tool. Unless it is an
/// [AddedToolServerFailed] that says otherwise, nothing was called.
sealed class const AddedToolProblem();

/// The session is no orchestrator's or agent's, or its agent was retired.
final class const AddedToolNotSesori() extends AddedToolProblem;

/// The agent may use no server of that name.
final class const AddedToolUnknownServer({
  /// The ones it may use.
  required final List<String> serverNames,
}) extends AddedToolProblem;

/// The user turned the tool off.
final class const AddedToolOff() extends AddedToolProblem;

/// The user wants to be asked before each call.
final class const AddedToolAsksEachTime() extends AddedToolProblem;

/// The server, added without a key, now asks for one.
final class const AddedToolKeyNeeded() extends AddedToolProblem;

final class const AddedToolKeyRefused() extends AddedToolProblem;

/// The server takes the key, but not for this call.
final class const AddedToolKeyHasNoRight() extends AddedToolProblem;

/// The server's key is gone from the computer's secret store.
final class const AddedToolKeyGone() extends AddedToolProblem;

/// The computer's secret store, which holds the server's key, did not open.
final class const AddedToolNoSecretStore() extends AddedToolProblem;

/// The server no longer takes the user's sign-in in the browser, or it is gone
/// from the computer's secret store.
final class const AddedToolSignInEnded() extends AddedToolProblem;

/// The server takes the user's sign-in in the browser, but not for this call.
final class const AddedToolSignInHasNoRight() extends AddedToolProblem;

final class const AddedToolServerFailed({
  required final AddedMcpProblem problem,

  /// Whether a call was sent and may have run, so it must not just be
  /// repeated.
  required final bool callMayHaveRun,
}) extends AddedToolProblem;

final class const AddedToolException({
  required final AddedToolProblem problem,

  /// The server it is about, once one was found.
  required final String? serverName,

  /// What using the server failed with, if it was asked.
  required final Exception? innerError,
}) implements Exception {
  @override
  String toString() => "AddedToolException(${problem.runtimeType})";
}

/// One server's part of a list.
sealed class const AddedToolListing({required final String serverName});

final class const AddedToolsListed({
  required super.serverName,

  /// Without the ones that are off.
  required final List<AddedMcpTool> tools,
}) extends AddedToolListing;

final class const AddedToolsNotListed({
  required super.serverName,
  required final AddedToolProblem problem,
}) extends AddedToolListing;

/// The tools of added MCP servers, as the orchestrators and agents use them.
/// Every list and call checks anew who asks, which servers it may use and how
/// the user set the tool.
class AddedToolService({
  required final SesoriAgentRepository _agents,
  required final AddedMcpServerService _servers,
}) {
  /// The servers [agent] may use, for its brief too.
  Future<List<AddedMcpServer>> serversOf({required SesoriAgent agent}) async => [
    for (final server in await _servers.serversOf(profileId: agent.profileId))
      if (server.access.allows(agentId: agent.id)) server,
  ];

  /// What each server the caller may use offers it, or only the one called
  /// [serverName]. One that fails doesn't keep the others back.
  Future<List<AddedToolListing>> list({required SesoriToolCaller caller, required String? serverName}) async {
    final servers = await _serversOfCaller(caller: caller);
    return await Future.wait([
      for (final server in serverName == null ? servers : [_named(name: serverName, servers: servers)])
        _listingOf(server: server),
    ]);
  }

  /// Calls [tool] of the server called [serverName], once.
  Future<({String serverName, AddedMcpCallOutcome outcome})> call({
    required SesoriToolCaller caller,
    required String serverName,
    required String tool,
    required Map<String, dynamic> arguments,
  }) async {
    final server = _named(
      name: serverName,
      servers: await _serversOfCaller(caller: caller),
    );
    switch (server.settingOf(tool: tool)) {
      case AddedMcpToolSetting.alwaysAllow:
        break;
      case AddedMcpToolSetting.askEachTime:
        throw AddedToolException(problem: const AddedToolAsksEachTime(), serverName: server.name, innerError: null);
      case AddedMcpToolSetting.off:
        throw AddedToolException(problem: const AddedToolOff(), serverName: server.name, innerError: null);
    }
    final outcome = await _use(
      server: server,
      work: () => _servers.callTool(id: server.id, tool: tool, arguments: arguments),
    );
    return (
      serverName: server.name,
      outcome: switch (outcome) {
        AddedMcpUnknownTool(:final toolNames) => AddedMcpUnknownTool(
          toolNames: [
            for (final name in toolNames)
              if (_isOn(server: server, tool: name)) name,
          ],
        ),
        AddedMcpWrongInputs() || AddedMcpCallResult() => outcome,
      },
    );
  }

  Future<List<AddedMcpServer>> _serversOfCaller({required SesoriToolCaller caller}) async {
    final agent = await _agents.agentForSession(sessionId: caller.sessionId);
    if (agent == null) {
      throw const AddedToolException(problem: AddedToolNotSesori(), serverName: null, innerError: null);
    }
    return await serversOf(agent: agent);
  }

  static AddedMcpServer _named({required String name, required List<AddedMcpServer> servers}) {
    for (final server in servers) {
      if (isSameAddedMcpServerName(name: server.name, other: name.trim())) return server;
    }
    throw AddedToolException(
      problem: AddedToolUnknownServer(serverNames: [for (final server in servers) server.name]),
      serverName: null,
      innerError: null,
    );
  }

  Future<AddedToolListing> _listingOf({required AddedMcpServer server}) async {
    try {
      final tools = await _use(
        server: server,
        work: () => _servers.listTools(id: server.id),
      );
      return AddedToolsListed(
        serverName: server.name,
        tools: [
          for (final tool in tools)
            if (_isOn(server: server, tool: tool.name)) tool,
        ],
      );
    } on AddedToolException catch (error) {
      return AddedToolsNotListed(serverName: server.name, problem: error.problem);
    }
  }

  static bool _isOn({required AddedMcpServer server, required String tool}) =>
      server.settingOf(tool: tool) != AddedMcpToolSetting.off;

  static Future<T> _use<T>({required AddedMcpServer server, required Future<T> Function() work}) async {
    try {
      return await work();
    } on AddedMcpException catch (error, stackTrace) {
      final problem = switch (error.problem) {
        _ when AddedMcpServerService.isSignInRefused(error: error, hasSignIn: server.hasSignIn) =>
          switch (server.signIn) {
            AddedMcpNoSignIn() => const AddedToolKeyNeeded(),
            AddedMcpKeySignIn() => const AddedToolKeyRefused(),
            AddedMcpBrowserSignIn() => const AddedToolSignInEnded(),
          },
        AddedMcpHttpStatusProblem(status: HttpStatus.forbidden) when server.signIn is AddedMcpKeySignIn =>
          const AddedToolKeyHasNoRight(),
        AddedMcpHttpStatusProblem(status: HttpStatus.forbidden) when server.signIn is AddedMcpBrowserSignIn =>
          const AddedToolSignInHasNoRight(),
        final problem && (AddedMcpHttpStatusProblem() || AddedMcpConnectionProblem()) => AddedToolServerFailed(
          problem: problem,
          callMayHaveRun: error.callMayHaveRun,
        ),
      };
      Error.throwWithStackTrace(
        AddedToolException(problem: problem, serverName: server.name, innerError: error),
        stackTrace,
      );
    } on AddedMcpRefusedException catch (error, stackTrace) {
      final problem = switch (error.refusal) {
        AddedMcpRefusal.keyMissing =>
          server.signIn is AddedMcpBrowserSignIn ? const AddedToolSignInEnded() : const AddedToolKeyGone(),
        AddedMcpRefusal.noSecretStore => const AddedToolNoSecretStore(),
        // Removed since it was found.
        AddedMcpRefusal.unknownServer => const AddedToolServerFailed(
          problem: AddedMcpConnectionProblem(kind: AddedMcpProblemKind.closed),
          callMayHaveRun: false,
        ),
        // Only storing a server refuses for these.
        AddedMcpRefusal.invalidName ||
        AddedMcpRefusal.nameTaken ||
        AddedMcpRefusal.invalidAddress ||
        AddedMcpRefusal.invalidKey ||
        AddedMcpRefusal.keyTooLong ||
        AddedMcpRefusal.signInTooLong ||
        AddedMcpRefusal.keyNeeded ||
        AddedMcpRefusal.unknownAgent => throw StateError("Using a server refused with ${error.refusal.name}"),
      };
      Error.throwWithStackTrace(
        AddedToolException(problem: problem, serverName: server.name, innerError: error),
        stackTrace,
      );
    }
  }
}
