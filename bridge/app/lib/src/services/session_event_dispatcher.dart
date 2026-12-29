import "dart:async";

import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show KeyedParallelLock;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "../repositories/models/normalized_bridge_event.dart";
import "../repositories/session_repository.dart";
import "session_event_service.dart";

typedef NormalizedSourcedBridgeEvent = ({
  String pluginId,
  int? generation,
  NormalizedBridgeEvent event,
  bool allowDuringStop,
  Completer<void>? terminalHandoffConsumed,
});

/// Events the bridge raises itself, already in Sesori ids, in delivery order.
typedef LocalSessionEvent = ({String pluginId, List<BridgeSseEvent> events});
typedef _DispatchEvent = ({
  int? generation,
  BridgeSseEvent event,
  bool allowDuringStop,
  Completer<void>? terminalHandoffConsumed,
});

class SessionEventDispatcher({required final SessionEventService _sessionEventService}) {
  final StreamController<NormalizedSourcedBridgeEvent> _eventsController =
      StreamController<NormalizedSourcedBridgeEvent>.broadcast();
  final KeyedParallelLock<String> _dispatchLock = KeyedParallelLock<String>();
  bool _shuttingDown = false;
  bool _disposed = false;

  Stream<NormalizedSourcedBridgeEvent> get events => _eventsController.stream;

  SourcedBridgeEvent capturePluginEvent({
    required String pluginId,
    required int generation,
    required BridgeSseEvent event,
  }) {
    return _sessionEventService.captureSource(
      pluginId: pluginId,
      generation: generation,
      event: event,
    );
  }

  Future<void> dispatchPluginEvent({
    required SourcedBridgeEvent source,
    required bool allowDuringStop,
    required Completer<void>? terminalHandoffConsumed,
  }) {
    if (_shuttingDown && !_isMessageContent(event: source.event)) return Future.value();
    return _dispatch(
      pluginId: source.pluginId,
      operation: () async {
        final events = await _sessionEventService.normalize(
          source: source,
          allowDuringStop: allowDuringStop,
        );
        return [
          for (var index = 0; index < events.length; index++)
            (
              generation: source.generation,
              event: events[index],
              allowDuringStop: allowDuringStop,
              terminalHandoffConsumed: index == events.length - 1 ? terminalHandoffConsumed : null,
            ),
        ];
      },
    );
  }

  Future<void> dispatchBindingsCommitted({required SessionBindingsCommitted commit}) {
    return _dispatch(
      pluginId: commit.pluginId,
      operation: () async => [
        for (final output in await _sessionEventService.handleBindingsCommitted(commit: commit))
          (
            generation: output.generation,
            event: output.event,
            allowDuringStop: false,
            terminalHandoffConsumed: null,
          ),
      ],
    );
  }

  Future<void> dispatchLocalEvent({required LocalSessionEvent source}) {
    return _dispatch(
      pluginId: source.pluginId,
      operation: () async => [
        for (final event in source.events)
          (
            generation: null,
            event: event,
            allowDuringStop: false,
            terminalHandoffConsumed: null,
          ),
      ],
    );
  }

  // ignore: no_slop_linter/prefer_required_named_parameters, listeners pass this as the Stream.listen onError callback
  void addSourceError(Object error, StackTrace stackTrace) {
    if (!_eventsController.isClosed) _eventsController.addError(error, stackTrace);
  }

  /// Drops every plugin event but messages and their parts from now on. The
  /// idles an interrupted turn also ends with must not act on a stopping
  /// bridge, and its error rows ("This operation was aborted") tell the user
  /// nothing.
  void beginShutdown() => _shuttingDown = true;

  bool _isMessageContent({required BridgeSseEvent event}) =>
      (event is BridgeSseMessageUpdated && event.info is! PluginMessageError) ||
      event is BridgeSseMessageRemoved ||
      event is BridgeSseMessagePartUpdated ||
      event is BridgeSseMessagePartRemoved;

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await _dispatchLock.idle;
    await _eventsController.close();
  }

  /// Completes once every event [pluginId] raised before this call went to
  /// [events]' listeners, or was dropped.
  Future<void> settled({required String pluginId}) async {
    // One still on its way here, then those waiting to be normalized, then
    // one just added to the stream.
    await Future<void>.delayed(Duration.zero);
    await _dispatchLock.idleFor(key: pluginId);
    await Future<void>.delayed(Duration.zero);
  }

  Future<void> _dispatch({
    required String pluginId,
    required Future<List<_DispatchEvent>> Function() operation,
  }) {
    // Late events after a shutdown are dropped: callers fire and forget them.
    if (_disposed) return Future.value();
    return _dispatchLock.use(
      key: pluginId,
      operation: () async {
        try {
          final events = await operation();
          for (final output in events) {
            final generation = output.generation;
            final event = output.event;
            if (await _sessionEventService.canPublish(event: event)) {
              if (generation != null &&
                  !_sessionEventService.isCurrentEvent(
                    pluginId: pluginId,
                    generation: generation,
                    allowDuringStop: output.allowDuringStop,
                  )) {
                continue;
              }
              _eventsController.add((
                pluginId: pluginId,
                generation: generation,
                event: _sessionEventService.toNormalized(event: event),
                allowDuringStop: output.allowDuringStop,
                terminalHandoffConsumed: output.terminalHandoffConsumed,
              ));
            }
          }
        } on Object catch (error, stackTrace) {
          addSourceError(error, stackTrace);
        }
      },
    );
  }
}
