import "dart:async";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart";
import "package:sesori_tool_interface/sesori_tool_interface.dart" show SesoriToolCaller;

import "../models/added_mcp_call.dart";
import "../repositories/mappers/added_mcp_server_mapper.dart";
import "../repositories/models/added_mcp_browser_sign_in.dart";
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
  /// Why the last try of each open request failed, as far as this start knows.
  final Map<String, AddedMcpServerProblem> _failedTries = {};

  /// How a tool call names the orchestrator beside the agents' ids.
  static const String sesoriId = "sesori";

  static const AddedMcpSignInException _closedSignIn = AddedMcpSignInException(
    problem: AddedMcpSignInProblem.setupClosed,
  );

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
    required AddedMcpServerSignIn signIn,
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
      needsKey: signIn != AddedMcpServerSignIn.none,
      access: access,
    );
    return await _file(
      orchestrator: orchestrator,
      setup: SesoriApprovalMcpServerSetup(
        serverName: valid.name,
        connection: webConnection(address: valid.address, signIn: signIn),
        replaces: null,
        access: access.toSetupAccess(members: members),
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
    required AddedMcpServerSignIn signIn,
    required String why,
  }) async {
    final orchestrator = await _orchestrator(caller: caller);
    final server = await _named(name: name, profileId: orchestrator.profileId);
    final newAddress = _servers.checkAddress(address: address, needsKey: signIn != AddedMcpServerSignIn.none);
    if (newAddress == server.address) {
      throw const AddedMcpSetupRefusedException(refusal: AddedMcpSetupSameAddress());
    }
    return await _file(
      orchestrator: orchestrator,
      setup: SesoriApprovalMcpServerSetup(
        serverName: server.name,
        connection: webConnection(address: newAddress, signIn: signIn),
        replaces: McpServerSetupReplaced(
          serverId: server.id,
          connection: server.toSetupConnection(),
        ),
        access: server.access.toSetupAccess(
          members: await _agents.membersOfProfile(profileId: orchestrator.profileId),
        ),
        purpose: server.purpose,
        why: _why(text: why),
      ),
    );
  }

  /// The user's answer to the setup request [todoId], with their [note] and,
  /// for an allowed one, the [key] they entered and the [attemptId] that stops
  /// this try alone. Allowing tries the server and
  /// stores it only when that worked; else the request stays open. Null when
  /// [todoId] is no setup request.
  Future<TodoSettleResult?> answerRequest({
    required String todoId,
    required SesoriApprovalDecision decision,
    required String? note,
    required String? key,
    required String? attemptId,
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
    final trimmedNote = _noteOf(typed: note);
    return switch (decision) {
      SesoriApprovalDecision.approve => await _allow(
        todo: todo,
        setup: setup,
        note: trimmedNote,
        key: key?.trim() ?? "",
        attemptId: attemptId,
      ),
      SesoriApprovalDecision.deny => await _decline(todo: todo, note: trimmedNote),
      SesoriApprovalDecision.allowForTime ||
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
    final (:todo, :replacedIds) = await _inbox.fileSetup(
      orchestrator: orchestrator,
      title: _texts.title(serverName: setup.serverName, isChange: setup.replaces != null),
      details: _texts.details(setup: setup),
      setup: setup,
      replacedReason: AddedMcpSetupTextBuilder.replacedReason,
    );
    for (final id in replacedIds) {
      _servers.cancelSetup(todoId: id);
      _failedTries.remove(id);
    }
    unawaited(_inbox.announceApproval(todo: todo, pushTitle: todo.title));
    return todo;
  }

  Future<TodoSettleResult> _decline({required Todo todo, required String note}) async {
    if (!await _inbox.declineSetup(todoId: todo.id, note: note, failedTry: _failedTries[todo.id])) {
      return const TodoSettleAlreadySettled();
    }
    _failedTries.remove(todo.id);
    // The user may have allowed it on another device, which still tries.
    _servers.cancelSetup(todoId: todo.id);
    return const TodoSettleAccepted();
  }

  /// The address the user signs in at in the browser to allow the setup request
  /// [todoId]. Throws [AddedMcpSignInProblem.setupClosed] when it is not open.
  Future<Uri> addressToSignIn({required String todoId, required String? note}) async {
    final (:todo, :setup, note: _) = await _openSetup(todoId: todoId, note: note);
    _failedTries.remove(todo.id);
    return switch (setup.connection) {
      McpServerSetupWeb(:final address, signIn: AddedMcpServerSignIn.browser) => _servers.checkAddress(
        address: address,
        needsKey: true,
      ),
      McpServerSetupWeb() || McpServerSetupConnectionUnknown() => throw ArgumentError.value(
        todo.id,
        "todoId",
        "asks for no sign-in in the browser",
      ),
    };
  }

  /// Allows the setup request [todoId] with the [signIn] the user just made in
  /// the browser. Throws [AddedMcpSignInProblem.setupClosed] when the request is no
  /// longer open or no longer fits, else as [AddedMcpServerService.add]; it
  /// then stays open.
  Future<AddedMcpServer> allowSignedIn({
    required String attemptId,
    required String todoId,
    required String? note,
    required AddedMcpNewBrowserSignIn signIn,
  }) async {
    final (:todo, :setup, note: trimmedNote) = await _openSetup(todoId: todoId, note: note);
    try {
      return await _store(todo: todo, setup: setup, note: trimmedNote, attemptId: attemptId, signIn: signIn);
    } on AddedMcpSetupClosedException {
      throw _closedSignIn;
    }
  }

  /// Remembers why signing in for the open request [todoId] failed, for when
  /// the user then declines it.
  void signInFailed({required String todoId, required AddedMcpServerProblem problem}) => _failedTries[todoId] = problem;

  Future<({Todo todo, SesoriApprovalMcpServerSetup setup, String note})> _openSetup({
    required String todoId,
    required String? note,
  }) async {
    final todo = await _inbox.approval(todoId: todoId);
    if (todo == null || todo.state is! TodoOpen) throw _closedSignIn;
    final trimmedNote = _noteOf(typed: note);
    return switch (todo.kind) {
      TodoApproval(approval: final SesoriApprovalMcpServerSetup setup) => (
        todo: todo,
        setup: setup,
        note: trimmedNote,
      ),
      TodoApproval() ||
      TodoOrdinary() ||
      TodoMcpSignIn() ||
      TodoIssueReport() ||
      TodoNotification() => throw _closedSignIn,
    };
  }

  static String _noteOf({required String? typed}) {
    final note = typed?.trim() ?? "";
    if (note.length > InboxService.maxTodoNoteLength) {
      throw const InboxRefusedException(reason: InboxRefusal.noteTooLong);
    }
    return note;
  }

  Future<TodoSettleResult> _allow({
    required Todo todo,
    required SesoriApprovalMcpServerSetup setup,
    required String note,
    required String key,
    required String? attemptId,
  }) async {
    _failedTries.remove(todo.id);
    final signIn = switch (setup.connection) {
      McpServerSetupWeb(:final signIn) => signIn,
      McpServerSetupConnectionUnknown() => throw StateError("The setup request ${todo.id} has an unknown connection"),
    };
    switch (signIn) {
      case AddedMcpServerSignIn.key when key.isEmpty:
        return const TodoSettleTryFailed(problem: AddedMcpServerProblem.keyNeeded);
      case AddedMcpServerSignIn.key || AddedMcpServerSignIn.none:
        break;
      // Only a sign-in in the browser answers it.
      case AddedMcpServerSignIn.browser:
        return const TodoSettleTryFailed(problem: AddedMcpServerProblem.signInRefused);
      case AddedMcpServerSignIn.unknown:
        throw StateError("The setup request ${todo.id} has an unknown sign-in");
    }
    try {
      await _store(
        todo: todo,
        setup: setup,
        note: note,
        attemptId: attemptId,
        signIn: key.isEmpty ? const AddedMcpNewNoSignIn() : AddedMcpServerService.bearerSignIn(typed: key),
      );
      return const TodoSettleAccepted();
    } on AddedMcpSetupClosedException {
      return const TodoSettleAlreadySettled();
    } on AddedMcpRefusedException catch (error) {
      return await _failed(todo: todo, problem: error.refusal.toAddProblem());
    } on AddedMcpException catch (error) {
      Log.w("The server of setup request ${todo.id} was not stored: ${error.problem}");
      return await _failed(
        todo: todo,
        problem: error.problem.toAddProblem(hasKey: key.isNotEmpty),
      );
    }
  }

  /// Adds or changes the server as [setup] shows, once a try with [signIn]
  /// worked. A request that no longer fits is closed.
  Future<AddedMcpServer> _store({
    required Todo todo,
    required SesoriApprovalMcpServerSetup setup,
    required String note,
    required String? attemptId,
    required AddedMcpNewSignIn signIn,
  }) async {
    final address = switch (setup.connection) {
      McpServerSetupWeb(:final address) => address,
      McpServerSetupConnectionUnknown() => throw StateError("The setup request ${todo.id} has an unknown connection"),
    };
    final allowed = AddedMcpSetupAllowed(todoId: todo.id, note: note.isEmpty ? null : note);
    final AddedMcpServer stored;
    try {
      switch (setup.replaces) {
        case null:
          stored = await _servers.add(
            attemptId: attemptId,
            profileId: todo.profileId,
            name: setup.serverName,
            address: address,
            signIn: signIn,
            access: setup.access.toStored(),
            purpose: setup.purpose,
            allowed: allowed,
          );
        case McpServerSetupReplaced(:final serverId, :final connection):
          final server = (await _servers.serversOf(
            profileId: todo.profileId,
          )).where((server) => server.id == serverId).firstOrNull;
          if (server == null) throw await _outdated(todo: todo, outdated: AddedMcpSetupOutdated.serverRemoved);
          if (connection != server.toSetupConnection()) {
            throw await _outdated(todo: todo, outdated: AddedMcpSetupOutdated.serverChanged);
          }
          stored = await _servers.change(
            attemptId: attemptId,
            id: serverId,
            name: null,
            address: address,
            signIn: signIn,
            access: null,
            allowed: allowed,
          );
      }
    } on AddedMcpRefusedException catch (error) {
      switch (error.refusal) {
        case AddedMcpRefusal.nameTaken:
          throw await _outdated(todo: todo, outdated: AddedMcpSetupOutdated.nameTaken);
        case AddedMcpRefusal.unknownAgent:
          throw await _outdated(todo: todo, outdated: AddedMcpSetupOutdated.agentLeft);
        case AddedMcpRefusal.unknownServer:
          throw await _outdated(todo: todo, outdated: AddedMcpSetupOutdated.serverRemoved);
        case AddedMcpRefusal.invalidName ||
            AddedMcpRefusal.invalidAddress ||
            AddedMcpRefusal.invalidKey ||
            AddedMcpRefusal.keyTooLong ||
            AddedMcpRefusal.signInTooLong ||
            AddedMcpRefusal.noSecretStore ||
            AddedMcpRefusal.keyNeeded ||
            AddedMcpRefusal.keyMissing:
          rethrow;
      }
    }
    _failedTries.remove(todo.id);
    await _inbox.setupAllowed(todoId: todo.id);
    return stored;
  }

  /// The try of [todo] failed. Another answer or a new request may have closed
  /// it meanwhile, which counts more.
  Future<TodoSettleResult> _failed({required Todo todo, required AddedMcpServerProblem problem}) async {
    if ((await _inbox.approval(todoId: todo.id))?.state is! TodoOpen) return const TodoSettleAlreadySettled();
    _failedTries[todo.id] = problem;
    return TodoSettleTryFailed(problem: problem);
  }

  /// Withdraws [todo], which can't be carried out as shown any more, and tells
  /// Sesori why, unless another answer closed it first.
  Future<AddedMcpSetupClosedException> _outdated({required Todo todo, required AddedMcpSetupOutdated outdated}) async {
    _failedTries.remove(todo.id);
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
    return const AddedMcpSetupClosedException();
  }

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
