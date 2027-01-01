import "dart:async";
import "dart:convert";
import "dart:math";

import "package:injectable/injectable.dart";
import "package:json_annotation/json_annotation.dart" show CheckedFromJsonException;
import "package:meta/meta.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../logging/logging.dart";
import "../../platform/lifecycle_source.dart";
import "../relay/bridge_key_lookup.dart";
import "../relay/relay_client.dart";
import "../relay/relay_config.dart";
import "../relay/relay_device_signer.dart";
import "../relay/relay_request_id_generator.dart";
import "../relay/room_key_record_storage.dart";
import "../relay/target_bridge_storage.dart";
import "api_paths.dart";
import "models/connection_status.dart";
import "models/sse_event.dart";
import "server_connection_config.dart";

class const ClockProvider() {
  DateTime call() => DateTime.now();
}

@immutable
final class const ConnectionNotificationObservationHandle._({
  required final RelayClient _connection,
  required final ConnectionConnected _status,
}) {
  @override
  bool operator ==(Object other) =>
      other is ConnectionNotificationObservationHandle &&
      identical(_connection, other._connection) &&
      identical(_status, other._status);

  @override
  int get hashCode => Object.hash(_connection, _status);
}

class const RelayClientFactory() {
  RelayClient call({
    required String relayUrl,
    required RelayCryptoService cryptoService,
    required RoomKeyRecordStorage roomKeyStorage,
    required RelayDeviceSigner deviceSigner,
    required BridgeKeyLookup bridgeKeyLookup,
    required String? authToken,
    required String? bridgeId,
  }) => RelayClient(
    relayUrl: relayUrl,
    cryptoService: cryptoService,
    roomKeyStorage: roomKeyStorage,
    deviceSigner: deviceSigner,
    bridgeKeyLookup: bridgeKeyLookup,
    authToken: authToken,
    bridgeId: bridgeId,
  );
}

