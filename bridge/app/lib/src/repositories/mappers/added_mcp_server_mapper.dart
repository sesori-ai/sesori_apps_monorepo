import "dart:io" show HttpStatus;

import "package:sesori_shared/sesori_shared.dart";

import "../../models/added_mcp_call.dart";
import "../models/added_mcp_server.dart";
import "../models/sesori_agent.dart";

extension AddedMcpServerMapper on AddedMcpServer {
  /// The server as Settings › MCP servers lists it, without its key.
  AddedMcpServerSummary toSummary() => AddedMcpServerSummary(
    id: id,
    name: name,
    signIn: switch (signIn) {
      AddedMcpNoSignIn() => AddedMcpServerSignIn.none,
      AddedMcpKeySignIn() => AddedMcpServerSignIn.key,
    },
    status: switch (state) {
      AddedMcpServerState.ready => AddedMcpServerStatus.ready,
      AddedMcpServerState.signInNeeded => AddedMcpServerStatus.signInNeeded,
    },
    users: switch (access) {
      AddedMcpAllAgents() => AddedMcpServerUsers.all,
      AddedMcpChosenAgents(:final agentIds) => agentIds.isEmpty ? AddedMcpServerUsers.none : AddedMcpServerUsers.some,
    },
    toolCount: toolCount,
  );

  /// How the server is reached now, as a request to change it shows it.
  McpServerSetupConnection toSetupConnection() => webConnection(
    address: address,
    needsKey: switch (signIn) {
      AddedMcpNoSignIn() => false,
      AddedMcpKeySignIn() => true,
    },
  );
}

/// A connection by web address, as a setup request shows it.
McpServerSetupConnection webConnection({required Uri address, required bool needsKey}) => McpServerSetupConnection.web(
  address: "$address",
  signIn: needsKey ? AddedMcpServerSignIn.key : AddedMcpServerSignIn.none,
);

extension AddedMcpAccessMapper on AddedMcpAccess {
  /// Who may use a server, as a setup request shows it. [members] are the
  /// profile's.
  McpServerSetupAccess toSetupAccess({required List<SesoriAgent> members}) => switch (this) {
    AddedMcpAllAgents() => const McpServerSetupAccess.allAgents(),
    AddedMcpChosenAgents(:final agentIds) => McpServerSetupAccess.chosenAgents(
      agents: [
        for (final member in members)
          if (agentIds.contains(member.id))
            McpServerSetupAgent(
              id: member.id,
              name: switch (member.role) {
                SesoriAgentRole.orchestrator => "Sesori",
                SesoriAgentRole.agent => member.name,
              },
            ),
      ],
    ),
  };
}

extension McpServerSetupAccessMapper on McpServerSetupAccess {
  AddedMcpAccess toStored() => switch (this) {
    McpServerSetupAllAgents() => const AddedMcpAllAgents(),
    McpServerSetupChosenAgents(:final agents) => AddedMcpChosenAgents(
      agentIds: {for (final agent in agents) agent.id},
    ),
    McpServerSetupAccessUnknown() => throw StateError("A setup request has an unknown access"),
  };
}

extension AddedMcpRefusalMapper on AddedMcpRefusal {
  AddedMcpServerProblem toAddProblem() => switch (this) {
    AddedMcpRefusal.invalidName => AddedMcpServerProblem.invalidName,
    AddedMcpRefusal.nameTaken => AddedMcpServerProblem.nameTaken,
    AddedMcpRefusal.invalidAddress => AddedMcpServerProblem.invalidAddress,
    AddedMcpRefusal.invalidKey => AddedMcpServerProblem.invalidKey,
    AddedMcpRefusal.keyTooLong => AddedMcpServerProblem.keyTooLong,
    AddedMcpRefusal.noSecretStore => AddedMcpServerProblem.noSecretStore,
    AddedMcpRefusal.unknownServer ||
    AddedMcpRefusal.keyNeeded ||
    AddedMcpRefusal.keyMissing ||
    AddedMcpRefusal.unknownAgent => throw StateError("Adding for all agents never ends with $name"),
  };
}

extension AddedMcpProblemMapper on AddedMcpProblem {
  /// Why a server tried with a key, or without one, was not added.
  AddedMcpServerProblem toAddProblem({required bool hasKey}) => switch (this) {
    AddedMcpHttpStatusProblem(:final status) => switch (status) {
      HttpStatus.unauthorized => hasKey ? AddedMcpServerProblem.keyRefused : AddedMcpServerProblem.keyNeeded,
      HttpStatus.forbidden => hasKey ? AddedMcpServerProblem.keyRefused : AddedMcpServerProblem.accessRefused,
      HttpStatus.tooManyRequests || >= 500 => AddedMcpServerProblem.serverError,
      _ => AddedMcpServerProblem.notAnMcpServer,
    },
    AddedMcpConnectionProblem(:final kind) => switch (kind) {
      AddedMcpProblemKind.unreachable => AddedMcpServerProblem.unreachable,
      AddedMcpProblemKind.timeout => AddedMcpServerProblem.timeout,
      AddedMcpProblemKind.redirect || AddedMcpProblemKind.otherAddress => AddedMcpServerProblem.redirect,
      AddedMcpProblemKind.tooLarge => AddedMcpServerProblem.tooLarge,
      AddedMcpProblemKind.compressed => AddedMcpServerProblem.compressed,
      AddedMcpProblemKind.invalidAnswer => AddedMcpServerProblem.notAnMcpServer,
      AddedMcpProblemKind.serverError => AddedMcpServerProblem.serverError,
      AddedMcpProblemKind.closed => AddedMcpServerProblem.cancelled,
    },
  };
}
