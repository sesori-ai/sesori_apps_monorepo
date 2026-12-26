import "dart:async";

import "package:bloc/bloc.dart";
import "package:meta/meta.dart";

import "../../logging/logging.dart";
import "../../services/notification_registration_service.dart";

enum NotificationAskState() {
  /// Not time to ask, or nothing to ask.
  waiting,

  /// The home shows why, then calls [NotificationAskCubit.ask].
  asking,
}

/// Decides when the phone's home asks for the OS notification permission: once,
/// after Sesori's chat has been in front for [delay].
class NotificationAskCubit({
  required final NotificationRegistrationService _service,

  /// Longer than the chat's opening keeps its composer hidden, so the question
  /// never covers Sesori's greeting arriving.
  @visibleForTesting final Duration delay = const Duration(seconds: 8),
}) extends Cubit<NotificationAskState> {
  Timer? _timer;
  bool _chatInFront = false;

  this : super(NotificationAskState.waiting);

  /// Whether the home shows Sesori's chat with nothing over it. The wait starts
  /// over each time it comes back in front.
  void setChatInFront({required bool isInFront}) {
    if (isInFront == _chatInFront) return;
    _chatInFront = isInFront;
    _timer?.cancel();
    if (isInFront && state == NotificationAskState.waiting) {
      _timer = Timer(delay, () => unawaited(_askIfDue()));
    }
  }

  Future<void> _askIfDue() async {
    final due = await _service.shouldAskPermission();
    if (due && _chatInFront && !isClosed) emit(NotificationAskState.asking);
  }

  /// Shows the OS prompt.
  Future<void> ask() async {
    try {
      await _service.askPermission();
    } catch (error, stackTrace) {
      loge("Failed to ask for the OS notification permission", error, stackTrace);
    }
  }

  @override
  Future<void> close() async {
    _timer?.cancel();
    await super.close();
  }
}
