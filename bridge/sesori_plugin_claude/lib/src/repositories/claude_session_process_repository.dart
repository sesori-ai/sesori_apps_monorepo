import "dart:async";
import "dart:collection";
import "dart:math";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "../api/claude_account_token_storage.dart";
import "../api/claude_launch_spec.dart";
import "../api/claude_process_factory.dart";
import "../api/claude_project_settings_api.dart";
import "../api/claude_sesori_mcp_config_api.dart";
import "../api/claude_stream_client.dart";
import "../api/models/claude_sesori_mcp_config_file.dart";
import "../api/models/claude_stream_message.dart";
import "../foundation/claude_message_guard.dart";
import "../foundation/claude_prompt_message_id.dart";
import "../models/claude_effort_level.dart";
import "../models/claude_message_origin_kind.dart";
import "../models/claude_permission_mode.dart";
import "../models/claude_process_purpose.dart";
import "../models/claude_project_credential_exception.dart";
import "mappers/claude_mcp_mapper.dart";
import "mappers/claude_side_answer_mapper.dart";
import "mappers/claude_weekly_allowance_mapper.dart";
import "models/claude_mcp_authentication_context.dart";
import "models/claude_rewind_point.dart";
import "trackers/claude_turn_usage_tracker.dart";

sealed class const ClaudeTurnOutcome();

final class const ClaudeTurnCompleted() extends ClaudeTurnOutcome;

final class const ClaudeTurnFailed() extends ClaudeTurnOutcome;

final class const ClaudeTurnInterrupted() extends ClaudeTurnOutcome;

/// The process exited before the turn's result: nothing reported why. Every
/// turn the exit ends shares one instance, so the exit is reported once.
final class ClaudeTurnExited() extends ClaudeTurnOutcome;

/// A turn written to Claude's stdin.
final class const ClaudeTurnDispatch({
  /// The uuid the stdin frame carries. The CLI keeps it for the turn's echo
  /// and its transcript record, a slash command's envelope included.
  required final String messageId,
  required final Future<ClaudeTurnOutcome> outcome,

  /// [PluginSesoriPromptReach.dropped] once an interrupt cancelled the frame
  /// while the CLI held it for a running turn (`cancel_queued`), and
  /// [PluginSesoriPromptReach.failed] once the process ended before the CLI
  /// read it; [PluginSesoriPromptReach.read] once the CLI read it or its turn
  /// ended any other way.
  required final Future<PluginSesoriPromptReach> reachesAgent,
});

sealed class const ClaudeSessionProcessEvent({required final String sessionId});

final class const ClaudeSessionProcessMessage({
  required super.sessionId,
  required final ClaudeStreamMessage message,
  required final bool interrupted,
  required final String? promptId,
}) extends ClaudeSessionProcessEvent;

/// The tokens a finished turn used, whether it completed, failed or was
/// interrupted.
final class const ClaudeSessionProcessTurnUsage({required super.sessionId, required final PluginTurnUsage usage})
    extends ClaudeSessionProcessEvent;

final class const ClaudeSessionProcessExited({required super.sessionId, required final bool interrupted})
    extends ClaudeSessionProcessEvent;

final class const ClaudeAppliedSelection({
  required final String? model,
  required final ClaudeEffortLevel? effort,
  required final ClaudePermissionMode? permissionMode,
  required final bool fastMode,
});

final class _PendingTurn({
  /// The uuid the stdin frame carries, which the CLI keeps for its echo and
  /// its transcript record.
  required final String messageId,
  required final DateTime dispatchedAt,
  required final String? promptId,
  required final List<Map<String, Object?>>? replayContent,
  required final bool isKeptByBridge,
  required bool started,
}) {
  final Completer<ClaudeTurnOutcome> outcome = Completer<ClaudeTurnOutcome>();
  bool started = started;
  bool replayObserved = replayContent == null;
  bool settled = false;

  /// See [ClaudeTurnDispatch.reachesAgent].
  final Completer<PluginSesoriPromptReach> reachesAgent = Completer<PluginSesoriPromptReach>();

  void settleReach({required PluginSesoriPromptReach reach}) {
    if (!reachesAgent.isCompleted) reachesAgent.complete(reach);
  }

  /// Settles a frame the CLI never said it read, nor that it dropped. The
  /// bridge sends one it keeps again only when it knows the CLI has none of it.
  void settleUnanswered({required PluginSesoriPromptReach reach}) =>
      settleReach(reach: isKeptByBridge ? PluginSesoriPromptReach.uncertain : reach);

  /// Settles the turn. While an interrupt is out, whether it cancelled this
  /// frame is left to its answer, which can arrive after the turn's end.
  void settle({required ClaudeTurnOutcome outcome, required bool interrupting}) {
    settled = true;
    if (!this.outcome.isCompleted) this.outcome.complete(outcome);
    if (!interrupting) settleReach(reach: PluginSesoriPromptReach.read);
  }
}

final class _ResidentProcess({
  required final ClaudeStreamClient client,
  required final bool resumed,
  required final ClaudeTurnUsageTracker usage,
  required var String? appliedModel,
  required var ClaudeEffortLevel? appliedEffort,
  required var ClaudePermissionMode? appliedPermissionMode,

  /// A fresh process starts with fast mode off; it is a flag setting applied
  /// over the control protocol, not a launch argument.
  required var bool appliedFastMode,
}) {
  late final StreamSubscription<ClaudeStreamMessage> messages;
  final Queue<_PendingTurn> pendingTurns = Queue<_PendingTurn>();
  bool interrupted = false;

  /// The interrupted turn's result has arrived; the next turn to start is new
  /// work and closes the post-interrupt window.
  bool interruptSettled = false;
  bool turnActive = false;

  /// Prompts echoed ahead of a compaction; the CLI's own echo of each, still
  /// to come, is dropped.
  final Set<String> earlyEchoIds = {};

  final Set<String> _promptMessageIds = {};

  /// The uuid for the next frame. A prompt sent to this process again, such as
  /// one an interrupt cancelled, gets a new one: the CLI ignores a uuid it saw.
  String takeMessageId({required String? keptPromptId}) {
    final messageId = keptPromptId == null ? null : claudePromptMessageId(promptId: keptPromptId);
    return messageId != null && _promptMessageIds.add(messageId) ? messageId : _newMessageId();
  }

  Future<void> cancelMessages() => messages.cancel();
}

