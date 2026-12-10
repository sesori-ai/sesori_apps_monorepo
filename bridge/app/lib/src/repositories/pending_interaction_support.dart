import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart"
    show PendingExternalAction, PendingForm, PendingPermission, PendingQuestion;

import "../api/database/daos/session_dao.dart";
import "../api/database/tables/session_table.dart";
import "mappers/plugin_external_action_mapper.dart";
import "mappers/plugin_form_mapper.dart";
import "mappers/plugin_permission_mapper.dart";
import "mappers/plugin_question_mapper.dart";
import "models/session_operation.dart";

class PendingInteractionSupport({required final SessionDao _sessionDao}) {
  Future<SessionDto> requireBinding({
    required String sessionId,
    required SessionOperation operation,
  }) async {
    final binding = await _sessionDao.getSession(sessionId: sessionId);
    if (binding == null) {
      throw PluginOperationException.notFound(
        operation: operation.name,
        message: "session $sessionId was not found",
      );
    }
    return binding;
  }

  Future<Set<String>?> readPendingTombstones({
    required BridgePluginApi plugin,
    required String backendSessionId,
  }) async {
    if (plugin is! BridgeDerivedProjectsPluginApi) return const <String>{};
    final tombstones = await _sessionDao.getTombstonedSessionIds(pluginId: plugin.id);
    return tombstones.contains(backendSessionId) ? null : tombstones;
  }

  bool isVisible({
    required String sessionId,
    required String? displaySessionId,
    required Set<String> tombstones,
  }) => !tombstones.contains(sessionId) && (displaySessionId == null || !tombstones.contains(displaySessionId));

  /// The backend session to answer interaction [interactionId] on: the
  /// unbound session that asked it, read from [backendSessionId]'s pending
  /// list (which holds its descendants' too), or [backendSessionId] itself.
  ///
  /// A sub-agent whose child session was never bound has its requests shown
  /// under its root, so the reply arrives naming the root; harnesses that
  /// address replies by session need the child. Throws a not-found
  /// [PluginOperationException] when the session or the interaction's owner
  /// or display session was deleted from a bridge-derived plugin.
  Future<String> resolveMutationTarget({
    required String interactionId,
    required String backendSessionId,
    required SessionOperation operation,
    required BridgePluginApi plugin,
    required Future<List<({String id, String sessionID, String? displaySessionId})>> Function() readPending,
  }) async {
    final tombstones = plugin is BridgeDerivedProjectsPluginApi
        ? await _sessionDao.getTombstonedSessionIds(pluginId: plugin.id)
        : const <String>{};
    if (tombstones.contains(backendSessionId)) {
      throw PluginOperationException.notFound(
        operation: operation.name,
        message: "session $backendSessionId was deleted",
      );
    }
    final List<({String id, String sessionID, String? displaySessionId})> pendingInteractions;
    try {
      pendingInteractions = await readPending();
    } on Object catch (error, stackTrace) {
      // The tombstone check depends on this read; the target lookup alone
      // does not, so answer on the named session as before.
      if (plugin is BridgeDerivedProjectsPluginApi) rethrow;
      Log.w("[pending] failed to read pending interactions for $interactionId", error, stackTrace);
      return backendSessionId;
    }
    for (final pending in pendingInteractions) {
      if (pending.id != interactionId) continue;
      if (tombstones.contains(pending.sessionID)) {
        throw PluginOperationException.notFound(
          operation: operation.name,
          message: "session ${pending.sessionID} was deleted",
        );
      }
      if (pending.displaySessionId case final displaySessionId? when tombstones.contains(displaySessionId)) {
        throw PluginOperationException.notFound(
          operation: operation.name,
          message: "display session $displaySessionId was deleted",
        );
      }
      if (pending.sessionID == backendSessionId) return backendSessionId;
      // Only an owner that was never bound shows under the root; a bound
      // owner shows on its own session, which is the one to name.
      final bound = await _sessionDao.getSessionsByBackendIds(
        pluginId: plugin.id,
        backendSessionIds: [pending.sessionID],
      );
      return bound.isEmpty ? pending.sessionID : backendSessionId;
    }
    return backendSessionId;
  }

  Future<List<PendingQuestion>> mapQuestions({
    required String pluginId,
    required List<PluginPendingQuestion> questions,
  }) => _mapShown(
    pluginId: pluginId,
    kind: "question",
    interactions: questions,
    sessionsOf: (question) =>
        (id: question.id, sessionID: question.sessionID, displaySessionId: question.displaySessionId),
    toShared: (question, {required sessionId, required displaySessionId}) =>
        question.toSharedPendingQuestion(sessionId: sessionId, displaySessionId: displaySessionId),
  );

