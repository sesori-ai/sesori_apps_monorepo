import "package:sesori_bridge/src/repositories/models/session_notice.dart";
import "package:sesori_bridge/src/services/session_notice_service.dart";

/// Delivers stored notices as [deliver] does.
mixin StoredAsPlainNotices implements SessionNoticeService {
  @override
  void retryFailed() {}

  @override
  Future<SessionNoticeOutcome> deliverStored({
    required String sessionId,
    required SessionNoticeTiming timing,
    required Future<SessionNotice?> Function() build,
    required Future<void> Function() onSent,
    required Future<void> Function() onNotTaken,
    required void Function() onUnclear,
  }) async {
    final outcome = await deliver(sessionId: sessionId, timing: timing, build: build, onSent: onSent);
    if (outcome == SessionNoticeOutcome.dropped) await onNotTaken();
    return outcome;
  }
}