/// The token of an added account can't be read until the user unlocks the Mac.
final class const ClaudeKeychainLockedException({required super.cause}) extends PluginRefusalException {
  this
    : super(
        operation: "claude session",
        userFacingReason:
            "This Mac's keychain is locked, so Claude Code can't use this account right now. Unlock the Mac.",
      );

  /// For a turn that waits for the unlock.
  String get waitingMessage => "$userFacingReason Waiting work then continues by itself.";
}

/// Owns resident Claude processes and all transport-facing session state.
final class ClaudeSessionProcessRepository({
  required final ClaudeProcessFactory _processFactory,
  required final bool _supportsMcpAuthentication,
  required final String _binaryPath,
  required final String _transcriptsDirectory,
  required final String _uploadsDirectory,
  required final SesoriMcpAccess _sesoriMcp,
  required final ClaudeSesoriMcpConfigApi _sesoriMcpConfig,
  required final ClaudeAccountTokenStorage _accountTokens,
  required Map<String, String> environment,
  required final ClaudeProjectSettingsApi _projectSettings,
}) {
  /// The CLI's own side-question deadline is 11 minutes; nobody waits that
  /// long for a quick answer, so the ask is cancelled sooner.
  static const Duration _sideQuestionTimeout = Duration(minutes: 3);

  /// The CLI ends an interrupted turn within milliseconds of acknowledging the
  /// interrupt (observed on 2.1.325); this only bounds a CLI that never does.
  static const Duration _interruptSettleTimeout = Duration(seconds: 2);

  final Map<String, String> _environment = Map.unmodifiable(environment);
  final Map<String, _ResidentProcess> _resident = {};
  final Map<String, Future<void>> _connecting = {};
  final Map<String, ClaudeStreamClient> _connectingClients = {};

  /// The added account and token each session's latest launch runs on;
  /// absent for the computer's own login.
  final Map<String, ({String accountId, String token})> _sessionAccounts = {};
  final Map<String, int> _sessionGenerations = {};
  final Set<String> _startedSessions = {};
  final StreamController<ClaudeSessionProcessEvent> _events = StreamController.broadcast();
  bool _disposed = false;

  Stream<ClaudeSessionProcessEvent> get events => _events.stream;

  bool isResident({required String sessionId}) => _resident.containsKey(sessionId);

  /// Any session whose process runs now on the computer's own login, to ask
  /// about that login rather than the session; null when none runs. An added
  /// account's process would answer for that account instead.
  String? get anyResidentSessionId => _resident.keys.where((id) => !_sessionAccounts.containsKey(id)).firstOrNull;

  /// The added account [sessionId]'s process runs on, or null for the
  /// computer's own login or no process.
  String? accountOf({required String sessionId}) =>
      _resident.containsKey(sessionId) ? _sessionAccounts[sessionId]?.accountId : null;

  /// Whether [sessionId]'s idle process runs on another account than
  /// [accountId], or on an older sign-in of it, so a resume must replace it.
  /// A process with a turn in progress is kept for that turn.
  Future<bool> runsOnStaleSignIn({required String sessionId, required String? accountId}) async {
    final process = _resident[sessionId];
    if (process == null || process.turnActive || process.pendingTurns.isNotEmpty) return false;
    final launched = _sessionAccounts[sessionId];
    if (launched?.accountId != accountId) return true;
    if (launched == null) return false;
    try {
      return await _readToken(accountId: launched.accountId) != launched.token;
    } on ClaudeKeychainLockedException {
      return false;
    }
  }

  /// Stops every process, running or starting, on the added account
  /// [accountId], and returns the sessions whose running turn it stopped.
  Future<List<String>> teardownAccount({required String accountId}) async {
    final sessionIds = {
      ..._resident.keys,
      ..._connecting.keys,
    }.where((id) => _sessionAccounts[id]?.accountId == accountId).toList(growable: false);
    final busy = [
      for (final sessionId in sessionIds)
        if (_resident[sessionId] case final process? when process.turnActive || process.pendingTurns.isNotEmpty)
          sessionId,
    ];
    for (final sessionId in sessionIds) {
      await teardown(sessionId: sessionId);
    }
    return busy;
  }

  /// CLI authentication resolves native configuration in the same project.
  /// Dynamic session overrides cannot be safely addressed by a named CLI login.
  Future<ClaudeMcpAuthenticationContext> resolveMcpAuthenticationContext({
    required PluginMcpServerTarget target,
  }) async {
    final scope = target.scope;
    if (scope is! PluginMcpSessionScope) {
      throw const PluginMcpAuthenticationUnavailableException(
        reason: PluginMcpAuthenticationUnavailableReason.unsupportedScope,
      );
    }
    final process = _resident[scope.sessionId];
    if (process == null) {
      throw const PluginMcpAuthenticationUnavailableException(
        reason: PluginMcpAuthenticationUnavailableReason.liveSessionRequired,
      );
    }
    final status = await process.client.getMcpStatus();
    final server = status.mcpServers.where((server) => server.name == target.serverKey).firstOrNull;
    if (server == null) {
      throw const PluginMcpAuthenticationUnavailableException(
        reason: PluginMcpAuthenticationUnavailableReason.targetNotFound,
      );
    }
    if (const ClaudeMcpMapper().authenticationCapability(
          server: server,
          supportsAuthentication: _supportsMcpAuthentication,
        )
        case PluginMcpAuthenticationCapabilityUnavailable(:final reason)) {
      throw PluginMcpAuthenticationUnavailableException(
        reason: switch (reason) {
          PluginMcpAuthenticationCapabilityUnavailableReason.nativeConfigurationRequired =>
            PluginMcpAuthenticationUnavailableReason.nativeConfigurationRequired,
          PluginMcpAuthenticationCapabilityUnavailableReason.notSupported =>
            PluginMcpAuthenticationUnavailableReason.notSupported,
          PluginMcpAuthenticationCapabilityUnavailableReason.notImplemented =>
            PluginMcpAuthenticationUnavailableReason.notImplemented,
        },
      );
    }
    return ClaudeMcpAuthenticationContext(serverName: server.name, workingDirectory: process.client.workingDirectory);
  }

  /// MCP inspection uses only the named existing resident. Reading an inactive
  /// session must never restore it or manufacture an agent process.
  Future<PluginMcpInventoryResult> getMcpInventory({required PluginMcpScope scope}) async {
    if (scope is! PluginMcpSessionScope) {
      return const PluginMcpInventoryUnavailable(
        reason: PluginMcpInventoryUnavailableReason.unsupportedScope,
        message: "Select a live session to inspect its MCP servers.",
      );
    }
    final process = _resident[scope.sessionId];
    if (process == null) {
      return const PluginMcpInventoryUnavailable(
        reason: PluginMcpInventoryUnavailableReason.liveSessionRequired,
        message: "Start or resume this session to inspect its MCP servers.",
      );
    }
    try {
      final status = await process.client.getMcpStatus();
      return const ClaudeMcpMapper().map(
        status: status,
        scope: scope,
        supportsAuthentication: _supportsMcpAuthentication,
      );
    } on ClaudeControlException catch (error, stackTrace) {
      return PluginMcpInventoryReadFailed(cause: error, causeStackTrace: stackTrace);
    } on TimeoutException catch (error, stackTrace) {
      return PluginMcpInventoryReadFailed(cause: error, causeStackTrace: stackTrace);
    } on ClaudeMcpStatusDecodeException catch (error, stackTrace) {
      return PluginMcpInventoryReadFailed(cause: error, causeStackTrace: stackTrace);
    }
  }

  Map<String, Object?>? handshake({required String sessionId}) => _resident[sessionId]?.client.handshake;

  String? workingDirectory({required String sessionId}) => _resident[sessionId]?.client.workingDirectory;

  Future<PluginMcpActionResult> executeMcpServerAction({
    required PluginMcpServerTarget target,
    required PluginMcpServerAction action,
  }) async {
    final scope = target.scope;
    if (scope is! PluginMcpSessionScope) {
      return const PluginMcpActionUnavailable(reason: PluginMcpActionUnavailableReason.unsupportedScope);
    }
    final process = _resident[scope.sessionId];
    if (process == null) {
      return const PluginMcpActionUnavailable(reason: PluginMcpActionUnavailableReason.liveSessionRequired);
    }
    try {
      final inventory = await process.client.getMcpStatus();
      if (!inventory.mcpServers.any((server) => server.name == target.serverKey)) {
        return const PluginMcpActionUnavailable(reason: PluginMcpActionUnavailableReason.targetNotFound);
      }
      switch (action) {
        case PluginMcpServerAction.reconnect:
          await process.client.reconnectMcpServer(serverName: target.serverKey);
        case PluginMcpServerAction.enable:
          await process.client.setMcpServerEnabled(serverName: target.serverKey, enabled: true);
        case PluginMcpServerAction.disable:
          await process.client.setMcpServerEnabled(serverName: target.serverKey, enabled: false);
      }
      return const PluginMcpActionCompleted(effectScope: PluginMcpActionEffectScope.session);
    } on ClaudeControlException catch (error, stackTrace) {
      return PluginMcpActionFailed(cause: error, causeStackTrace: stackTrace);
    } on TimeoutException catch (error, stackTrace) {
      return PluginMcpActionFailed(cause: error, causeStackTrace: stackTrace);
    } on ClaudeMcpStatusDecodeException catch (error, stackTrace) {
      return PluginMcpActionFailed(cause: error, causeStackTrace: stackTrace);
    }
  }

  ClaudeAppliedSelection? appliedSelection({required String sessionId}) {
    final process = _resident[sessionId];
    if (process == null) return null;
    return ClaudeAppliedSelection(
      model: process.appliedModel,
      effort: process.appliedEffort,
      permissionMode: process.appliedPermissionMode,
      fastMode: process.appliedFastMode,
    );
  }

  void recordAppliedSelection({
    required String sessionId,
    required String? model,
    required ClaudeEffortLevel? effort,
    required ClaudePermissionMode? permissionMode,
    required bool fastMode,
  }) {
    final process = _resident[sessionId];
    if (process == null) return;
    process
      ..appliedModel = model
      ..appliedEffort = effort
      ..appliedPermissionMode = permissionMode
      ..appliedFastMode = fastMode;
  }

  Future<void> ensureResident({
    required String? accountId,
    required String sessionId,
    required String directory,
    required bool createNew,
    required ClaudeProcessPurpose purpose,
    required String? model,
    required ClaudeEffortLevel? effort,
    required ClaudePermissionMode? permissionMode,
    required bool fastMode,
    required List<String> allowedTools,
  }) async {
    if (_disposed) throw StateError("Claude process repository is disposed");
    // A new account or a fresh sign-in needs a new process: the token is in its environment.
    final token = accountId == null ? null : await _tokenFor(sessionId: sessionId, accountId: accountId);
    final resident = _resident[sessionId];
    if (resident != null) {
      final launched = _sessionAccounts[sessionId];
      // A running turn keeps its process through a re-sign-in; the next launch once idle picks the new token.
      final busy = resident.turnActive || resident.pendingTurns.isNotEmpty;
      if (resident.appliedEffort != effort || launched?.accountId != accountId || (launched?.token != token && !busy)) {
        await teardown(sessionId: sessionId);
      } else {
        await _applySelection(
          process: resident,
          model: model,
          permissionMode: permissionMode,
          fastMode: fastMode,
        );
        return;
      }
    }
    final existing = _connecting[sessionId];
    if (existing != null) {
      await existing;
      return;
    }
    await _establish(
      accountId: accountId,
      sessionId: sessionId,
      directory: directory,
      launch: createNew && !_startedSessions.contains(sessionId)
          ? ClaudeNewSession(sessionId: sessionId)
          : ClaudeResumedSession(sessionId: sessionId),
      purpose: purpose,
      model: model,
      effort: effort,
      permissionMode: permissionMode,
      fastMode: fastMode,
      allowedTools: allowedTools,
    );
  }

  /// Replaces the session's process with one resumed at the chain entry
  /// [entryUuid], so the next prompt continues from there.
  ///
  /// Nothing is written to the transcript until that prompt is sent, so a
  /// failure here leaves the conversation as it was: a process that failed
  /// after it started is torn down, so the next prompt does not land on the
  /// rewound branch. A CLI that does not know the option fails with
  /// [ClaudeRewindUnsupportedException].
  Future<void> resumeAt({
    required String? accountId,
    required String sessionId,
    required String directory,
    required String entryUuid,
    required String? model,
    required ClaudeEffortLevel? effort,
    required ClaudePermissionMode? permissionMode,
    required bool fastMode,
    required List<String> allowedTools,
  }) async {
    if (_disposed) throw StateError("Claude process repository is disposed");
    await teardown(sessionId: sessionId);
    try {
      await _establish(
        accountId: accountId,
        sessionId: sessionId,
        directory: directory,
        launch: ClaudeRewoundSession(sessionId: sessionId, entryUuid: entryUuid),
        purpose: ClaudeProcessPurpose.session,
        model: model,
        effort: effort,
        permissionMode: permissionMode,
        fastMode: fastMode,
        allowedTools: allowedTools,
      );
    } on Object catch (error) {
      await teardown(sessionId: sessionId);
      if (error case ClaudeStartFailedException(
        innerError: ClaudeUnknownOptionException(option: "--resume-session-at"),
      )) {
        throw ClaudeRewindUnsupportedException(innerError: error);
      }
      rethrow;
    }
  }

  Future<void> _establish({
    required String? accountId,
    required String sessionId,
    required String directory,
    required ClaudeSessionLaunch launch,
    required ClaudeProcessPurpose purpose,
    required String? model,
    required ClaudeEffortLevel? effort,
    required ClaudePermissionMode? permissionMode,
    required bool fastMode,
    required List<String> allowedTools,
  }) async {
    final generation = _sessionGenerations[sessionId] ?? 0;
    final connection = _connect(
      accountId: accountId,
      sessionId: sessionId,
      directory: directory,
      launch: launch,
      purpose: purpose,
      model: model,
      effort: effort,
      permissionMode: permissionMode,
      allowedTools: allowedTools,
      generation: generation,
    );
    _connecting[sessionId] = connection;
    try {
      await connection;
    } finally {
      if (identical(_connecting[sessionId], connection)) unawaited(_connecting.remove(sessionId));
    }
    if (_resident[sessionId] case final process?) {
      await _applyFastMode(process: process, fastMode: fastMode);
    }
  }

  Future<void> _applySelection({
    required _ResidentProcess process,
    required String? model,
    required ClaudePermissionMode? permissionMode,
    required bool fastMode,
  }) async {
    // A prompt that names no model keeps the one the process runs; it never
    // switches back to the CLI's default.
    if (model != null && process.appliedModel != model) {
      await process.client.sendControlRequest(
        subtype: "set_model",
        params: {"model": model},
      );
      process.appliedModel = model;
    }
    await _applyPermissionMode(process: process, permissionMode: permissionMode);
    await _applyFastMode(process: process, fastMode: fastMode);
  }

  /// Switches [sessionId]'s process from [from] to [to] right away, even
  /// mid-turn, once a relaunch in progress has settled. A no-op when no
  /// process is resident or it runs another mode.
  Future<void> switchPermissionMode({
    required String sessionId,
    required ClaudePermissionMode from,
    required ClaudePermissionMode? to,
  }) async {
    if (_connecting[sessionId] case final connecting?) {
      // A failed relaunch leaves no process to switch; its caller reports it.
      await connecting.catchError((Object _) {});
    }
    final process = _resident[sessionId];
    if (process == null || process.appliedPermissionMode != from) return;
    await _applyPermissionMode(process: process, permissionMode: to);
  }

  Future<void> _applyPermissionMode({
    required _ResidentProcess process,
    required ClaudePermissionMode? permissionMode,
  }) async {
    if (process.appliedPermissionMode == permissionMode) return;
    await process.client.sendControlRequest(
      subtype: "set_permission_mode",
      params: {"mode": permissionMode?.controlValue ?? ClaudePermissionMode.auto.controlValue},
    );
    process.appliedPermissionMode = permissionMode;
  }

  /// The CLI acknowledges this setting even when the model or account cannot
  /// use fast mode; it then serves at standard speed (verified against CLI
  /// 2.1.281, which reports the reason only in `fast_mode_disabled_reason`).
  Future<void> _applyFastMode({required _ResidentProcess process, required bool fastMode}) async {
    if (process.appliedFastMode == fastMode) return;
    await process.client.sendControlRequest(
      subtype: "apply_flag_settings",
      params: {
        "settings": {"fastMode": fastMode},
      },
    );
    process.appliedFastMode = fastMode;
  }

  /// Writes a turn to the session's stdin. With [echoAtOnce] the prompt is
  /// echoed right away, under the uuid it is sent with, exactly as the CLI
  /// will echo it, and the CLI's own echo is dropped: a new process echoes
  /// only once it has started up, seconds later.
  ///
  /// An [isSynthetic] turn is sent with `isSynthetic: true`, so the model reads
  /// it as not typed by the user. Claude Code 2.1.332 echoes such a message
  /// only when a running turn absorbs it, so a prompt's is always echoed at once.
  ///
  /// [keptPromptId] is the prompt's id when the bridge keeps it until the CLI
  /// has it. A command has one too, but no [promptId], as no echo settles it.
  ClaudeTurnDispatch sendTurn({
    required String sessionId,
    required List<PluginPromptPart> parts,
    required String? promptId,
    required bool echoAtOnce,
    required bool isSynthetic,
    required String? keptPromptId,
  }) {
    final process = _resident[sessionId];
    if (process == null) throw StateError("Claude session is not resident: $sessionId");
    final content = _promptContent(parts);
    if (content.isEmpty) throw StateError("Claude turn contains no supported prompt parts");

    process.interrupted = false;
    process.interruptSettled = false;
    // A resident process can absorb several stdin messages into one agent turn.
    // User echoes mark which queued messages joined that turn, and its result
    // settles exactly that started prefix.
    final turnWasActive = process.turnActive;
    final pending = _PendingTurn(
      messageId: process.takeMessageId(keptPromptId: keptPromptId),
      dispatchedAt: DateTime.now(),
      promptId: promptId,
      replayContent: promptId == null ? null : content,
      isKeptByBridge: keptPromptId != null,
      started: !turnWasActive && process.pendingTurns.every((pending) => pending.settled),
    );
    process.pendingTurns.addLast(pending);
    // A frame that starts a turn is read at once; one written into a running
    // turn waits for it, where an interrupt can still cancel it.
    if (pending.started) {
      process.turnActive = true;
      pending.settleReach(reach: PluginSesoriPromptReach.read);
    }
    try {
      process.client.sendUserMessage(content: content, uuid: pending.messageId, isSynthetic: isSynthetic);
    } on Object {
      process.pendingTurns.remove(pending);
      process.turnActive = turnWasActive;
      rethrow;
    }
    _startedSessions.add(sessionId);
    // A command's row comes from its dispatch, and its echo still arrives.
    if ((echoAtOnce || (isSynthetic && promptId != null)) && !_events.isClosed) {
      if (_earlyEcho(sessionId: sessionId, process: process, pending: pending, content: content) case final echo?) {
        _events.add(
          ClaudeSessionProcessMessage(
            sessionId: sessionId,
            message: echo,
            interrupted: process.interrupted,
            promptId: promptId,
          ),
        );
      }
    }
    return ClaudeTurnDispatch(
      messageId: pending.messageId,
      outcome: pending.outcome.future,
      reachesAgent: pending.reachesAgent.future,
    );
  }

  Future<Map<String, Object?>> sendControlRequest({
    required String sessionId,
    required String subtype,
    required Map<String, Object?> params,
  }) {
    final process = _resident[sessionId];
    if (process == null) throw StateError("Claude session is not resident: $sessionId");
    return process.client.sendControlRequest(subtype: subtype, params: params);
  }

  /// The login's weekly allowance read through the session's process
  /// (`get_usage`); null when the CLI lacks the request, the session process
  /// ended, or the login reports no weekly window.
  Future<PluginWeeklyAllowance?> readWeeklyAllowance({
    required String sessionId,
    required DateTime readStartedAt,
  }) async {
    final process = _resident[sessionId];
    if (process == null) return null;
    try {
      return const ClaudeWeeklyAllowanceMapper().fromUsage(
        usage: await process.client.getUsage(),
        readStartedAt: readStartedAt,
      );
    } on ClaudeControlUnsupportedSubtypeException catch (error) {
      // A CLI before get_usage. Other failures reach the caller.
      Log.d("[claude] get_usage unavailable: $error");
      return null;
    }
  }

  /// Stops one of the session's tasks (`stop_task`): null once the CLI
  /// stopped it, else its refusal or the timeout. The CLI also answers success
  /// for a task that is unknown or already ended.
  Future<({Object cause, StackTrace stackTrace})?> stopTask({required String sessionId, required String taskId}) async {
    try {
      await sendControlRequest(sessionId: sessionId, subtype: "stop_task", params: {"task_id": taskId});
      return null;
    } on ClaudeControlException catch (error, stackTrace) {
      return (cause: error, stackTrace: stackTrace);
    } on TimeoutException catch (error, stackTrace) {
      return (cause: error, stackTrace: stackTrace);
    }
  }

  bool answerControlRequest({
    required String sessionId,
    required String requestId,
    required Map<String, Object?> payload,
  }) => _resident[sessionId]?.client.sendControlResponse(requestId: requestId, payload: payload) ?? false;

  /// Asks the resident process a side question beside any running turn.
  /// Never starts or reconfigures a process; throws when none is resident.
  Future<PluginSideAnswer> sendSideQuestion({
    required String sessionId,
    required String question,
    required List<PluginSideExchange> history,
  }) async {
    final process = _resident[sessionId];
    if (process == null) throw StateError("Claude session is not resident: $sessionId");
    const mapper = ClaudeSideAnswerMapper();
    // The CLI writes a turn's result before a reply it sends after that turn,
    // so every reply that could be echoed back is collected by then.
    final turnRepliesDuringAsk = <String>[];
    final results = process.client.messages.listen((message) {
      if (message case ClaudeResultMessage(result: final reply?)) turnRepliesDuringAsk.add(reply);
    });
    try {
      final response = await process.client.sendSideQuestion(
        question: question,
        history: [for (final exchange in history) (question: exchange.question, response: exchange.answer)],
        timeout: _sideQuestionTimeout,
      );
      return mapper.map(response: response, turnRepliesDuringAsk: turnRepliesDuringAsk);
    } on ClaudeControlUnsupportedSubtypeException {
      return mapper.unsupported();
    } finally {
      await results.cancel();
    }
  }

  /// Interrupts the session's work and waits, within
  /// [_interruptSettleTimeout], for the running turn to end: the CLI
  /// acknowledges the interrupt before it writes the reply's text so far, the
  /// turn's interrupt record and its result, so a teardown right after the
  /// acknowledgement would drop them. A turn the CLI started on
  /// its own (a wakeup, a task report) has no pending turn here, so the caller
  /// passes its end as [selfStartedTurnEnd].
  Future<void> interrupt({
    required String sessionId,
    required Future<void>? selfStartedTurnEnd,
  }) async {
    final process = _resident[sessionId];
    if (process == null) return;
    process.interrupted = true;
    final waiting = [
      for (final pending in process.pendingTurns)
        if (!pending.reachesAgent.isCompleted) pending,
    ];
    // Null while unanswered: a failed interrupt ends in the teardown, which
    // drops every frame the CLI had not read yet.
    Set<String>? cancelled;
    try {
      cancelled = (await process.client.interrupt()).cancelled?.toSet() ?? const {};
    } finally {
      // A frame the CLI still holds (`still_queued`) is read after the
      // interrupted turn.
      for (final pending in waiting) {
        if (cancelled == null) {
          pending.settleUnanswered(reach: PluginSesoriPromptReach.dropped);
        } else {
          pending.settleReach(
            reach: cancelled.contains(pending.messageId)
                ? PluginSesoriPromptReach.dropped
                : PluginSesoriPromptReach.read,
          );
        }
      }
    }
    final running = [
      for (final pending in process.pendingTurns)
        if (pending.started && !pending.settled) pending.outcome.future,
      ?selfStartedTurnEnd,
    ];
    if (running.isEmpty) return;
    await Future.wait(running).timeout(_interruptSettleTimeout, onTimeout: () => const []);
  }

  Future<void> teardown({required String sessionId}) async {
    _sessionGenerations[sessionId] = (_sessionGenerations[sessionId] ?? 0) + 1;
    _sessionAccounts.remove(sessionId);
    final connection = _connecting[sessionId];
    final connectingClient = _connectingClients[sessionId];
    final process = _resident.remove(sessionId);
    if (process != null) {
      // An explicit teardown ends the resident process exactly like a natural
      // exit does, and everything that lived only inside it (background
      // tasks, wakeup timers) must observe that the same way.
      if (!_events.isClosed) {
        _events.add(ClaudeSessionProcessExited(sessionId: sessionId, interrupted: process.interrupted));
      }
      _settlePendingTurns(
        process: process,
        outcome: process.interrupted ? const ClaudeTurnInterrupted() : const ClaudeTurnFailed(),
      );
      try {
        await process.cancelMessages();
      } on Object catch (error, stack) {
        Log.w("[claude] failed to cancel process message subscription", error, stack);
      } finally {
        await process.client.dispose();
      }
    }
    if (connectingClient != null) await connectingClient.dispose();
    if (connection != null) {
      try {
        await connection;
      } on Object {
        // This teardown invalidated the connection generation. The connecting
        // caller receives the cancellation; teardown only waits for child reap.
      }
    }
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    final sessionIds = {..._resident.keys, ..._connecting.keys}.toList(growable: false);
    for (final sessionId in sessionIds) {
      await teardown(sessionId: sessionId);
    }
    await _events.close();
  }

  /// The token of [accountId]'s sign-in. While the keychain is locked, a
  /// process already on that account keeps the one it has.
  Future<String?> _tokenFor({required String sessionId, required String accountId}) async {
    try {
      return await _readToken(accountId: accountId);
    } on ClaudeKeychainLockedException {
      final launched = _sessionAccounts[sessionId];
      if (_resident.containsKey(sessionId) && launched?.accountId == accountId) return launched?.token;
      rethrow;
    }
  }

  Future<String?> _readToken({required String accountId}) async {
    try {
      return await _accountTokens.read(accountId: accountId);
    } on HostSecretStoreLockedException catch (error) {
      throw ClaudeKeychainLockedException(cause: error);
    }
  }

  Future<String> _accountToken({required String accountId}) async {
    final token = await _readToken(accountId: accountId);
    if (token != null) return token;
    throw const PluginAuthenticationRequiredException(
      operation: "claude session",
      actionHint: "This Claude Code account is signed out. Sign it in again from Sesori.",
      recovery: PluginAuthenticationRecovery.login,
      message: "Claude Code account has no sign-in",
    );
  }

  void forgetSession({required String sessionId}) {
    _startedSessions.remove(sessionId);
  }

  Future<void> _connect({
    required String? accountId,
    required String sessionId,
    required String directory,
    required ClaudeSessionLaunch launch,
    required ClaudeProcessPurpose purpose,
    required String? model,
    required ClaudeEffortLevel? effort,
    required ClaudePermissionMode? permissionMode,
    required List<String> allowedTools,
    required int generation,
  }) async {
    // Read before anything is minted, so a missing sign-in leaves nothing behind.
    final Map<String, String> environment;
    if (accountId == null) {
      environment = _environment;
      _sessionAccounts.remove(sessionId);
    } else {
      final token = await _accountToken(accountId: accountId);
      // The project's own key would win over the token and bill another account.
      if (await _projectSettings.setsOwnCredential(directory: directory)) {
        throw const ClaudeProjectCredentialException();
      }
      // A teardown during the read owns the session now; a later connect records its own account.
      if (_disposed || (_sessionGenerations[sessionId] ?? 0) != generation) {
        throw StateError("Claude session residency was cancelled");
      }
      environment = {..._environment, "CLAUDE_CODE_OAUTH_TOKEN": token};
      _sessionAccounts[sessionId] = (accountId: accountId, token: token);
    }
    // Every session launch, resume and respawn gets its own token. Claude's
    // session id is known before the launch, so the binding is immediate.
    final sesoriMcpLaunch = purpose == ClaudeProcessPurpose.session ? _sesoriMcp.mint() : null;
    if (sesoriMcpLaunch != null) _sesoriMcp.bind(launch: sesoriMcpLaunch, backendSessionId: sessionId);
    final sesoriMcp = sesoriMcpLaunch == null ? null : await _sesoriMcpConfig.write(launch: sesoriMcpLaunch);
    final client = ClaudeStreamClient(
      launchSpec: ClaudeLaunchSpec(
        binaryPath: _binaryPath,
        workingDirectory: directory,
        launch: launch,
        purpose: purpose,
        model: model,
        effort: effort,
        permissionMode: permissionMode,
        allowedTools: allowedTools,
        transcriptsDirectory: _transcriptsDirectory,
        uploadsDirectory: _uploadsDirectory,
        sesoriMcp: sesoriMcp,
        // Null exactly when launches get no Sesori tools. The catalog probe
        // loads the skills too, so the app lists them as sessions see them.
        sesoriPluginDirectory: _sesoriMcp.skillBundle?.pluginRoot,
        environment: environment,
      ),
      processFactory: _processFactory,
    );
    _connectingClients[sessionId] = client;
    try {
      await client.connect();
    } on Object catch (error, stackTrace) {
      final wasTornDown = _disposed || (_sessionGenerations[sessionId] ?? 0) != generation;
      if (wasTornDown || purpose != ClaudeProcessPurpose.session) rethrow;
      Error.throwWithStackTrace(
        switch (error) {
          // It names its own reason.
          PluginWorkingDirectoryMissingException() => error,
          _ => ClaudeStartFailedException(innerError: error),
        },
        stackTrace,
      );
    } finally {
      if (identical(_connectingClients[sessionId], client)) {
        _connectingClients.remove(sessionId);
      }
      // Claude has read the file by the end of the handshake, and the token
      // must not outlive that on disk.
      if (sesoriMcp != null) await _deleteSesoriMcpConfig(config: sesoriMcp);
    }
    if (_disposed || (_sessionGenerations[sessionId] ?? 0) != generation) {
      await client.dispose();
      throw StateError("Claude session residency was cancelled");
    }

    final process = _ResidentProcess(
      client: client,
      resumed: launch is! ClaudeNewSession,
      usage: ClaudeTurnUsageTracker(resumed: launch is! ClaudeNewSession),
      appliedModel: model,
      appliedEffort: effort,
      appliedPermissionMode: permissionMode,
      appliedFastMode: false,
    );
    void handle(ClaudeStreamMessage received) {
      final message = _withoutMergedMessages(sessionId: sessionId, process: process, message: received);
      final current = _resident[sessionId];
      if ((current?.resumed ?? false) && current?.appliedModel == null && message is ClaudeAssistantMessage) {
        current?.appliedModel = message.model;
      }
      if (_echoBeforeCompaction(sessionId: sessionId, process: process, message: message)
          case (:final echo, :final promptId) when !_events.isClosed) {
        _events.add(
          ClaudeSessionProcessMessage(
            sessionId: sessionId,
            message: echo,
            interrupted: process.interrupted,
            promptId: promptId,
          ),
        );
      }
      if (message case ClaudeCommandStartedMessage(:final commandUuid)) {
        for (final pending in process.pendingTurns) {
          if (pending.messageId == commandUuid) pending.settleReach(reach: PluginSesoriPromptReach.read);
        }
        return;
      }
      if (message case ClaudeUserMessage(parentToolUseId: null, :final uuid?)) {
        // The CLI echoes a frame once it read it (`--replay-user-messages`).
        for (final pending in process.pendingTurns) {
          if (pending.messageId != uuid) continue;
          pending.settleReach(reach: PluginSesoriPromptReach.read);
          // A command's echo is matched nowhere else. One sent while a
          // background sub-agent worked looks like it joined a running turn,
          // and unless started, its result settles neither it nor any later turn.
          if (!pending.settled) pending.started = true;
        }
        if (process.earlyEchoIds.remove(uuid)) return;
      }
      // Read before the turn settles, so an error here still ends it as failed.
      final usage = message is ClaudeResultMessage ? process.usage.settle(result: message) : null;
      final promptId = _trackTurnMessage(process: process, message: message);
      if (!_events.isClosed) {
        if (usage != null) _events.add(ClaudeSessionProcessTurnUsage(sessionId: sessionId, usage: usage));
        _events.add(
          ClaudeSessionProcessMessage(
            sessionId: sessionId,
            message: message,
            interrupted: process.interrupted,
            promptId: promptId,
          ),
        );
      }
    }

    process.messages = client.messages.listen(
      dropOnError(
        operation: "tracking its turn",
        sessionIdOf: (_) => sessionId,
        handle: handle,
        failedTurnEnd: (message) => message is! ClaudeResultMessage
            ? null
            : ClaudeStreamMessage.parse({
                "type": "result",
                "session_id": sessionId,
                "uuid": message.uuid,
                "is_error": true,
              }),
      ),
    );
    _resident[sessionId] = process;
    unawaited(client.processExit.then((_) => _handleExit(sessionId: sessionId, process: process)));
  }

  Future<void> _deleteSesoriMcpConfig({required ClaudeSesoriMcpConfigFile config}) async {
    try {
      await _sesoriMcpConfig.delete(config: config);
    } on Object catch (error, stack) {
      Log.w("[claude] failed to delete the Sesori MCP config ${config.path}", error, stack);
    }
  }

  Future<void> _handleExit({required String sessionId, required _ResidentProcess process}) async {
    if (!identical(_resident[sessionId], process)) return;
    _resident.remove(sessionId);
    if (!_events.isClosed) {
      _events.add(ClaudeSessionProcessExited(sessionId: sessionId, interrupted: process.interrupted));
    }
    _settlePendingTurns(
      process: process,
      outcome: process.interrupted ? const ClaudeTurnInterrupted() : ClaudeTurnExited(),
    );
    try {
      await process.cancelMessages();
    } on Object catch (error, stack) {
      Log.w("[claude] failed to cancel exited process subscription", error, stack);
    } finally {
      await process.client.dispose();
    }
  }

  /// The CLI compacts before it echoes the prompt that opens a turn, so the
  /// compaction row would land above that prompt and the prompt would jump
  /// above it once echoed. The prompt went first, so it is echoed here, under
  /// the uuid it was sent with, exactly as the CLI will echo it; the CLI's own
  /// echo is then dropped.
  ({ClaudeUserMessage echo, String promptId})? _echoBeforeCompaction({
    required String sessionId,
    required _ResidentProcess process,
    required ClaudeStreamMessage message,
  }) {
    if (message is! ClaudeStatusMessage || !message.isCompacting) return null;
    final opener = process.pendingTurns.where((pending) => !pending.settled && !pending.replayObserved).firstOrNull;
    if (opener == null) return null;
    final promptId = opener.promptId;
    final content = opener.replayContent;
    // A prompt sent mid-turn joins it only at the next tool boundary, so a
    // compaction now is the running turn's, not that prompt's.
    if (promptId == null || content == null || (!opener.started && process.turnActive)) return null;
    final echo = _earlyEcho(sessionId: sessionId, process: process, pending: opener, content: content);
    if (echo == null) return null;
    return (echo: echo, promptId: promptId);
  }

  /// [message], holding only what was sent under its uuid.
  ///
  /// The CLI joins prompts that wait together as a turn ends into one. It
  /// echoes each on its own, except the last: that echo has the last one's uuid
  /// and the content of all of them (seen on 2.1.354).
  ClaudeStreamMessage _withoutMergedMessages({
    required String sessionId,
    required _ResidentProcess process,
    required ClaudeStreamMessage message,
  }) {
    if (message is! ClaudeUserMessage) return message;
    final sent = process.pendingTurns.where((pending) => pending.messageId == message.uuid).firstOrNull;
    final content = sent?.replayContent;
    if (sent == null || content == null || _samePromptContent(expected: content, actual: message.message["content"])) {
      return message;
    }
    return _echoOf(
      sessionId: sessionId,
      pending: sent,
      content: content,
      timestamp: message.timestamp ?? sent.dispatchedAt,
    );
  }

  /// The CLI's echo of [pending], with [content] as it was sent.
  ClaudeStreamMessage _echoOf({
    required String sessionId,
    required _PendingTurn pending,
    required List<Map<String, Object?>> content,
    required DateTime timestamp,
  }) => ClaudeStreamMessage.parse({
    "type": "user",
    "message": {"role": "user", "content": content},
    "session_id": sessionId,
    "parent_tool_use_id": null,
    "uuid": pending.messageId,
    "timestamp": timestamp.toUtc().toIso8601String(),
    "isReplay": true,
  });

  /// [pending]'s echo, made before the CLI's own, which is then dropped.
  ClaudeUserMessage? _earlyEcho({
    required String sessionId,
    required _ResidentProcess process,
    required _PendingTurn pending,
    required List<Map<String, Object?>> content,
  }) {
    final echo = _echoOf(
      sessionId: sessionId,
      pending: pending,
      content: content,
      timestamp: pending.dispatchedAt,
    );
    if (echo is! ClaudeUserMessage) return null;
    pending
      ..replayObserved = true
      ..started = true;
    process
      ..turnActive = true
      ..earlyEchoIds.add(pending.messageId);
    _removeSettledReplays(process: process);
    return echo;
  }

  String? _trackTurnMessage({required _ResidentProcess process, required ClaudeStreamMessage message}) {
    // A turn starting after the interrupted turn settled is new work — the
    // wake-up turn a kept sub-agent triggers, or the notification that opens
    // it — so the post-interrupt window closes and its frames render again.
    if (!process.turnActive && process.interruptSettled && _startsNewTurn(message)) {
      process.interrupted = false;
      process.interruptSettled = false;
    }
    switch (message) {
      case ClaudeUserMessage(parentToolUseId: null) when message.originKind != ClaudeMessageOriginKind.peer:
        // Claude normally marks stdin echoes with `isReplay`, but attachment
        // echoes can omit it. Only the bridge writes image turns to stdin, so
        // an unmarked image echo still identifies them; unmarked text stays
        // uncorrelated. An echo under a uuid the bridge sent is that prompt's.
        final sent = process.pendingTurns.where((pending) => pending.messageId == message.uuid).firstOrNull;
        for (final pending in process.pendingTurns) {
          final replayContent = pending.replayContent;
          if ((sent != null && !identical(pending, sent)) ||
              pending.replayObserved ||
              replayContent == null ||
              (!message.isReplay && !_containsImageContent(replayContent)) ||
              !_samePromptContent(expected: replayContent, actual: message.message["content"])) {
            continue;
          }
          pending.replayObserved = true;
          if (!pending.settled) {
            pending.started = true;
            process.turnActive = true;
          }
          final promptId = pending.promptId;
          _removeSettledReplays(process: process);
          return promptId;
        }
      case ClaudeStreamEventMessage() ||
          ClaudeAssistantMessage() ||
          ClaudeControlRequestMessage() ||
          ClaudeStatusMessage(isCompacting: true):
        process.turnActive = true;
      case final ClaudeResultMessage message:
        if (process.interrupted) process.interruptSettled = true;
        final outcome = process.interrupted
            ? const ClaudeTurnInterrupted()
            : message.isError
            ? const ClaudeTurnFailed()
            : const ClaudeTurnCompleted();
        for (final pending in process.pendingTurns) {
          if (pending.settled) continue;
          if (!pending.started) break;
          // A resumed CLI answers the notice of a background task its
          // transcript left unfinished with a result of its own, before it
          // reads the prompt behind it; that prompt has not run yet. An early
          // echo is the bridge's own, so only the CLI's echo shows it was read.
          if (message.originKind == ClaudeMessageOriginKind.taskNotification &&
              (!pending.replayObserved || process.earlyEchoIds.contains(pending.messageId))) {
            break;
          }
          pending.settle(outcome: outcome, interrupting: process.interrupted);
        }
        _removeSettledReplays(process: process);
        process.turnActive = false;
      case ClaudeInitMessage() ||
          ClaudeCompactBoundaryMessage() ||
          ClaudeStatusMessage() ||
          ClaudeTaskStartedMessage() ||
          ClaudeTaskNotificationMessage() ||
          ClaudeApiRetryMessage() ||
          ClaudeUserMessage() ||
          ClaudeControlCancelRequestMessage() ||
          ClaudeControlResponseMessage() ||
          ClaudeRateLimitEventMessage() ||
          ClaudeIgnoredMessage() ||
          ClaudeCommandStartedMessage() ||
          ClaudeUnknownMessage():
        break;
    }
    return null;
  }

  void _removeSettledReplays({required _ResidentProcess process}) {
    while (process.pendingTurns.isNotEmpty) {
      final pending = process.pendingTurns.first;
      if (!pending.settled || !pending.replayObserved) return;
      process.pendingTurns.removeFirst();
    }
  }

  void _settlePendingTurns({required _ResidentProcess process, required ClaudeTurnOutcome outcome}) {
    for (final pending in process.pendingTurns) {
      // The process ended before the CLI read the frame. While an interrupt
      // is out, its answer settles that instead.
      if (!process.interrupted) pending.settleUnanswered(reach: PluginSesoriPromptReach.failed);
      pending.settle(outcome: outcome, interrupting: process.interrupted);
    }
    process.pendingTurns.clear();
    process.turnActive = false;
  }
}

