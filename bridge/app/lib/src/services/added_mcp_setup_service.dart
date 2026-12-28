import "package:sesori_tool_interface/sesori_tool_interface.dart" show SesoriToolCaller;

import "../repositories/models/added_mcp_server.dart";
import "../repositories/models/sesori_agent.dart";
import "../repositories/sesori_agent_repository.dart";
import "added_mcp_server_service.dart";
import "secret_label.dart";

/// Why Sesori could not set up an added MCP server. Nothing changed.
sealed class const AddedMcpSetupRefusal();

/// The session is no orchestrator's or agent's, or its agent was retired.
final class const AddedMcpSetupNotSesori() extends AddedMcpSetupRefusal;

/// An agent called; it has to ask Sesori.
final class const AddedMcpSetupOrchestratorOnly() extends AddedMcpSetupRefusal;

final class const AddedMcpSetupUnknownServer({
  /// The ones of the profile.
  required final List<String> serverNames,
}) extends AddedMcpSetupRefusal;

final class const AddedMcpSetupUnknownAgent({required final String agentId}) extends AddedMcpSetupRefusal;

/// Too long, more than one line or with hidden characters.
final class const AddedMcpSetupInvalidPurpose() extends AddedMcpSetupRefusal;

final class const AddedMcpSetupRefusedException({required final AddedMcpSetupRefusal refusal}) implements Exception {
  @override
  String toString() => "AddedMcpSetupRefusedException(${refusal.runtimeType})";
}

/// Who may use an added MCP server now, by name.
final class const AddedMcpServerUse({
  required final AddedMcpServer server,

  /// Whether the calling orchestrator itself may use it.
  required final bool sesoriMayUse,

  /// The agents chosen by name; empty for a server for all.
  required final List<String> agentNames,
});

/// What Sesori itself does with the added MCP servers of its profile: it gives
/// them to agents and says what they are for.
class AddedMcpSetupService({
  required final SesoriAgentRepository _agents,
  required final AddedMcpServerService _servers,
}) {
  /// How a tool call names the orchestrator beside the agents' ids.
  static const String sesoriId = "sesori";

  /// It stands in the brief of each agent that may use the server.
  static const int maxPurposeLength = 120;

  /// Gives the server called [serverName] to the agents [giveTo] and takes it
  /// from [takeFrom], or gives it to all with [toAll]. A non-null [purpose]
  /// replaces what it is for. Needs no yes from the user.
  Future<AddedMcpServerUse> updateServer({
    required SesoriToolCaller caller,
    required String serverName,
    required bool toAll,
    required List<String> giveTo,
    required List<String> takeFrom,
    required String? purpose,
  }) async {
    final orchestrator = await _orchestrator(caller: caller);
    final trimmedPurpose = purpose?.trim();
    if (trimmedPurpose != null && !_isShortLine(text: trimmedPurpose, maxLength: maxPurposeLength)) {
      throw const AddedMcpSetupRefusedException(refusal: AddedMcpSetupInvalidPurpose());
    }
    final server = await _named(name: serverName, profileId: orchestrator.profileId);
    final members = await _agents.membersOfProfile(profileId: orchestrator.profileId);
    final updated = await _servers.setUse(
      id: server.id,
      toAll: toAll,
      giveTo: _memberIds(ids: giveTo, members: members),
      takeFrom: _memberIds(ids: takeFrom, members: members),
      purpose: trimmedPurpose,
    );
    return AddedMcpServerUse(
      server: updated,
      sesoriMayUse: updated.access.allows(agentId: orchestrator.id),
      agentNames: switch (updated.access) {
        AddedMcpAllAgents() => const [],
        AddedMcpChosenAgents(:final agentIds) => [
          for (final member in members)
            if (member.role == SesoriAgentRole.agent && agentIds.contains(member.id)) member.name,
        ],
      },
    );
  }

  Future<SesoriAgent> _orchestrator({required SesoriToolCaller caller}) async {
    final member =
        await _agents.agentForSession(sessionId: caller.sessionId) ??
        (throw const AddedMcpSetupRefusedException(refusal: AddedMcpSetupNotSesori()));
    return switch (member.role) {
      SesoriAgentRole.orchestrator => member,
      SesoriAgentRole.agent => throw const AddedMcpSetupRefusedException(refusal: AddedMcpSetupOrchestratorOnly()),
    };
  }

  Future<AddedMcpServer> _named({required String name, required String profileId}) async {
    final servers = await _servers.serversOf(profileId: profileId);
    return servers
            .where((server) => isSameAddedMcpServerName(name: server.name, other: name.trim()))
            .firstOrNull ??
        (throw AddedMcpSetupRefusedException(
          refusal: AddedMcpSetupUnknownServer(serverNames: [for (final server in servers) server.name]),
        ));
  }

  static Set<String> _memberIds({required List<String> ids, required List<SesoriAgent> members}) => {
    for (final id in ids)
      members
              .where((member) => id == (member.role == SesoriAgentRole.orchestrator ? sesoriId : member.id))
              .firstOrNull
              ?.id ??
          (throw AddedMcpSetupRefusedException(refusal: AddedMcpSetupUnknownAgent(agentId: id))),
  };

  static bool _isShortLine({required String text, required int maxLength}) =>
      text.length <= maxLength && !text.contains(RegExp(r"[\t\r\n]")) && !hasHiddenCharacters(text: text);
}
