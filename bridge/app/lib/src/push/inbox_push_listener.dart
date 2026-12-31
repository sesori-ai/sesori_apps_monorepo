import "dart:async";

import "package:sesori_shared/sesori_shared.dart";

import "push_dispatcher.dart";
import "push_notification_content_builder.dart";

/// Why a question page or To-do pushes.
enum InboxPushKind() {
  /// Sesori filed it.
  filed,

  /// Its snooze ended: the reminder the user asked for.
  reminder,
}

/// A question page or To-do to push, as the push subsystem sees it.
typedef InboxPushItem = ({
  InboxPushKind kind,
  String profileName,
  InboxPushTarget item,
  DateTime? announcedAt,
  String title,
  SesoriInboxPriority priority,
});

/// Pushes every question page and To-do Sesori files, and every one whose
/// snooze ends, naming its profile. The auth server filters each push by the
/// device's priority threshold; a reminder goes out as urgent, so it reaches
/// every device whose threshold is not Off.
class InboxPushListener({
  required final Stream<InboxPushItem> _source,
  required final PushNotificationContentBuilder _contentBuilder,
  required final PushDispatcher _dispatcher,
}) {
  StreamSubscription<InboxPushItem>? _subscription;

  void start() {
    _subscription ??= _source.listen((item) {
      final (:title, :body) = switch (item.kind) {
        InboxPushKind.filed => _contentBuilder.inboxItem(
          profileName: item.profileName,
          itemTitle: item.title,
          priority: item.priority,
        ),
        InboxPushKind.reminder => _contentBuilder.inboxReminder(profileName: item.profileName, itemTitle: item.title),
      };
      // The user asked for the reminder, so it passes every threshold but Off.
      final priority = switch (item.kind) {
        InboxPushKind.filed => item.priority,
        InboxPushKind.reminder => SesoriInboxPriority.urgent,
      };
      _dispatcher.dispatchInboxItem(
        item: item.item,
        announcedAt: item.announcedAt,
        priority: priority,
        title: title,
        body: body,
      );
    });
  }

  Future<void> dispose() async {
    await _subscription?.cancel();
    _subscription = null;
  }
}
