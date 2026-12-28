import "dart:async";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "../runtime/plugin_runtime.dart";
import "../services/session_event_dispatcher.dart";

class PluginEventListener({
  required final Stream<SourcedPluginRuntimeEvent> _source,
  required final SessionEventDispatcher _dispatcher,
}) {
  StreamSubscription<SourcedPluginRuntimeEvent>? _subscription;
  bool _onlyMessageContent = false;
  bool _disposed = false;

  void start() {
    if (_subscription != null || _disposed) return;
    _subscription = _source.listen(
      (event) {
        if (_onlyMessageContent && !_isMessageContent(event: event.event)) return;
        final source = _dispatcher.capturePluginEvent(
          pluginId: event.pluginId,
          generation: event.generation,
          event: event.event,
        );
        unawaited(
          _dispatcher.dispatchPluginEvent(
            source: source,
            allowDuringStop: event.allowDuringStop,
            terminalHandoffConsumed: event.terminalHandoffConsumed,
          ),
        );
      },
      onError: _dispatcher.addSourceError,
    );
  }

  /// Drops every event but messages and their parts from now on. The idles an
  /// interrupted turn also ends with must not act on a stopping bridge, and its
  /// error rows ("This operation was aborted") tell the user nothing.
  void passOnlyMessageContent() => _onlyMessageContent = true;

  bool _isMessageContent({required BridgeSseEvent event}) =>
      (event is BridgeSseMessageUpdated && event.info is! PluginMessageError) ||
      event is BridgeSseMessageRemoved ||
      event is BridgeSseMessagePartUpdated ||
      event is BridgeSseMessagePartRemoved;

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await _subscription?.cancel();
  }
}
