import "dart:async";

import "push_dispatcher.dart";
import "push_notification_content_builder.dart";

/// An urgent question page or To-do, as the push subsystem sees it.
typedef InboxUrgentPushItem = ({String profileName, String itemId, String title});

/// Pushes each urgent question page and To-do Sesori files, naming its
/// profile.
class InboxPushListener({
  required final Stream<InboxUrgentPushItem> _source,
  required final PushNotificationContentBuilder _contentBuilder,
  required final PushDispatcher _dispatcher,
}) {
  StreamSubscription<InboxUrgentPushItem>? _subscription;

  void start() {
    _subscription ??= _source.listen((item) {
      final (:title, :body) = _contentBuilder.inboxUrgent(profileName: item.profileName, itemTitle: item.title);
      _dispatcher.dispatchInboxUrgent(itemId: item.itemId, title: title, body: body);
    });
  }

  Future<void> dispose() async {
    await _subscription?.cancel();
    _subscription = null;
  }
}
