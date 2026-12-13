import "dart:async";

import "package:bloc/bloc.dart";

import "../../foundation/models/notification_permission.dart";
import "../../logging/logging.dart";
import "../../platform/lifecycle_source.dart";
import "../../services/notification_registration_service.dart";

/// The OS notification permission, read when the screen opens and on every
/// resume, so the settings screen can offer the way back when it is off.
class NotificationPermissionCubit({
  required final NotificationRegistrationService _service,
  required LifecycleSource lifecycleSource,
}) extends Cubit<NotificationPermission> {
  late final StreamSubscription<LifecycleState> _lifecycleSubscription;

  this : super(NotificationPermission.unknown) {
    // The lifecycle stream replays its current state, so this also reads once
    // when the screen opens.
    _lifecycleSubscription = lifecycleSource.lifecycleStateStream
        .where((state) => state == LifecycleState.resumed)
        .listen((_) => unawaited(_read()));
  }

  Future<void> _read() async {
    final permission = await _service.notificationPermission();
    if (!isClosed) emit(permission);
  }

  Future<void> openSettings() async {
    try {
      await _service.openNotificationSettings();
    } catch (error, stackTrace) {
      loge("Failed to open the OS notification settings", error, stackTrace);
    }
  }

  @override
  Future<void> close() async {
    await _lifecycleSubscription.cancel();
    return await super.close();
  }
}
