import "dart:async";
import "dart:math";

import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart"
    show SessionNoticePage, SessionNoticeSideChatMerge;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;

import "../repositories/kept_notice_repository.dart";
import "../repositories/models/kept_notice.dart";
import "../repositories/models/session_notice.dart";
import "session_notice_service.dart";

/// Sends notices that must reach their agent and are kept nowhere else, such
/// as the answer to a page. Each is stored until it was sent: one its harness
/// can't take now, because it is signed out, turned off or stopping, goes out
/// once that harness is ready, after a bridge restart too
/// (`SesoriDeliveryListener`).
///
/// A bridge that dies right after a send sends that notice again.
class KeptNoticeService({
  required final SessionNoticeService _notices,
  required final KeptNoticeRepository _kept,
}) {
  /// The deliveries under way, per session and timing. A delivery is bound to
  /// no notice: right before its send it takes the oldest one nobody has, so
  /// a refused notice still goes before the ones after it.
  final Map<_Line, Set<_Delivery>> _deliveries = {};

  /// The notices sent on this start, so one whose delete failed is not sent
  /// again and again.
  final Set<String> _sent = {};

  /// Stores [notice] and starts sending it into [sessionId]. Completes once it
  /// is stored. [secretId] names the secret it can tell something about:
  /// [removeOfSecret] takes the notice too. Never throws.
  Future<void> deliver({
    required String sessionId,
    required SessionNoticeTiming timing,
    required KeptNoticeKind kind,
    required SessionNotice notice,
    required String? secretId,
  }) async {
    final reference = notice.reference;
    final kept = KeptNotice(
      afterTurn: timing == SessionNoticeTiming.afterTurn,
      summary: notice.summary,
      guidance: notice.guidance,
      detail: notice.detail,
      pageRequestId: reference is SessionNoticePage ? reference.requestId : null,
      mergedExchangeCount: reference is SessionNoticeSideChatMerge ? reference.exchangeCount : null,
      secretId: secretId,
    );
    if (await _kept.add(sessionId: sessionId, kind: kind, notice: kept)) return await _resume(sessionId: sessionId);
    // Not stored, it still goes out when its harness can take it now.
    unawaited(_notices.deliver(sessionId: sessionId, timing: timing, build: () => notice, onSent: null));
  }

  /// Sends what is stored and not under way. Never throws.
  Future<void> resumePending() async {
    try {
      for (final sessionId in await _kept.sessionIds()) {
        await _resume(sessionId: sessionId);
      }
    } on Object catch (error) {
      Log.w("Could not read the kept notices: ${error.runtimeType}");
    }
  }

  /// Forgets what waits for [sessionId], whose agent is retired.
  Future<void> removeOfSession({required String sessionId}) => _kept.removeOfSession(sessionId: sessionId);

  /// Forgets what waits and can tell something about the secret [secretId],
  /// which is gone. Never throws.
  Future<void> removeOfSecret({required String secretId}) async {
    try {
      await _kept.removeOfSecret(secretId: secretId);
    } on Object catch (error) {
      Log.w("Could not delete the kept notices of secret $secretId: ${error.runtimeType}");
    }
  }

  Future<void> _resume({required String sessionId}) async {
    try {
      final kept = await _kept.ofSession(sessionId: sessionId);
      for (final timing in SessionNoticeTiming.values) {
        final line = (sessionId: sessionId, timing: timing);
        final missing = _ofLine(kept: kept, line: line).length - (_deliveries[line]?.length ?? 0);
        for (var index = 0; index < max(0, missing); index++) {
          unawaited(_send(line: line));
        }
      }
    } on Object catch (error) {
      Log.w("Could not read the kept notices of session $sessionId: ${error.runtimeType}");
    }
  }

  Iterable<({String key, KeptNotice notice})> _ofLine({
    required List<({String key, KeptNotice notice})> kept,
    required _Line line,
  }) => kept.where(
    (entry) => !_sent.contains(entry.key) && entry.notice.afterTurn == (line.timing == SessionNoticeTiming.afterTurn),
  );

  static SessionNotice _toNotice({required KeptNotice kept}) => SessionNotice(
    summary: kept.summary,
    guidance: kept.guidance,
    reference: switch ((kept.pageRequestId, kept.mergedExchangeCount)) {
      (final requestId?, _) => SessionNoticePage(requestId: requestId),
      (_, final exchangeCount?) => SessionNoticeSideChatMerge(exchangeCount: exchangeCount),
      (null, null) => null,
    },
    detail: kept.detail,
  );

  Future<void> _send({required _Line line}) async {
    final (:sessionId, :timing) = line;
    final delivery = _Delivery();
    final deliveries = _deliveries.putIfAbsent(line, () => {})..add(delivery);
    final outcome = await _notices.deliver(
      sessionId: sessionId,
      timing: timing,
      build: () async {
        delivery.key = null;
        final waiting = _ofLine(
          kept: await _kept.ofSession(sessionId: sessionId),
          line: line,
        );
        final next = waiting.where((entry) => deliveries.every((other) => other.key != entry.key)).firstOrNull;
        delivery.key = next?.key;
        return next == null ? null : _toNotice(kept: next.notice);
      },
      onSent: () async {
        if (delivery.key case final key?) await _kept.remove(sessionId: sessionId, key: key);
      },
    );
    if (outcome == SessionNoticeOutcome.sent) _sent.addAll([?delivery.key]);
    deliveries.remove(delivery);
    if (deliveries.isEmpty) _deliveries.remove(line);
    switch (outcome) {
      // It may have taken the notice of a delivery that was refused.
      case SessionNoticeOutcome.sent:
        await _resume(sessionId: sessionId);
      // Archived, deleted or a retired agent's: nobody is left to tell.
      case SessionNoticeOutcome.skippedInactive:
        await _forget(sessionId: sessionId);
      case SessionNoticeOutcome.nothingToSend || SessionNoticeOutcome.dropped:
        break;
    }
  }

  Future<void> _forget({required String sessionId}) async {
    try {
      await _kept.removeOfSession(sessionId: sessionId);
    } on Object catch (error) {
      Log.w("Could not delete the kept notices of session $sessionId: ${error.runtimeType}");
    }
  }
}

typedef _Line = ({String sessionId, SessionNoticeTiming timing});

class _Delivery() {
  /// The notice it sends, once it took one.
  String? key;
}
