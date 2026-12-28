import "dart:async";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart";
import "package:sesori_tool_interface/sesori_tool_interface.dart" show SesoriToolCaller;

import "../models/added_mcp_call.dart";
import "../repositories/mappers/added_mcp_server_mapper.dart";
import "../repositories/models/added_mcp_server.dart";
import "../repositories/models/sesori_agent.dart";
import "../repositories/models/todo.dart";
import "../repositories/sesori_agent_repository.dart";
import "added_mcp_server_service.dart";
import "added_mcp_setup_text_builder.dart";
import "inbox_service.dart";
import "secret_label.dart";
import "session_notice_service.dart";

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

/// Its [AddedMcpSetupInvalidPurpose], for the line on why Sesori asks.
final class const AddedMcpSetupInvalidWhy() extends AddedMcpSetupRefusal;

/// The server has the address already.
final class const AddedMcpSetupSameAddress() extends AddedMcpSetupRefusal;

final class const AddedMcpSetupRefusedException({required final AddedMcpSetupRefusal refusal}) implements Exception {
  @override
  String toString() => "AddedMcpSetupRefusedException(${refusal.runtimeType})";
}

/// The setup request was answered, replaced or withdrawn while its server was
/// tried.
final class const _RequestClosedException() implements Exception;

/// Who may use an added MCP server now, by name.
final class const AddedMcpServerUse({
  required final AddedMcpServer server,

  /// Whether the calling orchestrator itself may use it.
  required final bool sesoriMayUse,

  /// The agents chosen by name; empty for a server for all.
  required final List<String> agentNames,
});

