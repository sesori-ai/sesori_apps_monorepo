import "dart:async";

import "../repositories/chat_history_repository.dart";
import "../services/chat_search_service.dart";

/// Tells the chat search which stored messages were written.
class ChatSearchListener({
  required final Stream<StoredMessagesWritten> _source,
  required final ChatSearchService _chatSearchService,
}) {
  StreamSubscription<StoredMessagesWritten>? _subscription;

  void start() {
    _subscription ??= _source.listen((written) => _chatSearchService.observeWritten(written: written));
  }

  Future<void> dispose() async => await _subscription?.cancel();
}
