import "dart:async";

import "package:sesori_shared/sesori_shared.dart";

import "../../cubits/session_detail/session_detail_cubit.dart";
import "../../cubits/session_detail/session_detail_state.dart";
import "../../services/sesori_funnel_analytics_service.dart";

/// Shows [SesoriFunnelAnalyticsService] every transcript a session page
/// holds, so it sees Sesori's first reply in its chat whether it arrives live
/// or with a load after the app was away.
class SesoriChatFunnelListener({
  required final SessionDetailCubit _sessionDetailCubit,
  required final SesoriFunnelAnalyticsService _funnelService,
}) {
  late final StreamSubscription<SessionDetailState> _subscription;

  this {
    _observe(state: _sessionDetailCubit.state);
    _subscription = _sessionDetailCubit.stream.listen((state) => _observe(state: state));
  }

  void _observe({required SessionDetailState state}) {
    if (state case SessionDetailLoaded(
      :final session,
      :final messages,
      :final sessionStatus,
      :final isSessionStatusKnown,
    )) {
      _funnelService.observeTranscript(
        sessionId: session.id,
        messages: messages,
        // A failed status read leaves an idle default that may hide a turn
        // still running.
        isIdle: isSessionStatusKnown && sessionStatus is SessionStatusIdle,
      );
    }
  }

  Future<void> dispose() => _subscription.cancel();
}
