import "package:collection/collection.dart";
import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../capabilities/server_connection/connection_service.dart";
import "../capabilities/server_connection/models/connection_status.dart";
import "../capabilities/server_connection/request_computer.dart";
import "../foundation/models/session_options/session_options_request_mode.dart";
import "../foundation/models/side_question_availability.dart";
import "../logging/logging.dart";
import "../repositories/models/session_messages_through_result.dart";
import "../repositories/models/session_options_repository_result.dart";
import "../repositories/models/session_prompt_index_result.dart";
import "../repositories/models/tool_output_result.dart";
import "../repositories/plugin_repository.dart";
import "../repositories/session_repository.dart";
import "../repositories/side_chat_repository.dart";

@lazySingleton
class SessionDetailLoadService({
  required final SessionRepository _repository,
  required final PluginRepository _pluginRepository,
  required final SideChatRepository _sideChatRepository,
  required final ConnectionService _connectionService,
}) {
  /// Messages fetched when a session opens. Large enough that most sessions
  /// arrive complete in one page, small enough that a very long one does not
  /// ship in full before anything renders.
  static const initialPageSize = 50;

  /// Messages fetched per load-older request.
  static const olderPageSize = 50;

  Future<SessionDetailMetadataLoadResult> loadMetadata({required String sessionId}) async {
    if (_connectionService.currentStatus is! ConnectionConnected) {
      return const SessionDetailMetadataLoadResult.waitingForConnection();
    }
    try {
      return switch (await _repository.getSession(sessionId: sessionId)) {
        SuccessResponse(:final data) => SessionDetailMetadataLoadResult.found(session: data),
        ErrorResponse(:final error) => SessionDetailMetadataLoadResult.failed(
          error: error,
          stackTrace: StackTrace.current,
        ),
      };
    } on Object catch (error, stackTrace) {
      return SessionDetailMetadataLoadResult.failed(error: error, stackTrace: stackTrace);
    }
  }

  Future<SessionDetailLoadResult> load({required Session session, required String projectId}) {
    return _loadSnapshot(
      session: session,
      projectId: projectId,
      requireCompleteOptions: false,
      optionsMode: SessionOptionsRequestMode.dynamic,
      storedOnly: false,
    );
  }

  /// The transcript for a session whose harness is blocked.
  ///
  /// Messages are read store-only and options cache-only: both the ordinary
  /// history read and dynamic discovery are served through the bridge's
  /// may-activate path, so asking a blocked harness for them can stall the open
  /// behind a start attempt it cannot complete.
  Future<SessionDetailLoadResult> loadWithoutHarness({required Session session, required String projectId}) {
    return _loadSnapshot(
      session: session,
      projectId: projectId,
      requireCompleteOptions: false,
      optionsMode: SessionOptionsRequestMode.cacheOnly,
      storedOnly: true,
    );
  }

  Future<SessionDetailLoadResult> reload({required Session session, required String projectId}) {
    return _loadSnapshot(
      session: session,
      projectId: projectId,
      requireCompleteOptions: true,
      optionsMode: SessionOptionsRequestMode.dynamic,
      storedOnly: false,
    );
  }

  /// One page of messages older than [before], for a load-older action.
  ///
  /// Returns null when the page could not be fetched, so the caller can keep
  /// the cursor and let the user retry rather than treating it as the end of
  /// the transcript.
  Future<SessionMessagePage?> loadOlderMessages({
    required OnlyComputer computer,
    required String sessionId,
    required int before,
    required bool storedOnly,
  }) async {
    final response = await _repository.getMessages(
      computer: computer,
      sessionId: sessionId,
      limit: olderPageSize,
      before: before,
      storedOnly: storedOnly,
    );
    return switch (response) {
      SuccessResponse(:final data) => (
        messages: data.messages,
        olderMessagesCursor: data.nextCursor,
        userMessagesBefore: data.userMessagesBefore,
        promptBefore: data.promptBefore,
      ),
      ErrorResponse(:final error) => () {
        logw("Failed to load older messages: ${error.toString()}");
        return null;
      }(),
    };
  }

  /// Every message from [throughSeq] up to [before], for a jump to a prompt
  /// older than the loaded range.
  Future<SessionMessagesThroughResult> loadMessagesThrough({
    required OnlyComputer computer,
    required String sessionId,
    required int throughSeq,
    required int before,
    required bool storedOnly,
  }) async {
    final result = await _repository.getMessagesThrough(
      computer: computer,
      sessionId: sessionId,
      throughSeq: throughSeq,
      before: before,
      storedOnly: storedOnly,
    );
    if (result case SessionMessagesThroughFailure(:final error)) {
      logw("Failed to load messages through a prompt", error);
    }
    return result;
  }

  Future<SessionPromptIndexResult> loadPromptIndex({required OnlyComputer computer, required String sessionId}) async {
    final result = await _repository.getPromptIndex(computer: computer, sessionId: sessionId);
    if (result case SessionPromptIndexFailure(:final error)) {
      logw("Failed to load the prompt index", error);
    }
    return result;
  }

  /// How many side chats the session has, for an archived session's notice to
  /// offer them read-only. A failed listing counts none, so the notice offers
  /// nothing to tap.
  Future<int> countSideChats({required OnlyComputer computer, required String sessionId}) async {
    switch (await _sideChatRepository.listSideChats(computer: computer, sessionId: sessionId)) {
      case SuccessResponse(:final data):
        return data.sideChats.length;
      case ErrorResponse(:final error):
        logw("Failed to count the side chats of session $sessionId", error);
        return 0;
    }
  }

  Future<ToolOutputResult> loadToolOutput({
    required OnlyComputer computer,
    required String sessionId,
    required String messageId,
    required String partId,
  }) async {
    final result = await _repository.getToolOutput(
      computer: computer,
      sessionId: sessionId,
      messageId: messageId,
      partId: partId,
    );
    if (result case ToolOutputFailure(:final error)) {
      logw("Failed to load tool output for part $partId of message $messageId", error);
    }
    return result;
  }

  Future<SessionDetailLoadResult> _loadSnapshot({
    required Session session,
    required String projectId,
    required bool requireCompleteOptions,
    required SessionOptionsRequestMode optionsMode,
    required bool storedOnly,
  }) async {
    if (_connectionService.currentStatus is! ConnectionConnected) {
      return const SessionDetailLoadResult.waitingForConnection();
    }

    try {
      final computer = _connectionService.currentComputer;
      final sessionId = session.id;
      final effectiveProjectId = projectId.normalize() ?? session.projectID;
      final pluginId = session.pluginId;
      // Only the newest page: a long transcript otherwise ships in full on
      // every open, reconnect, and reload. Older messages load on demand.
      final messagesFuture = _repository.getMessages(
        computer: computer,
        sessionId: sessionId,
        limit: initialPageSize,
        before: null,
        storedOnly: storedOnly,
      );
      final childrenFuture = _repository.getChildren(computer: computer, sessionId: sessionId);
      final isArchived = session.time?.archived != null;
      // An archived session cannot prompt; its options only name what it ran
      // with, so a cached catalog is enough and never wakes the harness.
      final optionsFuture = _loadSessionOptions(
        projectId: effectiveProjectId,
        pluginId: pluginId,
        requireComplete: requireCompleteOptions && !isArchived,
        mode: isArchived ? SessionOptionsRequestMode.cacheOnly : optionsMode,
      );
      final pluginCapabilitiesFuture = _loadPluginCapabilities(pluginId: pluginId, isArchived: isArchived);
      // Stage 4 child discovery persists legacy bindings. Pending input must
      // observe those bindings rather than race the compatibility backfill.
      final childrenResponse = await childrenFuture;
      final questionsFuture = _repository.getPendingQuestions(sessionId: sessionId);
      final permissionsFuture = _repository.getPendingPermissions(sessionId: sessionId);
      final statusesFuture = _repository.getSessionStatuses(computer: const ConnectedComputer());
      final queuedPromptsFuture = _repository.getQueuedPrompts(sessionId: sessionId);
      final (
        messagesResponse,
        questionsResponse,
        permissionsResponse,
        statusesResponse,
        queuedPromptsResponse,
      ) = await (
        messagesFuture,
        questionsFuture,
        permissionsFuture,
        statusesFuture,
        queuedPromptsFuture,
      ).wait;
      final (optionsResult, pluginCapabilities) = await (
        optionsFuture,
        pluginCapabilitiesFuture,
      ).wait;
      final options = switch (optionsResult) {
        _SessionDetailOptionsAvailable(:final options) => options,
        _SessionDetailOptionsFailure(:final error, :final stackTrace) => Error.throwWithStackTrace(error, stackTrace),
      };
      final messagesPage = switch (messagesResponse) {
        SuccessResponse(:final data) => data,
        ErrorResponse(:final error) => throw error,
      };
      final promptDefaults = messagesPage.replayedPromptDefaults ?? session.promptDefaults;

      final pendingQuestions = switch (questionsResponse) {
        SuccessResponse(:final data) => data.data,
        ErrorResponse(:final error) => () {
          logw("Failed to load pending questions; treating the session as having none", error);
          return <PendingQuestion>[];
        }(),
      };
      final (pendingPermissions, editsAutoAccepted) = switch (permissionsResponse) {
        SuccessResponse(:final data) => (data.data, data.editsAutoAccepted),
        ErrorResponse(:final error) => () {
          logw("Failed to load pending permissions; treating the session as having none", error);
          return (<PendingPermission>[], false);
        }(),
      };
      // An error is also the old-bridge (unknown route) path: no queue info.
      final bridgeQueuedPrompts = switch (queuedPromptsResponse) {
        SuccessResponse(:final data) => data.data,
        ErrorResponse() => null,
      };
      final childSessions = switch (childrenResponse) {
        SuccessResponse(:final data) => data.items,
        ErrorResponse(:final error) => () {
          logw("Failed to load child sessions; treating the session as having none", error);
          return <Session>[];
        }(),
      };
      final statuses = switch (statusesResponse) {
        SuccessResponse(:final data) when !data.unavailablePluginIds.contains(pluginId) => data.statuses,
        SuccessResponse() => null,
        ErrorResponse(:final error) => () {
          logw("Failed to load session statuses; leaving them unknown", error);
          return null;
        }(),
      };
      return SessionDetailLoadResult.loaded(
        snapshot: SessionDetailSnapshot(
          pluginId: pluginId,
          supportsPromptAttachments: pluginCapabilities.supportsPromptAttachments,
          supportsFileUploads: pluginCapabilities.supportsFileUploads,
          offersSessionMcp: pluginCapabilities.offersSessionMcp,
          namesCommandInvocations: pluginCapabilities.namesCommandInvocations,
          supportsRewind: pluginCapabilities.supportsRewind,
          sideQuestions: pluginCapabilities.sideQuestions,
          messages: messagesPage.messages,
          olderMessagesCursor: messagesPage.nextCursor,
          userMessagesBefore: messagesPage.userMessagesBefore,
          promptBefore: messagesPage.promptBefore,
          awaitingHarnessSync: messagesPage.awaitingHarnessSync,
          cannotContinueMessage: messagesPage.cannotContinueMessage,
          pendingQuestions: pendingQuestions,
          pendingPermissions: pendingPermissions,
          editsAutoAccepted: editsAutoAccepted,
          bridgeQueuedPrompts: bridgeQueuedPrompts,
          childSessions: childSessions,
          statuses: statuses,
          agents: options.agents,
          providerData: options.providerData,
          commands: options.commands,
          areOptionsStale: options.areStale,
          canonicalSessionTitle: session.title,
          promptDefaults: promptDefaults,
          isRootSession: session.parentID == null,
          isArchived: isArchived,
        ),
      );
    } on Object catch (error, stackTrace) {
      return SessionDetailLoadResult.failed(error: error, stackTrace: stackTrace);
    }
  }

  Future<_SessionDetailOptionsResult> _loadSessionOptions({
    required String? projectId,
    required String? pluginId,
    required bool requireComplete,
    required SessionOptionsRequestMode mode,
  }) async {
    final normalizedProjectId = projectId?.normalize();
    if (normalizedProjectId == null || pluginId == null) {
      return const _SessionDetailOptionsAvailable(
        options: (
          agents: <AgentInfo>[],
          providerData: ProviderListResponse(items: <ProviderInfo>[], connectedOnly: false),
          commands: <CommandInfo>[],
          areStale: false,
        ),
      );
    }

    _SessionDetailOptionsResult fromCatalog(SessionOptionsCatalog catalog, {bool areStale = false}) =>
        _SessionDetailOptionsAvailable(
          options: (
            agents: catalog.agents,
            providerData: ProviderListResponse(
              items: catalog.providers,
              connectedOnly: catalog.providersConnectedOnly,
            ),
            commands: catalog.commands,
            areStale: areStale,
          ),
        );
    const unavailable = _SessionDetailOptionsAvailable(
      options: (
        agents: <AgentInfo>[],
        providerData: null,
        commands: <CommandInfo>[],
        areStale: false,
      ),
    );

    final result = await _repository.loadSessionOptions(
      projectId: normalizedProjectId,
      pluginId: pluginId,
      mode: mode,
    );
    switch (result) {
      case SessionOptionsRepositoryAvailable(:final catalog, :final isStale):
        return fromCatalog(catalog, areStale: isStale);
      case SessionOptionsRepositoryUnsupported():
        // The legacy routes below capture through the plugin runtime, which may
        // start the harness. A cache-only read exists precisely to avoid that,
        // so it declines the fallback rather than trading one activation path
        // for another.
        if (mode == SessionOptionsRequestMode.cacheOnly) return unavailable;
        // COMPATIBILITY 2026-08-09 (v1.8.0): Bridges older than v1.7.0 do not
        // expose /session/options. Remove this fallback once public bridges
        // older than v1.7.0 are unsupported.
        switch (await _repository.loadLegacySessionOptions(projectId: normalizedProjectId, pluginId: pluginId)) {
          case LegacySessionOptionsRepositoryAvailable(:final catalog):
            return fromCatalog(catalog);
          case LegacySessionOptionsRepositoryPartial(:final catalog, :final errors):
            if (requireComplete) {
              return _SessionDetailOptionsFailure(
                error: _LegacySessionOptionsLoadError(errors: errors),
                stackTrace: StackTrace.current,
              );
            }
            for (final failure in errors) {
              loge("Failed to load legacy ${failure.source.name}", failure.error);
            }
            return fromCatalog(catalog);
          case LegacySessionOptionsRepositoryFailure(:final errors):
            if (requireComplete) {
              return _SessionDetailOptionsFailure(
                error: _LegacySessionOptionsLoadError(errors: errors),
                stackTrace: StackTrace.current,
              );
            }
            for (final failure in errors) {
              loge("Failed to load legacy ${failure.source.name}", failure.error);
            }
            return unavailable;
        }
      case SessionOptionsRepositoryProjectNotFound(:final error) || SessionOptionsRepositoryFailure(:final error):
        if (requireComplete) return _SessionDetailOptionsFailure(error: error, stackTrace: StackTrace.current);
        loge("Failed to load session options", error);
        return unavailable;
      case SessionOptionsRepositoryCacheUnavailable():
        if (requireComplete) {
          return _SessionDetailOptionsFailure(
            error: StateError("Session options cache is unavailable"),
            stackTrace: StackTrace.current,
          );
        }
        return unavailable;
      case SessionOptionsRepositoryAuthenticationRequired():
        if (requireComplete) {
          return _SessionDetailOptionsFailure(
            error: StateError("Session options require provider authentication"),
            stackTrace: StackTrace.current,
          );
        }
        logw("Session options require provider authentication for plugin $pluginId");
        return unavailable;
      case SessionOptionsRepositoryRefreshFailedRetained():
        if (requireComplete) {
          return _SessionDetailOptionsFailure(
            error: StateError("Session options refresh failed"),
            stackTrace: StackTrace.current,
          );
        }
        logw("Failed to refresh session options; cached options were retained");
        return unavailable;
      case SessionOptionsRepositoryRefreshFailedUnavailable():
        if (requireComplete) {
          return _SessionDetailOptionsFailure(
            error: StateError("Session options refresh failed with no cached options"),
            stackTrace: StackTrace.current,
          );
        }
        logw("Failed to refresh session options and no cached options are available");
        return unavailable;
    }
  }

  static const _PluginCapabilities _unresolvedPluginCapabilities = (
    supportsPromptAttachments: null,
    supportsFileUploads: null,
    offersSessionMcp: true,
    namesCommandInvocations: false,
    supportsRewind: false,
    sideQuestions: SideQuestionAvailability.unresolved,
  );

  /// Reads the prompt, MCP and side-question capabilities from one plugin
  /// listing. An archived session cannot prompt, so its prompt capabilities
  /// stay unresolved; its side chats stay readable, so side questions don't.
  Future<_PluginCapabilities> _loadPluginCapabilities({required String? pluginId, required bool isArchived}) async {
    if (pluginId == null) return _unresolvedPluginCapabilities;

    try {
      switch (await _pluginRepository.listPlugins()) {
        case SuccessResponse(:final data):
          final plugin = data.plugins.firstWhereOrNull((plugin) => plugin.id == pluginId);
          return (
            supportsPromptAttachments: isArchived ? null : plugin?.supportsPromptAttachments,
            supportsFileUploads: isArchived ? null : data.supportsFileUploads,
            offersSessionMcp: switch (plugin?.mcpScopes) {
              final scopes? => scopes.contains(McpScopeKind.session),
              // COMPATIBILITY 2026-11-09 (v1.12.0): an older bridge reports no
              // scopes, so keep the entry it has always had. A harness missing
              // from the listing is unknown as well. Remove the compatibility
              // part with the nullable field.
              null => true,
            },
            namesCommandInvocations: plugin?.namesCommandInvocations ?? false,
            // An older bridge declares no branching, so it offers no edit.
            supportsRewind:
                !isArchived && (plugin?.sessionBranching.contains(SessionBranchingOperation.rewind) ?? false),
            sideQuestions: switch (plugin) {
              // An older bridge has no side-question routes, whatever its
              // harnesses could answer.
              _ when !data.supportsSideQuestions => SideQuestionAvailability.bridgeUpdateRequired,
              null => SideQuestionAvailability.unresolved,
              PluginMetadata(supportsSideQuestions: false) => SideQuestionAvailability.harnessUnsupported,
              PluginMetadata(supportsSideQuestions: true) => SideQuestionAvailability.available,
            },
          );
        case ErrorResponse(:final error):
          logw("Failed to load plugin capabilities for plugin $pluginId", error);
          return _unresolvedPluginCapabilities;
      }
    } on Object catch (error, stackTrace) {
      logw("Failed to load plugin capabilities for plugin $pluginId", error, stackTrace);
      return _unresolvedPluginCapabilities;
    }
  }
}

