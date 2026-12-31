import "dart:async";

import "package:bloc/bloc.dart";
import "package:meta/meta.dart";

import "../../logging/logging.dart";
import "../../repositories/composer_draft_repository.dart";
import "../../repositories/session_repository.dart";
import "../../services/notification_registration_service.dart";
import "../../services/sesori_chat_service.dart";

enum NotificationAskState() {
  /// Not time to ask, or nothing to ask.
  waiting,

  /// The home shows why, then calls [NotificationAskCubit.ask].
  asking,
}

/// Decides when the phone's home asks for the OS notification permission: once,
/// right after the computer accepted a message the user sent in Sesori's chat.
class NotificationAskCubit({
  required final NotificationRegistrationService _service,
  required final ComposerDraftRepository _drafts,
  required SessionRepository sessionRepository,

  /// Lets the sent message settle, and shows whether the user writes on.
  @visibleForTesting final Duration pause = const Duration(seconds: 1),
}) extends Cubit<NotificationAskState> {
  late final StreamSubscription<AcceptedMessage> _acceptedMessages;
  Timer? _timer;
  final Map<SesoriChatHome, String> _sessionByHome = {};

  this : super(NotificationAskState.waiting) {
    _acceptedMessages = sessionRepository.acceptedMessages.listen(_onMessageAccepted);
  }

  /// The session of Sesori's chat while the home shows it with nothing over
  /// it, else null. Each home speaks for itself: one on its way out leaves what
  /// a newer one said.
  void setChatInFront({required SesoriChatHome home, required String? sessionId}) {
    sessionId == null ? _sessionByHome.remove(home) : _sessionByHome[home] = sessionId;
  }

  void _onMessageAccepted(AcceptedMessage message) {
    final sessionId = message.sessionId;
    if (state != NotificationAskState.waiting || !_canAskIn(sessionId: sessionId)) return;
    _timer?.cancel();
    _timer = Timer(pause, () => unawaited(_askIfDue(sessionId: sessionId)));
  }

  /// A chat that is covered, or where the user is writing again, waits for the
  /// next message.
  bool _canAskIn({required String sessionId}) =>
      _sessionByHome.containsValue(sessionId) && _drafts.readForSession(sessionId: sessionId).text.isEmpty;

  Future<void> _askIfDue({required String sessionId}) async {
    try {
      if (!_canAskIn(sessionId: sessionId) || !await _service.shouldAskPermission()) return;
      if (!isClosed && _canAskIn(sessionId: sessionId)) emit(NotificationAskState.asking);
    } catch (error, stackTrace) {
      loge("Failed to check whether to ask for the OS notification permission", error, stackTrace);
    }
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
    await _acceptedMessages.cancel();
    await super.close();
  }
}
