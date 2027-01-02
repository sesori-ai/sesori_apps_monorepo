import "dart:async";

import "package:sesori_shared/sesori_shared.dart";

import "push_dispatcher.dart";
import "push_notification_content_builder.dart";

/// A question page or To-do to push, as the push subsystem sees it.
typedef InboxPushItem = ({
  String profileName,
  InboxPushTarget item,
  DateTime? announcedAt,
  String title,
  SesoriInboxPriority priority,
});

/// Pushes every question page and To-do Sesori files or gives back, naming its
/// profile. The auth server filters each push by the device's priority
/// threshold.
class InboxPushListener({
  required final Stream<InboxPushItem> _source,
  required final PushNotificationContentBuilder _contentBuilder,
  required final PushDispatcher _dispatcher,
}) {
  StreamSubscription<InboxPushItem>? _subscription;

  void start() {
    _subscription ??= _source.listen((item) {
      final (:title, :body) = _contentBuilder.inboxItem(
        profileName: item.profileName,
        itemTitle: item.title,
        priority: item.priority,
      );
      _dispatcher.dispatchInboxItem(
        item: item.item,
        announcedAt: item.announcedAt,
        priority: item.priority,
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