final Random _messageIdRandom = Random.secure();

/// A random (version 4) UUID for a stdin user frame.
String _newMessageId() {
  final bytes = [for (var index = 0; index < 16; index++) _messageIdRandom.nextInt(256)];
  return claudeMessageUuid(hex: [for (final byte in bytes) byte.toRadixString(16).padLeft(2, "0")].join());
}

/// Matches an echoed stdin payload to the prompt that wrote it.
///
/// Claude rewrites image blocks in its echo: it adds cache directives and
/// re-encodes large images (a ~900 KB PNG comes back as a smaller JPEG), so
/// image bytes cannot identify the prompt. An image block matches any image
/// block in the same position; text and block order keep exact JSON matching.
/// Claude can also echo a single text block as plain string content (seen on
/// 2.1.316 for prompts starting with an absolute path), which matches its text.
bool _samePromptContent({required Object? expected, required Object? actual}) {
  if (expected case [{"type": "text", "text": final String text}] when actual is String) {
    return text == actual;
  }
  if (expected is List && actual is List) {
    if (expected.length != actual.length) return false;
    for (var index = 0; index < expected.length; index++) {
      if (!_samePromptContent(expected: expected[index], actual: actual[index])) return false;
    }
    return true;
  }
  if (expected is Map && actual is Map) {
    if (expected["type"] == "image" || actual["type"] == "image") {
      return expected["type"] == actual["type"];
    }
    if (expected.length != actual.length) return false;
    for (final entry in expected.entries) {
      if (!actual.containsKey(entry.key) || !_samePromptContent(expected: entry.value, actual: actual[entry.key])) {
        return false;
      }
    }
    return true;
  }
  return expected == actual;
}