class const SessionDetailSnapshot({
  /// The harness running this session, or `null` when neither the session nor
  /// the project fallback resolved it.
  required final String? pluginId,

  /// Whether the session's plugin explicitly declares inline attachment
  /// support, or `null` when plugin metadata could not be resolved.
  required final bool? supportsPromptAttachments,

  /// Whether the session's bridge saves prompt files that are not inline
  /// images, or `null` when the session is archived or has no plugin id, or
  /// its plugin listing could not be read.
  required final bool? supportsFileUploads,

  /// Whether the session menu offers MCP. False only when the bridge reports
  /// that the session's harness answers no MCP for a session, so the entry
  /// would open a dead end; true whenever that is unknown.
  required final bool offersSessionMcp,

  /// Whether the session's plugin names the command, skill or MCP prompt a
  /// user turn ran, so a command not confirmed yet can show its card. False
  /// when plugin metadata could not be resolved.
  required final bool namesCommandInvocations,

  /// Whether the bridge can edit and resend the session's earlier messages.
  /// False when the session is archived or plugin metadata could not be
  /// resolved.
  required final bool supportsRewind,

  /// Whether the session can ask side questions, and if not, why.
  required final SideQuestionAvailability sideQuestions,
  required final List<MessageWithParts> messages,

  /// Cursor for the page before [messages], or null when the transcript is
  /// complete — either because it all fits, or because the bridge predates
  /// pagination and always sends everything.
  required final int? olderMessagesCursor,

  /// How many of the session's user messages precede [messages], or null
  /// from a bridge that does not count them.
  required final int? userMessagesBefore,

  /// The newest prompt older than [messages]; null from a bridge that does not
  /// send it.
  required final SessionPromptBefore? promptBefore,

  /// Whether the bridge answered from a store it knows is behind the harness,
  /// so [messages] may be missing the newest ones. Only a store-only read, or
  /// a read the harness could not backfill because it cannot restore the
  /// session (see [cannotContinueMessage]), can see this true.
  required final bool awaitingHarnessSync,

  /// The harness's explanation of why the session can no longer be
  /// continued, or null when nothing restricts it.
  required final String? cannotContinueMessage,
  required final List<PendingQuestion> pendingQuestions,

  /// The prompts the bridge's queue holds, or null when it could not be read.
  required final List<QueuedSessionPrompt>? bridgeQueuedPrompts,

  required final List<PendingPermission> pendingPermissions,

  /// Whether the session's file edits run without asking for the rest of the
  /// session. False when the bridge could not say.
  required final bool editsAutoAccepted,
  required final List<Session> childSessions,

  /// The bridge's statuses by session id, where a session missing is idle.
  /// Null when the read failed or skipped this session's harness, so its
  /// status is unknown.
  required final Map<String, SessionStatus>? statuses,
  required final List<AgentInfo> agents,
  required final ProviderListResponse? providerData,
  required final List<CommandInfo> commands,

  /// Whether the bridge served these options from a snapshot old enough to be
  /// worth refreshing behind the user. The options stay usable meanwhile; the
  /// cubit brings them up to date without a loading state.
  required final bool areOptionsStale,
  required final String? canonicalSessionTitle,
  required final SessionPromptDefaults? promptDefaults,

  /// Whether this session is a root (main) session. `true` when the session
  /// metadata confirms `parentID == null`; `false` when `parentID != null`;
  /// `null` when the session metadata lookup failed, so we cannot tell.
  required final bool? isRootSession,
  required final bool isArchived,
});