/// What Sesori itself does with the added MCP servers of its profile: it asks
/// the user for one, gives them to agents and says what they are for.
///
/// A request is an approval To-do the bridge fills in itself. It never
/// changes: asking again for the same name replaces it. Only the user answers
/// it, and what they allow is exactly what it shows. The key they enter goes to
/// the server and the secret store, nowhere else.
class AddedMcpSetupService({
  required final SesoriAgentRepository _agents,
  required final AddedMcpServerService _servers,
  required final InboxService _inbox,
  required final SessionNoticeService _notices,
  required final AddedMcpSetupTextBuilder _texts,
}) {
  /// How a tool call names the orchestrator beside the agents' ids.
  static const String sesoriId = "sesori";

  /// It stands in the brief of each agent that may use the server.
  static const int maxPurposeLength = 120;
  static const int maxWhyLength = 300;

  /// Asks the user to add the server [name] at [address], for the agents
  /// [agentIds] or for all with [toAll]. Throws
  /// [AddedMcpSetupRefusedException], or [AddedMcpRefusedException] for a name,
  /// address or key that can't be stored.
  Future<Todo> requestServer({
    required SesoriToolCaller caller,
    required String name,
    required String address,
    required bool needsKey,
    required bool toAll,
    required List<String> agentIds,
    required String purpose,
    required String why,
  }) async {
    final orchestrator = await _orchestrator(caller: caller);
    final members = await _agents.membersOfProfile(profileId: orchestrator.profileId);
    final access = toAll
        ? const AddedMcpAllAgents()
        : AddedMcpChosenAgents(
            agentIds: _memberIds(ids: agentIds, members: members),
          );
    final valid = await _servers.checkNew(
      profileId: orchestrator.profileId,
      name: name,
      address: address,
      needsKey: needsKey,
      access: access,
    );
    return await _file(
      orchestrator: orchestrator,
      setup: SesoriApprovalMcpServerSetup(
        serverName: valid.name,
        connection: _web(address: valid.address, needsKey: needsKey),
        replaces: null,
        access: _shown(access: access, members: members),
        purpose: _purpose(text: purpose),
        why: _why(text: why),
      ),
    );
  }

  /// Asks the user to change the address of the added server [name], whose
  /// agents and tool settings stay. Throws as [requestServer].
  Future<Todo> requestAddressChange({
    required SesoriToolCaller caller,
    required String name,
    required String address,
    required bool needsKey,
    required String why,
  }) async {
    final orchestrator = await _orchestrator(caller: caller);
    final server = await _named(name: name, profileId: orchestrator.profileId);
    final newAddress = _servers.checkAddress(address: address, needsKey: needsKey);
    if (newAddress == server.address) {
      throw const AddedMcpSetupRefusedException(refusal: AddedMcpSetupSameAddress());
    }
    return await _file(
      orchestrator: orchestrator,
      setup: SesoriApprovalMcpServerSetup(
        serverName: server.name,
        connection: _web(address: newAddress, needsKey: needsKey),
        replaces: McpServerSetupReplaced(
          serverId: server.id,
          connection: _web(address: server.address, needsKey: server.signIn is AddedMcpKeySignIn),
        ),
        access: _shown(
          access: server.access,
          members: await _agents.membersOfProfile(profileId: orchestrator.profileId),
        ),
        purpose: server.purpose,
        why: _why(text: why),
      ),
    );
  }

  /// The user's answer to the setup request [todoId], with their [note] and,
  /// for an allowed one, the [key] they entered. Allowing tries the server and
  /// stores it only when that worked; else the request stays open. Null when
  /// [todoId] is no setup request.
  Future<TodoSettleResult?> answerRequest({
    required String todoId,
    required SesoriApprovalDecision decision,
    required String? note,
    required String? key,
  }) async {
    final todo = await _inbox.approval(todoId: todoId);
    if (todo == null) return null;
    final SesoriApprovalMcpServerSetup setup;
    switch (todo.kind) {
      case TodoApproval(approval: final SesoriApprovalMcpServerSetup found):
        setup = found;
      case TodoApproval() || TodoOrdinary() || TodoMcpSignIn() || TodoIssueReport() || TodoNotification():
        return null;
    }
    if (todo.state is! TodoOpen) return const TodoSettleAlreadySettled();
    final trimmedNote = note?.trim() ?? "";
    if (trimmedNote.length > InboxService.maxTodoNoteLength) {
      throw const InboxRefusedException(reason: InboxRefusal.noteTooLong);
    }
    return switch (decision) {
      SesoriApprovalDecision.approve => await _allow(
        todo: todo,
        setup: setup,
        note: trimmedNote,
        key: key?.trim() ?? "",
      ),
      SesoriApprovalDecision.deny => await _decline(todo: todo, note: trimmedNote),
      SesoriApprovalDecision.alwaysAllow ||
      SesoriApprovalDecision.unknown => throw ArgumentError.value(decision, "decision"),
    };
  }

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
    final server = await _named(name: serverName, profileId: orchestrator.profileId);
    final members = await _agents.membersOfProfile(profileId: orchestrator.profileId);
    final updated = await _servers.setUse(
      id: server.id,
      toAll: toAll,
      giveTo: _memberIds(ids: giveTo, members: members),
      takeFrom: _memberIds(ids: takeFrom, members: members),
      purpose: purpose == null ? null : _purpose(text: purpose),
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

  Future<Todo> _file({required SesoriAgent orchestrator, required SesoriApprovalMcpServerSetup setup}) async {
    for (final open in await _inbox.openApprovals()) {
      if (open.profileId != orchestrator.profileId) continue;
      if (open.kind case TodoApproval(approval: SesoriApprovalMcpServerSetup(:final serverName))
          when isSameAddedMcpServerName(name: serverName, other: setup.serverName)) {
        await _inbox.withdrawApproval(todoId: open.id, reason: AddedMcpSetupTextBuilder.replacedReason);
        _servers.cancelAdd(attemptId: open.id);
      }
    }
    final todo = await _inbox.fileApproval(
      asker: orchestrator,
      title: _texts.title(serverName: setup.serverName, isChange: setup.replaces != null),
      details: _texts.details(setup: setup),
      approval: setup,
    );
    unawaited(_inbox.announceApproval(todo: todo, pushTitle: todo.title));
    return todo;
  }

  Future<TodoSettleResult> _decline({required Todo todo, required String note}) async {
    final declined = await _inbox.settleSetup(
      todoId: todo.id,
      outcome: TodoOutcomeCantDo(note: note),
    );
    if (declined == null) return const TodoSettleAlreadySettled();
    // The user may have allowed it on another device, which still tries.
    _servers.cancelAdd(attemptId: todo.id);
    await _inbox.setupSettled(todo: declined);
    return const TodoSettleAccepted();
  }

  Future<TodoSettleResult> _allow({
    required Todo todo,
    required SesoriApprovalMcpServerSetup setup,
    required String note,
    required String key,
  }) async {
    final (:address, :signIn) = switch (setup.connection) {
      McpServerSetupWeb(:final address, :final signIn) => (address: address, signIn: signIn),
      McpServerSetupConnectionUnknown() => throw StateError("The setup request ${todo.id} has an unknown connection"),
    };
    if (key.isEmpty && signIn == AddedMcpServerSignIn.key) {
      return const TodoSettleTryFailed(problem: AddedMcpServerProblem.keyNeeded);
    }
    final newSignIn = key.isEmpty ? const AddedMcpNewNoSignIn() : AddedMcpServerService.bearerSignIn(typed: key);
    Todo? allowed;
    Future<void> claim() async {
      allowed =
          await _inbox.settleSetup(
            todoId: todo.id,
            outcome: TodoOutcomeDone(note: note.isEmpty ? null : note),
          ) ??
          (throw const _RequestClosedException());
    }

    try {
      switch (setup.replaces) {
        case null:
          await _servers.add(
            attemptId: todo.id,
            profileId: todo.profileId,
            name: setup.serverName,
            address: address,
            signIn: newSignIn,
            access: _stored(access: setup.access),
            purpose: setup.purpose,
            claimRequest: claim,
          );
        case McpServerSetupReplaced(:final serverId, :final connection):
          final server = (await _servers.serversOf(
            profileId: todo.profileId,
          )).where((server) => server.id == serverId).firstOrNull;
          if (server == null) return await _close(todo: todo, outdated: AddedMcpSetupOutdated.serverRemoved);
          if (connection != _web(address: server.address, needsKey: server.signIn is AddedMcpKeySignIn)) {
            return await _close(todo: todo, outdated: AddedMcpSetupOutdated.serverChanged);
          }
          await _servers.change(
            id: serverId,
            name: null,
            address: address,
            signIn: newSignIn,
            access: null,
            claimRequest: claim,
          );
      }
    } on _RequestClosedException {
      return const TodoSettleAlreadySettled();
    } on AddedMcpRefusedException catch (error) {
      return switch (error.refusal) {
        AddedMcpRefusal.nameTaken => await _close(todo: todo, outdated: AddedMcpSetupOutdated.nameTaken),
        AddedMcpRefusal.unknownAgent => await _close(todo: todo, outdated: AddedMcpSetupOutdated.agentLeft),
        AddedMcpRefusal.unknownServer => await _close(todo: todo, outdated: AddedMcpSetupOutdated.serverRemoved),
        AddedMcpRefusal.invalidName ||
        AddedMcpRefusal.invalidAddress ||
        AddedMcpRefusal.invalidKey ||
        AddedMcpRefusal.keyTooLong ||
        AddedMcpRefusal.noSecretStore ||
        AddedMcpRefusal.keyNeeded ||
        AddedMcpRefusal.keyMissing => await _failed(todo: todo, problem: error.refusal.toAddProblem()),
      };
    } on AddedMcpException catch (error) {
      Log.w("The server of setup request ${todo.id} was not stored: ${error.problem}");
      return await _failed(
        todo: todo,
        problem: error.problem.toAddProblem(hasKey: key.isNotEmpty),
      );
    }
    if (allowed case final allowed?) await _inbox.setupSettled(todo: allowed);
    return const TodoSettleAccepted();
  }

  /// The try of [todo] failed. Another answer or a new request may have closed
  /// it meanwhile, which counts more.
  Future<TodoSettleResult> _failed({required Todo todo, required AddedMcpServerProblem problem}) async =>
      (await _inbox.approval(todoId: todo.id))?.state is TodoOpen
      ? TodoSettleTryFailed(problem: problem)
      : const TodoSettleAlreadySettled();

  /// Withdraws [todo], which can't be carried out as shown any more, and tells
  /// Sesori why, unless another answer closed it first.
  Future<TodoSettleResult> _close({required Todo todo, required AddedMcpSetupOutdated outdated}) async {
    final closed = await _inbox.withdrawApproval(
      todoId: todo.id,
      reason: AddedMcpSetupTextBuilder.outdatedReason,
    );
    final orchestrator = closed ? await _agents.orchestratorOf(profileId: todo.profileId) : null;
    if (orchestrator != null) {
      unawaited(
        _notices.deliver(
          sessionId: orchestrator.sessionId,
          timing: SessionNoticeTiming.derived,
          build: () => _texts.outdated(title: todo.title, todoId: todo.id, outdated: outdated),
          onSent: null,
        ),
      );
    }
    return const TodoSettleAlreadySettled();
  }

  static McpServerSetupConnection _web({required Uri address, required bool needsKey}) => McpServerSetupConnection.web(
    address: "$address",
    signIn: needsKey ? AddedMcpServerSignIn.key : AddedMcpServerSignIn.none,
  );

  static McpServerSetupAccess _shown({required AddedMcpAccess access, required List<SesoriAgent> members}) =>
      switch (access) {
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

  static AddedMcpAccess _stored({required McpServerSetupAccess access}) => switch (access) {
    McpServerSetupAllAgents() => const AddedMcpAllAgents(),
    McpServerSetupChosenAgents(:final agents) => AddedMcpChosenAgents(
      agentIds: {for (final agent in agents) agent.id},
    ),
    McpServerSetupAccessUnknown() => throw StateError("A setup request has an unknown access"),
  };

  static String _purpose({required String text}) => _isShortLine(text: text.trim(), maxLength: maxPurposeLength)
      ? text.trim()
      : throw const AddedMcpSetupRefusedException(refusal: AddedMcpSetupInvalidPurpose());

  static String _why({required String text}) => _isShortLine(text: text.trim(), maxLength: maxWhyLength)
      ? text.trim()
      : throw const AddedMcpSetupRefusedException(refusal: AddedMcpSetupInvalidWhy());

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
    return servers.where((server) => isSameAddedMcpServerName(name: server.name, other: name.trim())).firstOrNull ??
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