@lazySingleton
class ConnectionService(
  final RelayCryptoService _cryptoService,
  final RoomKeyRecordStorage _roomKeyStorage,
  final RelayDeviceSigner _deviceSigner,
  final BridgeKeyLookup _bridgeKeyLookup,
  final TargetBridgeStorage _targetBridgeStorage,
  final AuthTokenProvider _authTokenProvider,
  final AuthSession _authSession,
  final LifecycleSource _lifecycleSource,
  final FailureReporter _failureReporter, {
  @ignoreParam @visibleForTesting final ClockProvider _clock = const ClockProvider(),
  @ignoreParam @visibleForTesting final RelayClientFactory _relayClientFactory = const RelayClientFactory(),
}) {
  final BehaviorSubject<ConnectionStatus> _status = BehaviorSubject.seeded(const ConnectionStatus.disconnected());
  final StreamController<SseEvent> _events = StreamController<SseEvent>.broadcast();
  final StreamController<void> _dataMayBeStale = StreamController<void>.broadcast();
  final StreamController<BridgePresenceMessage> _bridgePresence = StreamController<BridgePresenceMessage>.broadcast();

  final _compositeSubscription = CompositeSubscription();

  RelayClient? _relayClient;
  RelayClient? _connectingRelayClient;
  StreamSubscription<RelaySseEvent>? _relaySseSubscription;
  StreamSubscription<BridgeStatus>? _bridgeStatusSubscription;
  StreamSubscription<BridgePresenceMessage>? _bridgePresenceSubscription;
  StreamSubscription<void>? _socketClosedSubscription;
  Timer? _reconnectTimer;
  Completer<void>? _reconnectDelayCompleter;
  Future<bool>? _activeAuthConnect;
  Future<void>? _activeDisconnect;
  final RelayRequestIdGenerator _requestIdGenerator = RelayRequestIdGenerator();
  int _authRetryCount = 0;
  // Whether the relay refused the current access token, which can still look
  // valid here. The next attempt then gets a new one, and a session that ended
  // signs out at that refresh.
  bool _accessTokenRefused = false;
  Duration _relayReconnectBackoff = const Duration(seconds: 1);
  Timer? _bridgeOfflineRetryTimer;
  // When a bridge that came online last made this reconnect, and how long the
  // next such reconnect waits if it follows soon.
  DateTime? _lastOnlineReconnectAt;
  Duration _onlineReconnectBackoff = const Duration(seconds: 1);
  // Last health the bridge reported. Resumed reconnects skip the
  // /global/health round-trip, so this is reused to keep the degraded
  // filesystem-access warning stable across reconnects instead of clearing it.
  // It survives reconnecting, lost and bridge-offline states and is cleared
  // only by an explicit disconnect (including sign-out).
  final BehaviorSubject<HealthResponse?> _lastHealth = BehaviorSubject.seeded(null);
  int _reconnectAttemptId = 0;
  bool _isInBackground = false;
  DateTime? _backgroundedAt;
  // When the live relay socket dropped, so the next connect can log how long
  // events were not reaching this device.
  DateTime? _droppedAt;

  static const _maxRelayReconnectBackoff = Duration(seconds: 30);

  /// How often a connection parked offline is made anew, in case the relay's
  /// notice that the bridge came online never arrived.
  static const _bridgeOfflineRetryInterval = Duration(minutes: 1);

  /// Reconnects for a bridge that came online count as in a row up to this far
  /// apart: longer than [_maxRelayReconnectBackoff] with its jitter.
  static const _onlineReconnectWindow = Duration(minutes: 1);

  /// Once the app has been backgrounded longer than this, the relay has very
  /// likely already closed our phone socket: it pings every 30s with a 15s
  /// pong deadline, and a suspended app cannot answer in time. Past this point
  /// a status that still reads "connected" can no longer be trusted, so on
  /// resume we reconnect proactively instead of waiting to discover the dead
  /// socket via a request timeout.
  static const _resumeReconnectThreshold = Duration(seconds: 20);

  /// 90% of the bridge's SSE replay window, providing a safety margin
  /// to ensure we detect staleness before events are actually lost.
  static final Duration staleThreshold = Duration(
    milliseconds: (sseReplayWindow.inMilliseconds * 0.9).round(),
  );

  this {
    _compositeSubscription.add(
      _lifecycleSource.lifecycleStateStream.listen((state) {
        switch (state) {
          case .resumed:
            _onAppResumed();
          case .inactive:
            break;
          case .hidden:
            break;
          case .paused:
            _onAppBackgrounded();
          case .detached:
            break;
        }
      }),
    );
    _compositeSubscription.add(
      _authSession.authStateStream.listen((state) {
        switch (state) {
          case AuthAuthenticated():
            unawaited(connectWithFreshAuthToken());
          case AuthUnauthenticated():
            disconnect();
            unawaited(_clearRoomKeyRecordsAfterDisconnect());
            unawaited(
              _targetBridgeStorage.clear().catchError((Object error, StackTrace stackTrace) {
                loge("Failed to clear the target bridge id after logout", error, stackTrace);
              }),
            );
          case AuthInitial():
          case AuthAuthenticating():
          case AuthFailed():
            break;
        }
      }),
    );
  }

  /// Connects to the relay using the best currently available auth token.
  ///
  /// Used after explicit auth success and by screens that were reached from a
  /// local-only startup decision. Errors are logged and represented as `false`.
  Future<bool> connectWithFreshAuthToken() {
    return _activeAuthConnect ??= _connectWithFreshAuthToken().whenComplete(() {
      _activeAuthConnect = null;
    });
  }

  Future<bool> _connectWithFreshAuthToken() async {
    try {
      if (_status.value is ConnectionConnected || _status.value is ConnectionBridgeOffline) {
        return true;
      }
      // The reconnect cycle already owns this connection; a second attempt here
      // would race it for the account's socket.
      if (_status.value is ConnectionReconnecting) return false;
      final token = await _authTokenProvider.getFreshAccessToken(minTtl: const Duration(minutes: 2));
      final config = ServerConnectionConfig(
        relayUrl: relayUrl,
        authToken: token,
        bridgeId: await _targetBridgeStorage.read(),
      );
      if (token == null) {
        logw("Auto-connect after auth has no valid token yet");
        _retryFirstConnect(config: config);
        return false;
      }
      final result = await _connectViaRelay(
        config,
        isStale: () => _authSession.currentState is AuthUnauthenticated,
      );
      switch (result) {
        case _RelayConnected():
          break;
        // A sign-out during the attempt has already disconnected this service.
        case _RelayConnectFailed() when _authSession.currentState is AuthUnauthenticated:
          break;
        case _RelayConnectFailed(:final closeCode):
          if (RelayCloseCodes.shouldReconnect(closeCode) || _claimsAuthRetry(closeCode: closeCode)) {
            _retryFirstConnect(config: config);
          }
        case _RelayConnectRefused(:final reason):
          switch (_authSession.currentState) {
            case AuthInitial() || AuthAuthenticated():
              _status.add(ConnectionStatus.connectionLost(config: config, reason: reason));
            // A sign-out during the attempt has already disconnected this service.
            case AuthUnauthenticated() || AuthAuthenticating() || AuthFailed():
              break;
          }
      }
      // A `retarget` while this first attempt was joining only stored its
      // computer, as with a notification that cold-starts the app. One made
      // during the read below has already moved the connection itself.
      final attempted = activeConfig?.bridgeId;
      final target = await _targetBridgeStorage.read();
      if (activeConfig case final active? when target != null && active.bridgeId == attempted && target != attempted) {
        await retarget(bridgeId: target);
      }
      return result is _RelayConnected;
    } catch (error, stackTrace) {
      loge("Auto-connect after auth failed", error, stackTrace);
      return false;
    }
  }

  /// A connection that never came up has no drop to recover from, so without
  /// this it stays disconnected for good, as when the app launches at login
  /// before the network is up. Hands it to the reconnect cycle instead.
  void _retryFirstConnect({required ServerConnectionConfig config}) {
    if (_status.value is! ConnectionDisconnected) return;
    switch (_authSession.currentState) {
      case AuthInitial() || AuthAuthenticated():
        _status.add(ConnectionStatus.reconnecting(config: config));
        unawaited(_reconnectRelayWithRefresh(config));
      // A sign-out during the attempt has already disconnected this service.
      case AuthUnauthenticated() || AuthAuthenticating() || AuthFailed():
        break;
    }
  }

  /// Called by the platform layer when the app moves to the background.
  /// CLI/TUI apps that have no lifecycle events simply never call this.
  void _onAppBackgrounded() {
    if (_isInBackground) return;
    _isInBackground = true;
    _backgroundedAt = _clock();
    logd("App backgrounded — pausing reconnect attempts");
    _cancelReconnectDelay();
  }

  /// Push-based connection status stream.
  /// Late subscribers immediately receive the current value.
  ValueStream<ConnectionStatus> get status => _status.stream;

  /// Push-based SSE event stream for all typed events.
  Stream<SseEvent> get events => _events.stream;

  Stream<void> get dataMayBeStale => _dataMayBeStale.stream;

  /// The relay's account-wide notices that one of the account's computers
  /// connected or disconnected, from whichever socket is live. Notices sent
  /// while no socket is live are missed.
  Stream<BridgePresenceMessage> get bridgePresence => _bridgePresence.stream;

  /// Filtered stream of events scoped to [sessionId], already typed as
  /// [SesoriSessionEvent]. Enables exhaustive switching in session cubits
  /// without leaking unrelated event types.
  Stream<SesoriSessionEvent> sessionEvents(String sessionId) => _events.stream
      .where((event) => event.sessionId == sessionId)
      .map((event) => event.data)
      .whereType<SesoriSessionEvent>();

  /// Synchronous access to the current connection status.
  ConnectionStatus get currentStatus => _status.value;

  /// The health the bridge last reported, kept through reconnects and
  /// bridge-offline parks; `null` before any bridge answered or after an
  /// explicit disconnect. Late subscribers immediately receive the current
  /// value.
  ValueStream<HealthResponse?> get lastHealth => _lastHealth.stream;

  @visibleForTesting
  void emitStatusForTesting(ConnectionStatus status) {
    _status.add(status);
  }

  /// The active config, or null if disconnected.
  ServerConnectionConfig? get activeConfig => switch (_status.value) {
    ConnectionConnected(:final config) => config,
    ConnectionLost(:final config) => config,
    ConnectionReconnecting(:final config) => config,
    ConnectionBridgeOffline(:final config) => config,
    ConnectionDisconnected() => null,
  };

  RelayClient? get relayClient => _relayClient;

  ConnectionNotificationObservationHandle? captureConnectionNotificationObservation() {
    final connection = _relayClient;
    final status = _status.value;
    if (connection == null || status is! ConnectionConnected) return null;
    return ConnectionNotificationObservationHandle._(connection: connection, status: status);
  }

  bool sendBridgeConnectionObserved({
    required ConnectionNotificationObservationHandle handle,
    required String deviceId,
  }) {
    if (!identical(_relayClient, handle._connection) || !identical(_status.value, handle._status)) return false;
    handle._connection.sendBridgeConnectionObserved(deviceId: deviceId);
    return true;
  }

  /// Stateless transport primitive: declares to the bridge which session this
  /// phone is currently viewing ([sessionId] == null when viewing nothing).
  /// Fire-and-forget; silently no-ops when not connected. The viewing-state
  /// machine (current session, reconnect/lifecycle re-assert) is owned by
  /// `SessionViewingService` (Layer 3), not here.
  Future<void> sendSessionView({required String? sessionId}) async {
    await _relayClient?.sendSessionView(sessionId: sessionId);
  }

  /// Connects to the server. Health-checks first, then opens SSE stream
  /// for ongoing heartbeat monitoring.
  Future<_RelayConnectResult> _connectViaRelay(
    ServerConnectionConfig config, {
    required bool Function() isStale,
  }) async {
    await _disconnectRelayClient();

    // If a newer reconnect attempt superseded us (or we were disconnected) while
    // the previous socket was tearing down, don't open a replacement — otherwise
    // two sockets briefly race for the same account (relay close code 4005).
    if (isStale()) return const _RelayConnectFailed(closeCode: null);

    final relayClient = _relayClientFactory.call(
      relayUrl: config.relayUrl,
      cryptoService: _cryptoService,
      roomKeyStorage: _roomKeyStorage,
      deviceSigner: _deviceSigner,
      bridgeKeyLookup: _bridgeKeyLookup,
      authToken: config.authToken,
      bridgeId: config.bridgeId,
    );
    _connectingRelayClient = relayClient;

    if (isStale()) {
      _clearConnectingRelayClient(relayClient);
      await relayClient.disconnect();
      return const _RelayConnectFailed(closeCode: null);
    }

    try {
      await relayClient.connect();

      // If this attempt was superseded while the websocket handshake awaited,
      // stop before sending health on a socket that a newer attempt now owns.
      if (isStale()) {
        _clearConnectingRelayClient(relayClient);
        await relayClient.disconnect();
        return const _RelayConnectFailed(closeCode: null);
      }

      // connect() returned but isConnected is false: the relay accepted and is
      // holding our socket open, but no bridge is in the account group yet, so
      // no E2E session exists. Commit the socket and arm the bridge-status
      // watcher, skipping the health probe (no session encryptor) and SSE (needs
      // the room key). When a bridge appears the relay pushes bridge_connected;
      // _subscribeBridgeStatus then drives a reconnect that runs a fresh key
      // exchange — the same recovery path as a bridge that drops after a live
      // connection. No await runs between the staleness check above and this
      // commit, so there is no superseding race to re-check. Gate on the
      // transport state being `connected` too: a bridge-absent park sets the
      // state to connected with no session encryptor, whereas a disposed/early
      // return leaves it in `connecting` — only the former should park here.
      if (relayClient.connectionState == RelayClientConnectionState.connected && !relayClient.isConnected) {
        _clearConnectingRelayClient(relayClient);
        _relayClient = relayClient;
        _authRetryCount = 0;
        _relayReconnectBackoff = const Duration(seconds: 1);
        try {
          _subscribeBridgeStatus(relayClient: relayClient, config: config);
          _forwardBridgePresence(relayClient: relayClient);
          _watchSocketClosedWhileBridgeOffline(relayClient);
        } catch (error, stackTrace) {
          loge("Failed to set up watchers after bridge-absent relay connect", error, stackTrace);
          await _disconnectRelayClient();
          return _RelayConnectFailed(closeCode: relayClient.lastCloseCode);
        }
        _logRelayConnected(detail: "bridge offline");
        final parked = ConnectionStatus.bridgeOffline(config: config);
        // Still offline after a retry is no news.
        if (_status.value != parked) _status.add(parked);
        _scheduleBridgeOfflineRetry();
        // The bridge can come online between the relay's offline notice and the
        // watcher above. That notice does not come again.
        if (relayClient.lastBridgeStatus == BridgeStatus.online) {
          logd("Bridge came online while parking — reconnecting to establish encryption");
          _reconnectForOnlineBridge(config: config);
        }
        return const _RelayConnected();
      }

      // A resume_ack already proves the bridge is reachable, so a resumed
      // connect that already holds health skips the extra round-trip. A
      // non-error status code is sufficient proof that the bridge request path
      // is live. Plugin lifecycle and diagnostics are discovered through
      // plugin-scoped APIs.
      //
      // On a RESUMED connect we reuse the last fetched health so a previously
      // reported degraded-filesystem warning stays stable across reconnects
      // (the bridge's access hasn't changed and we don't re-probe).
      //
      // Otherwise — a FRESH connect, or a resume right after a cold launch
      // (the room key persists, the health does not) — we fetch and parse the
      // body so the bridge can report its kind and degraded filesystem access.
      // A malformed health response fails the connection.
      final cachedHealth = relayClient.didResume ? _lastHealth.value : null;
      HealthResponse health;
      if (cachedHealth != null) {
        health = cachedHealth;
      } else {
        final response = await relayClient.sendRequest(
          request: RelayRequest(
            id: _requestIdGenerator(),
            method: "GET",
            path: ApiPaths.health,
            headers: {},
            body: null,
          ),
          timeout: const Duration(seconds: 30),
        );
        final responseBody = response.body;

        if (response.status < 200 || response.status >= 300 || responseBody == null) {
          logw("Relay health check failed with status ${response.status}");
          _clearConnectingRelayClient(relayClient);
          await relayClient.disconnect();
          return _RelayConnectFailed(closeCode: relayClient.lastCloseCode);
        }

        health = HealthResponse.fromJson(jsonDecodeMap(responseBody));
      }

      // The handshake spanned several awaits; if a newer attempt or a disconnect
      // landed meanwhile, tear down this socket instead of committing it as the
      // live connection.
      if (isStale()) {
        _clearConnectingRelayClient(relayClient);
        await relayClient.disconnect();
        return const _RelayConnectFailed(closeCode: null);
      }

      // Cache health only after the staleness gate, so a superseded attempt
      // never updates the warning shown for the live connection.
      _lastHealth.add(health);

      final committedConfig = _adoptVerifiedTarget(config: config, relayClient: relayClient);
      _clearConnectingRelayClient(relayClient);
      _relayClient = relayClient;
      _authRetryCount = 0;
      _relayReconnectBackoff = const Duration(seconds: 1);
      try {
        _openRelaySseStream(relayClient);
        _subscribeBridgeStatus(relayClient: relayClient, config: committedConfig);
        _forwardBridgePresence(relayClient: relayClient);
      } catch (error, stackTrace) {
        loge("Failed to setup SSE streams after successful relay connect", error, stackTrace);
        await _disconnectRelayClient();
        return _RelayConnectFailed(closeCode: relayClient.lastCloseCode);
      }
      _logRelayConnected(detail: "resumed=${relayClient.didResume}");
      _status.add(ConnectionStatus.connected(config: committedConfig, health: health));
      return const _RelayConnected();
    } catch (error, stackTrace) {
      loge("Failed to connect via relay", error, stackTrace);
      final closeCode = relayClient.lastCloseCode;
      final refusal = error is RelayHandshakeRefusedException ? error.refusal : null;
      _clearConnectingRelayClient(relayClient);
      try {
        await relayClient.disconnect().timeout(const Duration(seconds: 3));
      } catch (disconnectError, disconnectStackTrace) {
        logw("Best-effort relay disconnect failed after connect error: ${disconnectError.toString()}");
        loge("Relay disconnect cleanup failed", disconnectError, disconnectStackTrace);
      }
      return switch (refusal) {
        RelayHandshakeRefusal.secureConnectionRefused => const _RelayConnectRefused(
          reason: ConnectionLostReason.secureConnectionRefused,
        ),
        RelayHandshakeRefusal.computerNeedsUpdate => const _RelayConnectRefused(
          reason: ConnectionLostReason.computerNeedsUpdate,
        ),
        null => _RelayConnectFailed(closeCode: closeCode),
      };
    }
  }

  /// An unpinned connection follows whichever bridge the relay routed it to.
  /// Adopting the bridge its signed `ready` names as the target keeps later
  /// reconnects on the same computer, without a reconnect of its own. The
  /// relay's own `bridge_connected` id is never trusted for this.
  ServerConnectionConfig _adoptVerifiedTarget({
    required ServerConnectionConfig config,
    required RelayClient relayClient,
  }) {
    final verifiedBridgeId = relayClient.verifiedBridgeId;
    if (config.bridgeId != null || verifiedBridgeId == null) return config;
    unawaited(_storeAdoptedTarget(bridgeId: verifiedBridgeId));
    return config.copyWith(bridgeId: verifiedBridgeId);
  }

  /// A `retarget` made while this connection was still joining already stored
  /// the computer the user chose; the relay's pick must not replace it.
  Future<void> _storeAdoptedTarget({required String bridgeId}) async {
    try {
      if (await _targetBridgeStorage.read() != null) return;
      await _targetBridgeStorage.write(bridgeId: bridgeId);
    } on Object catch (error, stackTrace) {
      loge("Failed to store the adopted target bridge id", error, stackTrace);
    }
  }

  void _clearConnectingRelayClient(RelayClient relayClient) {
    if (identical(_connectingRelayClient, relayClient)) {
      _connectingRelayClient = null;
    }
  }

  /// Manually disconnect. Clears config, closes SSE, cancels timers.
  void disconnect() {
    _cancelReconnectDelay();
    unawaited(_disconnectRelayClient());
    _lastHealth.add(null);
    _droppedAt = null;
    _authRetryCount = 0;
    _accessTokenRefused = false;
    _status.add(const ConnectionStatus.disconnected());
  }

  /// Triggers [reconnect] when not already connected or reconnecting, then
  /// waits until the status settles (connected, lost, bridge offline) or
  /// [timeout] elapses. A timeout is logged and absorbed so callers can fall
  /// through to their own fetch, which fails with a user-visible error.
  Future<void> reconnectAndAwaitOutcome({required Duration timeout}) async {
    if (_status.value is ConnectionConnected) return;
    if (_status.value is! ConnectionReconnecting) {
      reconnect();
    }
    if (_status.value is! ConnectionReconnecting) return;

    try {
      await status.where((status) => status is! ConnectionReconnecting).first.timeout(timeout);
    } on TimeoutException catch (error, stackTrace) {
      logw("Timed out waiting for relay reconnect outcome", error, stackTrace);
    }
  }

  /// Manually trigger reconnect attempt (e.g. from the overlay).
  void reconnect() {
    final config = activeConfig;
    if (config == null) return;
    _reconnectImmediately(config: config);
  }

  /// The stored target computer, or `null` when none is stored.
  Future<String?> readTargetBridgeId() => _targetBridgeStorage.read();

  /// Stores [bridgeId] as the target computer and, when a connection is
  /// active, reconnects to it. The reconnecting status already carries the new
  /// target, so bridge-scoped caches reset from their status subscription.
  /// While disconnected, the next connect picks the stored target up. With
  /// `null` the connection is unpinned again, as before the first setup, and
  /// adopts whichever computer appears.
  Future<void> retarget({required String? bridgeId}) async {
    final config = activeConfig;
    if (config != null) {
      // Detach the previous computer's socket before announcing the new
      // target, so none of its events can follow the reset they trigger.
      unawaited(_disconnectRelayClient());
      // The cached health is the previous computer's; a resumed connect must
      // fetch the new target's own.
      _lastHealth.add(null);
      _reconnectImmediately(config: config.copyWith(bridgeId: bridgeId));
    }
    try {
      if (bridgeId == null) {
        await _targetBridgeStorage.clear();
      } else {
        await _targetBridgeStorage.write(bridgeId: bridgeId);
      }
    } on Object catch (error, stackTrace) {
      loge("Failed to store the target bridge id", error, stackTrace);
    }
  }

  void _reconnectImmediately({required ServerConnectionConfig config}) {
    _cancelReconnectDelay();
    _relayReconnectBackoff = const Duration(seconds: 1);
    _status.add(ConnectionStatus.reconnecting(config: config));
    unawaited(_reconnectRelayWithRefresh(config, immediate: true));
  }

  // ---------------------------------------------------------------------------
  // SSE stream management
  // ---------------------------------------------------------------------------

  void _openRelaySseStream(RelayClient relayClient) {
    final previousSubscription = _relaySseSubscription;
    if (previousSubscription != null) {
      unawaited(previousSubscription.cancel());
    }

    _relaySseSubscription = relayClient
        .subscribeSse(ApiPaths.sseEvents)
        .listen(
          (event) {
            _onSseData(event.data);
          },
          onError: (Object error, StackTrace stackTrace) {
            loge("Relay SSE stream error", error, stackTrace);
            _onRelayConnectionDrop();
          },
          onDone: _onRelayConnectionDrop,
        );
  }

  void _subscribeBridgeStatus({
    required RelayClient relayClient,
    required ServerConnectionConfig config,
  }) {
    _bridgeStatusSubscription = relayClient.bridgeStatus.listen(
      (status) {
        switch (status) {
          case BridgeStatus.online:
            final currentStatus = _status.value;
            if (currentStatus is ConnectionBridgeOffline || currentStatus is ConnectionConnected) {
              if (currentStatus is ConnectionConnected) {
                // A replacement bridge can connect without an intervening
                // offline event. Stop requests from using the prior bridge's
                // room key while token refresh prepares the replacement socket.
                logd("Bridge connection was replaced — reconnecting to re-establish encryption");
                unawaited(_disconnectRelayClient());
                _status.add(ConnectionStatus.reconnecting(config: config));
              } else {
                logd("Bridge came back online — reconnecting to re-establish encryption");
              }
              _reconnectForOnlineBridge(config: config);
            }
          case BridgeStatus.offline:
            if (_status.value is ConnectionConnected) {
              logd("Bridge went offline — entering bridge offline state");
              _status.add(ConnectionStatus.bridgeOffline(config: config));
              _scheduleBridgeOfflineRetry();
            }
        }
      },
      onError: (Object error, StackTrace stackTrace) {
        loge("Bridge status stream error", error, stackTrace);
      },
    );
  }

  /// Replaces the parked or stale socket of a bridge that just came online. The
  /// bridge is provably present, so the first time skips the reconnect delay.
  /// Every further one soon after waits, twice as long each time: a bridge that
  /// keeps going offline and online must not make the app reconnect in a loop.
  void _reconnectForOnlineBridge({required ServerConnectionConfig config}) {
    // One already waits, and starting its delay again could put it off for good.
    if (_reconnectDelayCompleter != null) return;
    final now = _clock();
    final last = _lastOnlineReconnectAt;
    _lastOnlineReconnectAt = now;
    if (last == null || now.difference(last) > _onlineReconnectWindow) {
      _onlineReconnectBackoff = const Duration(seconds: 1);
      unawaited(_reconnectRelayWithRefresh(config, immediate: true));
      return;
    }
    _relayReconnectBackoff = _onlineReconnectBackoff;
    _onlineReconnectBackoff = _doubled(_onlineReconnectBackoff);
    unawaited(_reconnectRelayWithRefresh(config));
  }

  /// The relay says once that a bridge came online; when that notice is lost,
  /// nothing else ends [ConnectionBridgeOffline]. So a parked connection is made
  /// anew once in a while, which stays parked without a status change while the
  /// bridge is still away. Without a target no computer was ever connected, and
  /// there is nothing to wait for.
  void _scheduleBridgeOfflineRetry() {
    _bridgeOfflineRetryTimer?.cancel();
    _bridgeOfflineRetryTimer = Timer(_bridgeOfflineRetryInterval, () {
      if (_isInBackground) return;
      if (_status.value case ConnectionBridgeOffline(:final config) when config.bridgeId != null) {
        logd("Bridge still offline — connecting anew in case its return was missed");
        unawaited(_reconnectRelayWithRefresh(config, immediate: true));
      }
    });
  }

  static Duration _doubled(Duration backoff) =>
      Duration(milliseconds: min(backoff.inMilliseconds * 2, _maxRelayReconnectBackoff.inMilliseconds));

  void _forwardBridgePresence({required RelayClient relayClient}) {
    _bridgePresenceSubscription = relayClient.bridgePresence.listen(
      _bridgePresence.add,
      onError: (Object error, StackTrace stackTrace) {
        loge("Bridge presence stream error", error, stackTrace);
      },
    );
  }

  /// While parked in [ConnectionBridgeOffline] with no SSE stream (the bridge
  /// never came online, so there is no room key and no SSE subscription), the
  /// SSE drop handler that normally detects a dead socket is absent. Watch the
  /// relay socket directly so a relay restart or network drop while waiting is
  /// recovered the same way an SSE drop would be.
  void _watchSocketClosedWhileBridgeOffline(RelayClient relayClient) {
    _socketClosedSubscription = relayClient.onSocketClosed.listen(
      (_) {
        logd("Relay socket closed while bridge offline — handling as a connection drop");
        _onRelayConnectionDrop();
      },
      onError: (Object error, StackTrace stackTrace) {
        loge("Relay socket-closed stream error", error, stackTrace);
      },
    );
  }

  void _onSseData(String rawData) {
    if (rawData.isEmpty) return;

    try {
      final decoded = jsonDecode(rawData);
      if (decoded is! Map<String, dynamic>) return;

      final payloadValue = decoded["payload"];
      if (payloadValue is! Map<String, dynamic>) return;

      final typeValue = payloadValue["type"];
      if (typeValue is! String) return;

      final propertiesValue = payloadValue["properties"];
      final properties = propertiesValue is Map<String, dynamic> ? propertiesValue : <String, dynamic>{};
      final merged = <String, Object?>{"type": typeValue, ...properties};

      final SesoriSseEvent eventData;
      try {
        eventData = SesoriSseEvent.fromJson(merged);
      } catch (e, st) {
        // Freezed uses this exception shape only for an unknown top-level union.
        // Malformed fields in known variants carry an inner error and remain reportable.
        if (e is CheckedFromJsonException && _isUnknownSseEventType(error: e, type: typeValue)) {
          logw("Ignoring unknown SSE event type: $typeValue", e, st);
          return;
        }

        loge("Failed to parse SSE event payload", e, st);
        _failureReporter.recordFailure(
          error: e,
          stackTrace: st,
          uniqueIdentifier: "sse_parse_failure:$typeValue",
          fatal: false,
          reason: "Unknown or malformed SSE event type: $typeValue",
          // Names only: the values can hold what the user or an agent wrote.
          information: properties.keys.toList(),
        );
        return;
      }

      logt("[SSE] event: ${eventData.runtimeType}");
      final directory = switch (decoded["directory"]) {
        final String value => value,
        _ => null,
      };
      _events.add(SseEvent(data: eventData, directory: directory));
    } catch (e, st) {
      loge("Failed to parse SSE frame", e, st);
    }
  }

  bool _isUnknownSseEventType({
    required CheckedFromJsonException error,
    required String type,
  }) =>
      error.className == "SesoriSseEvent" &&
      error.key == "type" &&
      error.innerError == null &&
      error.map["type"] == type;

  /// Tears down the active relay client, coalescing concurrent callers so an
  /// eager teardown (e.g. on resume) and the reconnect path's own teardown share
  /// a single in-flight operation. A replacement socket is therefore never
  /// opened until the previous client's disconnect has fully completed, avoiding
  /// briefly holding two phone sockets for the same account (which the relay can
  /// reject as account-full at the device limit).
  /// A handshake can store a record until its client is disposed, so the
  /// logout clear waits for the disconnect; a write already queued then lands
  /// before the clear.
  Future<void> _clearRoomKeyRecordsAfterDisconnect() async {
    await _disconnectRelayClient();
    try {
      await _roomKeyStorage.clear();
    } catch (error, stackTrace) {
      loge("Failed to clear the room-key records after logout", error, stackTrace);
    }
  }

  Future<void> _disconnectRelayClient() {
    return _activeDisconnect ??= _doDisconnectRelayClient().whenComplete(() {
      _activeDisconnect = null;
    });
  }

  Future<void> _doDisconnectRelayClient() async {
    // Detach the client synchronously first so callers (e.g. RelayHttpApiClient)
    // stop routing requests through a socket we're tearing down, rather than
    // during the async subscription cancellations below.
    final relayClient = _relayClient;
    final connectingRelayClient = _connectingRelayClient;
    _relayClient = null;
    _connectingRelayClient = null;

    // Never let teardown complete with an error: several callers invoke this via
    // `unawaited(...)`, so a thrown cancellation/disconnect error would surface
    // as an uncaught async error in the zone.
    try {
      await _relaySseSubscription?.cancel();
    } catch (error, stackTrace) {
      loge("Failed to cancel relay SSE subscription", error, stackTrace);
    }
    _relaySseSubscription = null;

    try {
      await _bridgeStatusSubscription?.cancel();
    } catch (error, stackTrace) {
      loge("Failed to cancel bridge status subscription", error, stackTrace);
    }
    _bridgeStatusSubscription = null;

    try {
      await _bridgePresenceSubscription?.cancel();
    } catch (error, stackTrace) {
      loge("Failed to cancel bridge presence subscription", error, stackTrace);
    }
    _bridgePresenceSubscription = null;

    try {
      await _socketClosedSubscription?.cancel();
    } catch (error, stackTrace) {
      loge("Failed to cancel relay socket-closed subscription", error, stackTrace);
    }
    _socketClosedSubscription = null;

    if (relayClient == null && connectingRelayClient == null) {
      return;
    }

    for (final client in <RelayClient?>{
      relayClient,
      connectingRelayClient,
    }.whereType<RelayClient>()) {
      try {
        await client.disconnect();
      } catch (error, stackTrace) {
        loge("Failed to disconnect relay client", error, stackTrace);
      }
    }
  }

  // ---------------------------------------------------------------------------
  // Reconnect cycle
  // ---------------------------------------------------------------------------

  void _onAppResumed() {
    if (!_isInBackground) return;
    _isInBackground = false;
    logd("App resumed — checking connection state");

    final backgroundedAt = _backgroundedAt;
    _backgroundedAt = null;
    final backgroundedFor = backgroundedAt == null ? Duration.zero : _clock().difference(backgroundedAt);

    if (backgroundedAt != null && backgroundedFor >= staleThreshold && activeConfig != null) {
      logd("App was backgrounded for $backgroundedFor — emitting stale reconnect signal");
      _dataMayBeStale.add(null);
    }

    final status = _status.value;
    final config = activeConfig;
    if (config == null) return;

    // The relay closes backgrounded phones once its ping/pong window lapses
    // (~30-45s). Past [_resumeReconnectThreshold], a still-"connected" status is
    // almost certainly a dead socket, so reconnect proactively rather than
    // discovering it later via a request timeout.
    //
    // ConnectionBridgeOffline is treated the same way: while parked waiting for
    // the bridge, the relay can reap our backgrounded socket and with it the
    // bridge-status watcher, so on resume that watcher can no longer be trusted
    // to fire. Reconnecting re-establishes a live socket; if the bridge is still
    // offline the attempt lands back in ConnectionBridgeOffline (a successful
    // bridge-absent connect, not a failure), so this no longer risks dropping
    // into the blocking ConnectionLost state the way it would have before the
    // bridge-absent connect path existed.
    final connectionLikelyStale =
        (status is ConnectionConnected || status is ConnectionBridgeOffline) &&
        backgroundedFor >= _resumeReconnectThreshold;

    // A refused handshake gets the same answer again; only the user retries it.
    final needsReconnect =
        (status is ConnectionLost && status.reason == ConnectionLostReason.dropped) ||
        status is ConnectionReconnecting ||
        connectionLikelyStale;
    if (!needsReconnect) {
      if (status is ConnectionBridgeOffline) _scheduleBridgeOfflineRetry();
      return;
    }

    logd("App resumed — triggering reconnect (status=${status.runtimeType}, backgrounded=$backgroundedFor)");
    // Detach the likely-dead socket immediately so requests fired right after
    // foregrounding fail fast instead of routing through the zombie connection
    // while the replacement socket is being established.
    unawaited(_disconnectRelayClient());
    _relayReconnectBackoff = const Duration(seconds: 1);
    _status.add(ConnectionStatus.reconnecting(config: config));
    // Resume is user-visible and the prior socket is already dead, so attempt
    // the first reconnect immediately; backoff still applies to later retries.
    unawaited(_reconnectRelayWithRefresh(config, immediate: true));
  }

  /// Logs a committed relay connect, consuming the pending drop time so the
  /// reported downtime always covers the relay outage that just ended.
  /// [detail] describes the connect, e.g. `resumed=true` or `bridge offline`.
  void _logRelayConnected({required String detail}) {
    final droppedAt = _droppedAt;
    _droppedAt = null;
    final downFor = droppedAt == null ? "" : ", down=${_clock().difference(droppedAt).inMilliseconds}ms";
    logi("Relay connected ($detail$downFor)");
  }

  void _onRelayConnectionDrop() {
    final config = activeConfig;
    if (config == null) return;
    if (_status.value is ConnectionDisconnected) return;

    final closeCode = _relayClient?.lastCloseCode;
    logi("Relay dropped closeCode=$closeCode");
    _droppedAt ??= _clock();

    if (_isAuthClose(closeCode: closeCode)) _accessTokenRefused = true;

    if (_isInBackground) {
      logd("App is backgrounded — deferring reconnect to foreground resume");
      unawaited(_disconnectRelayClient());
      _status.add(ConnectionStatus.connectionLost(config: config));
      return;
    }

    if (!RelayCloseCodes.shouldReconnect(closeCode)) {
      if (_claimsAuthRetry(closeCode: closeCode)) {
        unawaited(_disconnectRelayClient());
        _status.add(ConnectionStatus.reconnecting(config: config));
        unawaited(_reconnectRelayWithRefresh(config));
        return;
      }

      if (closeCode == RelayCloseCodes.accountFull) {
        logw("Relay closed: account full — too many devices connected (4005)");
      } else {
        logw("Relay closed with terminal closeCode=$closeCode, stopping reconnect loop");
      }
      unawaited(_disconnectRelayClient());
      _status.add(ConnectionStatus.connectionLost(config: config));
      return;
    }

    unawaited(_disconnectRelayClient());
    _status.add(ConnectionStatus.reconnecting(config: config));

    unawaited(_reconnectRelayWithRefresh(config));
  }

  static bool _isAuthClose({required int? closeCode}) =>
      closeCode == RelayCloseCodes.authFailure || closeCode == RelayCloseCodes.authRequired;

  /// Whether [closeCode] refused the access token and the one retry with a new
  /// token is still unused, which this then takes.
  bool _claimsAuthRetry({required int? closeCode}) {
    if (!_isAuthClose(closeCode: closeCode)) return false;
    _accessTokenRefused = true;
    if (_authRetryCount >= 1) return false;
    _authRetryCount++;
    logd("Auth close code $closeCode - attempting token refresh");
    return true;
  }

  /// Reconnects to relay after refreshing the auth token.
  ///
  /// When [immediate] is true the pre-attempt backoff delay is skipped for this
  /// first attempt. It is used on foreground resume, where the user is waiting
  /// and the previous socket is already known-dead, so the artificial ~1s wait
  /// would be pure latency. The exponential backoff + jitter still applies to
  /// every retry that follows a *failed* attempt (a failure doubles
  /// [_relayReconnectBackoff]), so a genuinely unreachable bridge is never
  /// hammered.
  Future<void> _reconnectRelayWithRefresh(
    ServerConnectionConfig config, {
    bool immediate = false,
  }) async {
    if (_isInBackground) {
      logd("App is backgrounded — skipping reconnect attempt");
      _status.add(ConnectionStatus.connectionLost(config: config));
      return;
    }
    if (_status.value is ConnectionDisconnected) return;

    // Each reconnect attempt claims a generation id. A newer attempt (another
    // drop, resume, or manual reconnect) bumps the id, so any older attempt that
    // wakes from an await boundary below sees it has been superseded and bails —
    // keeping two attempts from opening relay sockets concurrently.
    final attemptId = ++_reconnectAttemptId;
    _bridgeOfflineRetryTimer?.cancel();

    void handleFailure({required int? closeCode}) {
      if (attemptId != _reconnectAttemptId) return;
      if (_isInBackground) {
        _status.add(ConnectionStatus.connectionLost(config: config));
        return;
      }
      if (_status.value is ConnectionDisconnected) return;
      if (!RelayCloseCodes.shouldReconnect(closeCode) && !_claimsAuthRetry(closeCode: closeCode)) {
        logw("Relay reconnect stopped by terminal closeCode=$closeCode");
        _status.add(ConnectionStatus.connectionLost(config: config));
        return;
      }

      _relayReconnectBackoff = _doubled(_relayReconnectBackoff);
      logw("Relay reconnect failed; retrying automatically");
      // One that started from a parked connection stays "Bridge disconnected",
      // so a failed retry doesn't flash another status.
      if (_status.value is! ConnectionBridgeOffline) {
        _status.add(ConnectionStatus.reconnecting(config: config));
      }
      unawaited(_reconnectRelayWithRefresh(config));
    }

    if (!immediate) {
      final backoff = _relayReconnectBackoff;
      final jitter = (backoff.inMilliseconds * 0.25 * (Random().nextDouble() * 2 - 1)).round();
      final delayMs = backoff.inMilliseconds + jitter;

      logd("Relay reconnect: waiting ${delayMs}ms before attempt to ${config.relayUrl}");
      _reconnectTimer?.cancel();
      final completer = Completer<void>();
      _reconnectDelayCompleter = completer;
      _reconnectTimer = Timer(Duration(milliseconds: delayMs), () {
        if (!completer.isCompleted) {
          completer.complete();
        }
      });
      await completer.future;
      if (identical(_reconnectDelayCompleter, completer)) {
        _reconnectTimer = null;
        _reconnectDelayCompleter = null;
      }
      if (attemptId != _reconnectAttemptId) return;
      if (_isInBackground) {
        _status.add(ConnectionStatus.connectionLost(config: config));
        return;
      }
      if (_status.value is ConnectionDisconnected) return;
    } else {
      logd("Relay reconnect: immediate first attempt to ${config.relayUrl}");
    }

    logd("Relay reconnect: refreshing token and reconnecting to ${config.relayUrl}");

    try {
      final authToken = await _authTokenProvider.getFreshAccessToken(
        minTtl: const Duration(minutes: 2),
        forceRefresh: _accessTokenRefused,
      );

      if (attemptId != _reconnectAttemptId) return;
      if (_isInBackground) {
        _status.add(ConnectionStatus.connectionLost(config: config));
        return;
      }
      if (_status.value is ConnectionDisconnected) return;

      // A refresh cannot succeed while offline, so this is a failed attempt like
      // any other. A rejected session signs out, which ends the cycle above.
      if (authToken == null) {
        logw("Relay reconnect has no valid auth token yet");
        handleFailure(closeCode: null);
        return;
      }

      _accessTokenRefused = false;
      final freshConfig = config.copyWith(authToken: authToken);

      final connectResult = await _connectViaRelay(
        freshConfig,
        isStale: () => attemptId != _reconnectAttemptId || _status.value is ConnectionDisconnected || _isInBackground,
      );

      // A newer attempt or a disconnect during connect means that owner is now
      // responsible for the resulting state — don't clobber it with our outcome.
      if (attemptId != _reconnectAttemptId) return;
      // A refusal stays terminal even when the app went to the background
      // meanwhile, so returning to the app does not reconnect it.
      if (connectResult case _RelayConnectRefused(:final reason) when _status.value is! ConnectionDisconnected) {
        logw("Relay reconnect stopped: the computer's answer was refused (${reason.name})");
        _status.add(ConnectionStatus.connectionLost(config: config, reason: reason));
        return;
      }
      if (_isInBackground) {
        _status.add(ConnectionStatus.connectionLost(config: config));
        return;
      }
      if (_status.value is ConnectionDisconnected) return;

      switch (connectResult) {
        case _RelayConnected() || _RelayConnectRefused():
          break;
        case _RelayConnectFailed(:final closeCode):
          handleFailure(closeCode: closeCode);
      }
    } catch (error, stackTrace) {
      loge("Relay reconnect attempt failed unexpectedly", error, stackTrace);
      handleFailure(closeCode: null);
    }
  }

  void _cancelReconnectDelay() {
    _bridgeOfflineRetryTimer?.cancel();
    _reconnectTimer?.cancel();
    if (_reconnectDelayCompleter case final completer? when !completer.isCompleted) {
      completer.complete();
    }
  }

  // ---------------------------------------------------------------------------
  // Lifecycle
  // ---------------------------------------------------------------------------

  void dispose() {
    _cancelReconnectDelay();
    _status.add(const ConnectionStatus.disconnected());
    unawaited(_disconnectRelayClient());
    _compositeSubscription.dispose();
    _dataMayBeStale.close();
    _bridgePresence.close();
    _events.close();
    _status.close();
    _lastHealth.close();
  }
}

/// How one relay connect attempt ended. A success has already published its
/// connected or bridge-offline status.
sealed class const _RelayConnectResult();

final class const _RelayConnected() extends _RelayConnectResult;

final class const _RelayConnectFailed({required final int? closeCode}) extends _RelayConnectResult;

/// The bridge's answer to the key exchange was refused; retrying on our own
/// would get the same answer.
final class const _RelayConnectRefused({required final ConnectionLostReason reason}) extends _RelayConnectResult;