  Future<List<PendingExternalAction>> mapExternalActions({
    required String pluginId,
    required List<PluginPendingExternalAction> actions,
  }) => _mapShown(
    pluginId: pluginId,
    kind: "external action",
    interactions: actions,
    sessionsOf: (action) => (id: action.id, sessionID: action.sessionID, displaySessionId: action.displaySessionId),
    toShared: (action, {required sessionId, required displaySessionId}) =>
        action.toShared(sessionId: sessionId, displaySessionId: displaySessionId),
  );

  Future<List<PendingForm>> mapForms({required String pluginId, required List<PluginPendingForm> forms}) => _mapShown(
    pluginId: pluginId,
    kind: "form",
    interactions: forms,
    sessionsOf: (form) => (id: form.id, sessionID: form.sessionID, displaySessionId: form.displaySessionId),
    toShared: (form, {required sessionId, required displaySessionId}) =>
        form.toShared(sessionId: sessionId, displaySessionId: displaySessionId),
  );

  Future<List<PendingPermission>> mapPermissions({
    required String pluginId,
    required List<PluginPendingPermission> permissions,
  }) => _mapShown(
    pluginId: pluginId,
    kind: "permission",
    interactions: permissions,
    sessionsOf: (permission) =>
        (id: permission.id, sessionID: permission.sessionID, displaySessionId: permission.displaySessionId),
    toShared: (permission, {required sessionId, required displaySessionId}) =>
        permission.toSharedPendingPermission(sessionId: sessionId, displaySessionId: displaySessionId),
  );

  /// Maps the [interactions] a plugin holds to the ones to show, with bridge
  /// session IDs. An interaction of an archived session is hidden. One whose
  /// own session was never bound shows under its bound display root, since it
  /// still blocks a turn; one with neither bound is hidden and logged.
  Future<List<R>> _mapShown<T, R>({
    required String pluginId,
    required String kind,
    required List<T> interactions,
    required ({String id, String sessionID, String? displaySessionId}) Function(T interaction) sessionsOf,
    required R Function(T interaction, {required String sessionId, required String? displaySessionId}) toShared,
  }) async {
    final sessions = [for (final interaction in interactions) sessionsOf(interaction)];
    final bindings = await _bindings(
      pluginId: pluginId,
      interactions: [
        for (final session in sessions) (sessionID: session.sessionID, displaySessionId: session.displaySessionId),
      ],
    );
    final shown = <R>[];
    for (final (index, interaction) in interactions.indexed) {
      final (:id, :sessionID, :displaySessionId) = sessions[index];
      final session = _sessionBinding(bindings: bindings, sessionID: sessionID, displaySessionId: displaySessionId);
      final display = _displayBinding(bindings: bindings, displaySessionId: displaySessionId);
      if (session == null || display == null) {
        Log.w("[pending] hiding $kind $id of plugin $pluginId: session $sessionID / display $displaySessionId unbound");
        continue;
      }
      if (session.archivedAt != null) continue;
      shown.add(toShared(interaction, sessionId: session.sessionId, displaySessionId: display.sessionId));
    }
    return shown;
  }

  Future<Map<String, SessionDto>> _bindings({
    required String pluginId,
    required Iterable<({String sessionID, String? displaySessionId})> interactions,
  }) {
    final backendSessionIds = <String>{
      for (final interaction in interactions) ...{
        interaction.sessionID,
        ?interaction.displaySessionId,
      },
    };
    return _sessionDao.getSessionsByBackendIds(
      pluginId: pluginId,
      backendSessionIds: backendSessionIds.toList(growable: false),
    );
  }

  /// The session an interaction is shown under: its own, or its display
  /// root's when a sub-agent's child session was never bound.
  SessionDto? _sessionBinding({
    required Map<String, SessionDto> bindings,
    required String sessionID,
    required String? displaySessionId,
  }) =>
      bindings[sessionID] ??
      switch (displaySessionId) {
        final displayId? => bindings[displayId],
        null => null,
      };

  /// Resolves an interaction's optional display session to its bound session
  /// ID. Returns `null` when the display session has no binding, so the caller
  /// drops the interaction; an absent display session resolves to no ID.
  ({String? sessionId})? _displayBinding({
    required Map<String, SessionDto> bindings,
    required String? displaySessionId,
  }) {
    if (displaySessionId == null) return (sessionId: null);
    final session = bindings[displaySessionId];
    if (session == null) return null;
    return (sessionId: session.sessionId);
  }
}