/// One page of history plus the cursor for the page before it and how many
/// user messages precede it, when the bridge counts them.
typedef SessionMessagePage = ({
  List<MessageWithParts> messages,
  int? olderMessagesCursor,
  int? userMessagesBefore,
  SessionPromptBefore? promptBefore,
});

typedef _PluginCapabilities = ({
  bool? supportsPromptAttachments,
  bool? supportsFileUploads,
  bool offersSessionMcp,
  bool namesCommandInvocations,
  bool supportsRewind,
  SideQuestionAvailability sideQuestions,
});

typedef _SessionDetailOptions = ({
  List<AgentInfo> agents,
  ProviderListResponse? providerData,
  List<CommandInfo> commands,
  bool areStale,
});

sealed class const _SessionDetailOptionsResult();

final class const _SessionDetailOptionsAvailable({required final _SessionDetailOptions options})
    extends _SessionDetailOptionsResult;

final class const _SessionDetailOptionsFailure({required final Object error, required final StackTrace stackTrace})
    extends _SessionDetailOptionsResult;

final class _LegacySessionOptionsLoadError({required List<LegacySessionOptionError> errors}) implements Exception {
  final List<LegacySessionOptionError> errors = List.unmodifiable(errors);

  @override
  String toString() => errors.map((failure) => "${failure.source.name}: ${failure.error.toString()}").join("; ");
}

