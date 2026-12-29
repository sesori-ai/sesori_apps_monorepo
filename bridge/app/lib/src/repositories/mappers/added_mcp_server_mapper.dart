import "dart:io" show HttpStatus;

import "package:sesori_shared/sesori_shared.dart"
    show AddedMcpServerProblem, AddedMcpServerSignIn, AddedMcpServerStatus, AddedMcpServerSummary, AddedMcpServerUsers;

import "../../models/added_mcp_call.dart";
import "../models/added_mcp_server.dart";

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
