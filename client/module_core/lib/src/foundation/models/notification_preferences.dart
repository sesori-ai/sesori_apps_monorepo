import "package:freezed_annotation/freezed_annotation.dart";
import "package:sesori_shared/sesori_shared.dart";

import "notification_inbox_threshold.dart";

part "notification_preferences.freezed.dart";

/// This device's notification settings: one switch per category that has one,
/// plus the priority threshold for question pages and To-dos.
@Freezed()
sealed class NotificationPreferences with _$NotificationPreferences {
  const factory({
    required Map<NotificationCategory, bool> toggles,
    required NotificationInboxThreshold inboxThreshold,
  }) = _NotificationPreferences;
}