sealed class const SessionDetailMetadataLoadResult() {
  const factory found({required Session session}) = SessionDetailMetadataFound;

  const factory waitingForConnection() = SessionDetailMetadataWaitingForConnection;

  const factory failed({
    required Object error,
    required StackTrace? stackTrace,
  }) = SessionDetailMetadataFailed;
}

final class const SessionDetailMetadataFound({required final Session session}) extends SessionDetailMetadataLoadResult;

final class const SessionDetailMetadataWaitingForConnection() extends SessionDetailMetadataLoadResult;

final class const SessionDetailMetadataFailed({required final Object error, required final StackTrace? stackTrace})
    extends SessionDetailMetadataLoadResult;

sealed class const SessionDetailLoadResult() {
  const factory loaded({
    required SessionDetailSnapshot snapshot,
  }) = SessionDetailLoadResultLoaded;

  const factory waitingForConnection() = SessionDetailLoadResultWaitingForConnection;

  const factory failed({
    required Object error,
    required StackTrace? stackTrace,
  }) = SessionDetailLoadResultFailed;
}

final class const SessionDetailLoadResultLoaded({
  required final SessionDetailSnapshot snapshot,
}) extends SessionDetailLoadResult;

final class const SessionDetailLoadResultWaitingForConnection() extends SessionDetailLoadResult;

final class const SessionDetailLoadResultFailed({required final Object error, required final StackTrace? stackTrace})
    extends SessionDetailLoadResult;
