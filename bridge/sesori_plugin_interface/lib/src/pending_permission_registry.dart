import "dart:async";

import "package:meta/meta.dart";

import "bridge_sse_event.dart";
import "log.dart";
import "models/plugin_pending_permission.dart";
import "models/plugin_pending_question.dart";
import "plugin_permission_reply.dart";

enum PendingCancellationReason() {
  sessionCancelled,
  disposed,
}

enum PendingQuestionReplyOutcome() {
  replied,
  rejected,
}

typedef PendingPermissionResolver<TPayload extends Object> = void Function({
  required TPayload payload,
  required PluginPermissionReply reply,
});
typedef PendingQuestionResolver<TPayload extends Object> = FutureOr<PendingQuestionReplyOutcome> Function({
  required TPayload payload,
  required List<List<String>> answers,
});
typedef PendingQuestionRejecter<TPayload extends Object> = FutureOr<void> Function({required TPayload payload});
typedef PendingInputCanceller<TPayload extends Object> = void Function({
  required TPayload payload,
  required PendingCancellationReason reason,
});

/// Shared pending-input state and lifecycle for bridge plugin implementations.
///
/// Backend request parsing and response payloads belong in subclasses. This
/// registry stores their opaque payloads alongside the exact contract snapshots
/// surfaced to clients.
abstract class PendingPermissionRegistry<TRequest, TPayload extends Object>({
  required void Function(BridgeSseEvent event) emit,
  required String logContext,
  required PendingPermissionResolver<TPayload> resolvePermission,
  required PendingQuestionResolver<TPayload> resolveQuestion,
  required PendingQuestionRejecter<TPayload> rejectQuestion,
  required PendingInputCanceller<TPayload> cancelPending,
  required String Function()? idGenerator,
}) {
  final void Function(BridgeSseEvent event) _emit = emit;
  final String _logContext = logContext;
  final String Function()? _injectedIdGenerator = idGenerator;
  final PendingPermissionResolver<TPayload> _resolvePermission = resolvePermission;
  final PendingQuestionResolver<TPayload> _resolveQuestion = resolveQuestion;
  final PendingQuestionRejecter<TPayload> _rejectQuestion = rejectQuestion;
  final PendingInputCanceller<TPayload> _cancelPending = cancelPending;

  StreamSubscription<TRequest>? _subscription;
  final Map<String, _PendingEntry<TPayload>> _pending = {};
  final Set<_PendingQuestionEntry<TPayload>> _questionSubmissions = {};
  int _sequence = 0;

  @protected
  void handleRequest(TRequest request);

  @protected
  void emitEvent({required BridgeSseEvent event}) => _emit(event);

  @protected
  String registerPendingPermission({
    required TPayload payload,
    required String sessionId,
    required String? displaySessionId,
    required String tool,
    required String description,
    required bool allowAlways,
  }) {
    final id = _generateId();
    final snapshot = PluginPendingPermission(
      id: id,
      sessionID: sessionId,
      displaySessionId: displaySessionId,
      tool: tool,
      description: description,
      allowAlways: allowAlways,
    );
    _pending[id] = _PendingPermissionEntry(payload: payload, snapshot: snapshot);
    _emit(
      BridgeSsePermissionAsked(
        requestID: id,
        sessionID: sessionId,
        displaySessionId: displaySessionId,
        tool: tool,
        description: description,
        allowAlways: allowAlways,
      ),
    );
    return id;
  }

  @protected
  String registerPendingQuestion({
    required PluginQuestionInteractionKind interactionKind,
    required TPayload payload,
    required String sessionId,
    required String? displaySessionId,
    required List<PluginQuestionInfo> questions,
  }) {
    final id = _generateId();
    final snapshot = PluginPendingQuestion(
      interactionKind: interactionKind,
      id: id,
      sessionID: sessionId,
      displaySessionId: displaySessionId,
      questions: questions,
    );
    _pending[id] = _PendingQuestionEntry(payload: payload, snapshot: snapshot);
    _emit(
      BridgeSseQuestionAsked(
        interactionKind: interactionKind,
        id: id,
        sessionID: sessionId,
        displaySessionId: displaySessionId,
        questions: questions,
      ),
    );
    return id;
  }

  @protected
  TPayload? pendingQuestionPayload({required String requestId}) => switch (_pending[requestId]) {
    _PendingQuestionEntry<TPayload>(:final payload) => payload,
    _PendingPermissionEntry<TPayload>() || null => null,
  };

  /// The payload of the pending permission [requestId], for subclasses.
  @protected
  TPayload? pendingPermissionPayload({required String requestId}) => switch (_pending[requestId]) {
    _PendingPermissionEntry<TPayload>(:final payload) => payload,
    _PendingQuestionEntry<TPayload>() || null => null,
  };

  /// Typed native replies retire the same entry as legacy question replies.
  @protected
  bool settlePendingQuestion({required String requestId, required PendingQuestionReplyOutcome outcome}) {
    final entry = _pending[requestId];
    if (entry is! _PendingQuestionEntry<TPayload>) return false;
    _pending.remove(requestId);
    final snapshot = entry.snapshot;
    _emit(
      switch (outcome) {
        PendingQuestionReplyOutcome.replied => BridgeSseQuestionReplied(
          requestID: requestId,
          sessionID: snapshot.sessionID,
          displaySessionId: snapshot.displaySessionId,
        ),
        PendingQuestionReplyOutcome.rejected => BridgeSseQuestionRejected(
          requestID: requestId,
          sessionID: snapshot.sessionID,
          displaySessionId: snapshot.displaySessionId,
        ),
      },
    );
    return true;
  }

  StreamSubscription<TRequest> attach({required Stream<TRequest> stream}) {
    final subscription = stream.listen(handleRequest);
    _subscription = subscription;
    return subscription;
  }

  Future<void> dispose() async {
    try {
      await _subscription?.cancel();
    } on Object catch (error, stack) {
      Log.w("$_logContext failed to cancel pending-input subscription", error, stack);
    }
    _subscription = null;
    final remaining = List<_PendingEntry<TPayload>>.from(_pending.values);
    _pending.clear();
    for (final entry in remaining) {
      _settleCancelled(entry: entry, reason: PendingCancellationReason.disposed);
    }
  }

  List<PluginPendingQuestion> pendingForSession({required String sessionId}) => [
    for (final entry in _pending.values)
      if (entry case _PendingQuestionEntry<TPayload>(:final snapshot) when snapshot.sessionID == sessionId) snapshot,
  ];

  List<PluginPendingPermission> pendingPermissionsForSession({required String sessionId}) => [
    for (final entry in _pending.values)
      if (entry case _PendingPermissionEntry<TPayload>(:final snapshot) when snapshot.sessionID == sessionId) snapshot,
  ];

  bool hasPendingInput({required String sessionId}) => _pending.values.any((entry) => entry.sessionId == sessionId);

  bool get hasAnyPendingInput => _pending.isNotEmpty;

  Set<String> get pendingSessionIds => Set<String>.unmodifiable(_pending.values.map((entry) => entry.sessionId));

  void cancelForSession({required String sessionId}) {
    final entries = _pending.values.where((entry) => entry.sessionId == sessionId).toList(growable: false);
    for (final entry in entries) {
      _pending.remove(entry.id);
      _settleCancelled(entry: entry, reason: PendingCancellationReason.sessionCancelled);
    }
  }

  /// Retires entries the backend withdrew itself, such as a request answered
  /// in another client or abandoned by an interrupted turn. The backend no
  /// longer waits for an answer, so none is sent; clients get the same event as
  /// a cancellation. Returns the retired request ids.
  @protected
  List<String> withdrawWhere({required bool Function(TPayload payload) matches}) =>
      _withdraw(entries: _pending.values.where((entry) => matches(entry.payload)));

  /// Retires every entry of [sessionId] the backend can no longer be waiting
  /// on, such as when that session's turn has ended, without answering it.
  void withdrawForSession({required String sessionId}) =>
      _withdraw(entries: _pending.values.where((entry) => entry.sessionId == sessionId));

  List<String> _withdraw({required Iterable<_PendingEntry<TPayload>> entries}) {
    final withdrawn = entries.toList(growable: false);
    for (final entry in withdrawn) {
      _pending.remove(entry.id);
      _emit(entry.cancellationEvent);
    }
    return [for (final entry in withdrawn) entry.id];
  }

  bool replyPermission({required String requestId, required PluginPermissionReply reply}) {
    // Peek before removing: a question id routed here must stay pending so the
    // agent still gets an answer instead of blocking on a destroyed entry.
    final entry = _pending[requestId];
    if (entry is! _PendingPermissionEntry<TPayload>) return false;
    _pending.remove(requestId);
    _resolvePermission(payload: entry.payload, reply: reply);
    final snapshot = entry.snapshot;
    _emit(
      BridgeSsePermissionReplied(
        requestID: requestId,
        sessionID: snapshot.sessionID,
        displaySessionId: snapshot.displaySessionId,
        reply: reply.name,
      ),
    );
    return true;
  }

  Future<bool> replyQuestion({required String requestId, required List<List<String>> answers}) async {
    final entry = _pending[requestId];
    if (entry is! _PendingQuestionEntry<TPayload>) return false;
    // Phone and desktop can submit the same card before backend acceptance.
    if (!_questionSubmissions.add(entry)) return false;
    try {
      // An asynchronous backend must accept the answer before the card retires.
      // A failed submission leaves it pending so the user can retry.
      final resolution = _resolveQuestion(payload: entry.payload, answers: answers);
      final outcome = resolution is Future<PendingQuestionReplyOutcome> ? await resolution : resolution;
      if (!identical(_pending[requestId], entry)) return false;
      return settlePendingQuestion(requestId: requestId, outcome: outcome);
    } finally {
      _questionSubmissions.remove(entry);
    }
  }

  Future<bool> rejectQuestion({required String requestId}) async {
    final entry = _pending[requestId];
    if (entry is! _PendingQuestionEntry<TPayload>) return false;
    if (!_questionSubmissions.add(entry)) return false;
    try {
      final resolution = _rejectQuestion(payload: entry.payload);
      if (resolution is Future<void>) await resolution;
      if (!identical(_pending[requestId], entry)) return false;
      return settlePendingQuestion(requestId: requestId, outcome: PendingQuestionReplyOutcome.rejected);
    } finally {
      _questionSubmissions.remove(entry);
    }
  }

  String _generateId() {
    final injected = _injectedIdGenerator;
    if (injected != null) return injected();
    _sequence++;
    return "br-$_sequence";
  }

  void _settleCancelled({
    required _PendingEntry<TPayload> entry,
    required PendingCancellationReason reason,
  }) {
    try {
      _cancelPending(payload: entry.payload, reason: reason);
    } on Object catch (error, stack) {
      Log.w("$_logContext failed to resolve cancelled pending input", error, stack);
    }
    try {
      _emit(entry.cancellationEvent);
    } on Object catch (error, stack) {
      Log.w("$_logContext failed to emit cancelled pending-input event", error, stack);
    }
  }
}

sealed class const _PendingEntry<TPayload extends Object>() {
  TPayload get payload;
  String get id;
  String get sessionId;
  BridgeSseEvent get cancellationEvent;
}

class const _PendingPermissionEntry<TPayload extends Object>({
  @override required final TPayload payload,
  required final PluginPendingPermission snapshot,
}) extends _PendingEntry<TPayload> {
  @override
  String get id => snapshot.id;

  @override
  String get sessionId => snapshot.sessionID;

  @override
  BridgeSseEvent get cancellationEvent => BridgeSsePermissionReplied(
    requestID: snapshot.id,
    sessionID: snapshot.sessionID,
    displaySessionId: snapshot.displaySessionId,
    reply: PluginPermissionReply.reject.name,
  );
}

class const _PendingQuestionEntry<TPayload extends Object>({
  @override required final TPayload payload,
  required final PluginPendingQuestion snapshot,
}) extends _PendingEntry<TPayload> {
  @override
  String get id => snapshot.id;

  @override
  String get sessionId => snapshot.sessionID;

  @override
  BridgeSseEvent get cancellationEvent => BridgeSseQuestionRejected(
    requestID: snapshot.id,
    sessionID: snapshot.sessionID,
    displaySessionId: snapshot.displaySessionId,
  );
}
