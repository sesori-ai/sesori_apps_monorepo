import "dart:async";

import "push_dispatcher.dart";

/// A question page or To-do the user dealt with, and when it was last
/// announced again, as the push subsystem sees it.
typedef InboxHandledItem = ({String itemId, DateTime? announcedAt});

/// Takes the last push about every question page and To-do back once the user
/// dealt with it.
class InboxHandledPushListener({
  required final Stream<InboxHandledItem> _source,
  required final PushDispatcher _dispatcher,
}) {
  StreamSubscription<InboxHandledItem>? _subscription;

  void start() {
    _subscription ??= _source.listen(
      (item) => _dispatcher.dispatchInboxItemHandled(itemId: item.itemId, announcedAt: item.announcedAt),
    );
  }

  Future<void> dispose() async {
    await _subscription?.cancel();
    _subscription = null;
  }
}
