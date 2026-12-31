import "dart:io" show HttpStatus;

import "package:sesori_shared/sesori_shared.dart";

import "../../models/added_mcp_call.dart";
import "../models/added_mcp_browser_sign_in.dart";
import "../models/added_mcp_server.dart";
import "../models/sesori_agent.dart";

extension AddedMcpServerMapper on AddedMcpServer {
  /// The server as Settings › MCP servers lists it, without its key or
  /// tokens.
  AddedMcpServerSummary toSummary() => AddedMcpServerSummary(
    id: id,
    name: name,
    signIn: switch (signIn) {
      AddedMcpNoSignIn() => AddedMcpServerSignIn.none,
      AddedMcpKeySignIn() => AddedMcpServerSignIn.key,
      AddedMcpBrowserSignIn() => AddedMcpServerSignIn.browser,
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
  /// Why adding a server for all agents, or signing in to one, failed.
  AddedMcpServerProblem toAddProblem() => switch (this) {
    AddedMcpRefusal.invalidName => AddedMcpServerProblem.invalidName,
    AddedMcpRefusal.nameTaken => AddedMcpServerProblem.nameTaken,
    AddedMcpRefusal.invalidAddress => AddedMcpServerProblem.invalidAddress,
    AddedMcpRefusal.invalidKey => AddedMcpServerProblem.invalidKey,
    AddedMcpRefusal.keyTooLong => AddedMcpServerProblem.keyTooLong,
    AddedMcpRefusal.signInTooLong => AddedMcpServerProblem.signInTooLong,
    AddedMcpRefusal.noSecretStore => AddedMcpServerProblem.noSecretStore,
    AddedMcpRefusal.unknownServer => AddedMcpServerProblem.serverChanged,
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

  /// Why a sign-in in the browser did not start. A server may take only apps it
  /// knows.
  AddedMcpServerProblem toSignInStartProblem() => switch (this) {
    AddedMcpHttpStatusProblem(status: HttpStatus.badRequest || HttpStatus.unauthorized || HttpStatus.forbidden) ||
    AddedMcpConnectionProblem(
      kind: AddedMcpProblemKind.invalidAnswer,
    ) => AddedMcpServerProblem.browserSignInUnavailable,
    AddedMcpHttpStatusProblem() || AddedMcpConnectionProblem() => toAddProblem(hasKey: true),
  };

  /// Why a server the user just signed in to in the browser was not stored.
  AddedMcpServerProblem toSignInProblem() => switch (this) {
    AddedMcpHttpStatusProblem(status: HttpStatus.unauthorized || HttpStatus.forbidden) ||
    AddedMcpConnectionProblem(kind: AddedMcpProblemKind.invalidAnswer) => AddedMcpServerProblem.signInRefused,
    AddedMcpHttpStatusProblem() || AddedMcpConnectionProblem() => toAddProblem(hasKey: true),
  };
}

extension AddedMcpSignInProblemMapper on AddedMcpSignInProblem {
  AddedMcpServerProblem toAddProblem() => switch (this) {
    AddedMcpSignInProblem.unavailable => AddedMcpServerProblem.browserSignInUnavailable,
    AddedMcpSignInProblem.addressRefused => AddedMcpServerProblem.signInAddressRefused,
    AddedMcpSignInProblem.declined => AddedMcpServerProblem.signInDeclined,
    AddedMcpSignInProblem.expired => AddedMcpServerProblem.signInExpired,
    AddedMcpSignInProblem.returnRefused => AddedMcpServerProblem.signInReturnRefused,
    AddedMcpSignInProblem.refused => AddedMcpServerProblem.signInRefused,
    AddedMcpSignInProblem.serverChanged => AddedMcpServerProblem.serverChanged,
  };
}