bool _containsImageContent(Object? content) =>
    content is List && content.any((block) => block is Map && block["type"] == "image");

List<Map<String, Object?>> _promptContent(List<PluginPromptPart> parts) => [
  for (final part in parts)
    ...switch (part) {
      PluginPromptPartText(:final text) => [
        {"type": "text", "text": text},
      ],
      PluginPromptPartFileData(:final mime, :final base64) when mime.toLowerCase().startsWith("image/") => [
        {
          "type": "image",
          "source": {"type": "base64", "media_type": mime, "data": base64},
        },
      ],
      PluginPromptPartFileData() => const <Map<String, Object?>>[],
      PluginPromptPartFileUrl(:final url) => [
        {"type": "text", "text": url},
      ],
    },
];

/// Frames that prove a new turn (or the task completion that opens one).
bool _startsNewTurn(ClaudeStreamMessage message) => switch (message) {
  ClaudeStreamEventMessage() || ClaudeAssistantMessage() || ClaudeControlRequestMessage() => true,
  ClaudeTaskNotificationMessage() => true,
  ClaudeStatusMessage(:final isCompacting) => isCompacting,
  ClaudeUserMessage(:final taskNotifications) => taskNotifications.isNotEmpty,
  ClaudeInitMessage() ||
  ClaudeCompactBoundaryMessage() ||
  ClaudeTaskStartedMessage() ||
  ClaudeApiRetryMessage() ||
  ClaudeResultMessage() ||
  ClaudeControlCancelRequestMessage() ||
  ClaudeControlResponseMessage() ||
  ClaudeRateLimitEventMessage() ||
  ClaudeIgnoredMessage() ||
  ClaudeCommandStartedMessage() ||
  ClaudeUnknownMessage() => false,
};
