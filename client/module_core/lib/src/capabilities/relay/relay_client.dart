import "dart:async";
import "dart:convert";
import "dart:io" show ZLibDecoder;
import "dart:isolate";
import "dart:typed_data";

import "package:cryptography/cryptography.dart";
import "package:meta/meta.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:web_socket_channel/io.dart";
import "package:web_socket_channel/web_socket_channel.dart";

import "../../logging/logging.dart";
import "../../utils/bounded_json_encoder.dart";
import "room_key_storage.dart";

/// Transport state of the relay WebSocket. This is deliberately about the
/// socket only — it carries no notion of bridge presence or plugin status,
/// which are tracked separately ([BridgeStatus] / the session encryptor).
enum RelayClientConnectionState() {
  disconnected,
  connecting,
  connected,
  disconnecting,
}

/// Represents whether the bridge (desktop process) is reachable via the relay.
enum BridgeStatus() {
  online,
  offline,
}

final class const RelayMessageTooLargeException({
  required final int plaintextBytes,
  required final int maxPlaintextBytes,
}) implements Exception {
  @override
  String toString() => "Relay message is too large ($plaintextBytes bytes; maximum $maxPlaintextBytes bytes)";
}

class RelayClient._({
  required final String relayHost,
  required final RelayCryptoService _cryptoService,
  required final RoomKeyStorage _roomKeyStorage,
  required final String? authToken,
  required final String? bridgeId,
  required final WebSocketChannel Function(Uri uri) _channelConnector,
  required final BoundedJsonEncoder _boundedJsonEncoder,
  required final int _maxPlaintextMessageBytes,
}) {
  WebSocketChannel? _channel;
  StreamSubscription<void>? _channelSubscription;
  SessionEncryptor? _sessionEncryptor;

  final Map<String, Completer<RelayResponse>> _pendingRequests = {};
  StreamController<RelaySseEvent>? _sseController;
  Completer<Uint8List>? _firstBinaryMessage;
  List<int>? _pendingHandshakeFrame;
  BridgeStatus? _lastBridgeStatus;
  String? _reportedBridgeId;

  final StreamController<BridgeStatus> _bridgeStatusController = StreamController<BridgeStatus>.broadcast();
  final StreamController<BridgePresenceMessage> _bridgePresenceController =
      StreamController<BridgePresenceMessage>.broadcast();
  final StreamController<void> _socketClosedController = StreamController<void>.broadcast();

  RelayClientConnectionState _connectionState = RelayClientConnectionState.disconnected;
  bool _disposed = false;
  bool _didResume = false;

  static const int _messageVersion = 0x01;
  static const Duration _handshakeTimeout = Duration(seconds: 15);
  static const Duration _channelCloseTimeout = Duration(seconds: 3);

  /// Client→relay WebSocket ping cadence, mirroring the bridge's relay client.
  /// `dart:io` closes the socket locally when no pong arrives within the next
  /// interval, so a dead network path (Wi-Fi drop, VPN toggle, sleep/wake)
  /// surfaces as a socket close within ~2× this interval and enters the normal
  /// reconnect path, instead of lingering undetected until a 30s request
  /// timeout or the relay reaping the connection from its side.
  static const Duration _pingInterval = Duration(seconds: 15);
  int? _lastCloseCode;
  int? get lastCloseCode => _lastCloseCode;

  new({
    required String relayHost,
    required RelayCryptoService cryptoService,
    required RoomKeyStorage roomKeyStorage,
    required String? authToken,
    required String? bridgeId,
  }) : this._(
         relayHost: relayHost,
         cryptoService: cryptoService,
         roomKeyStorage: roomKeyStorage,
         authToken: authToken,
         bridgeId: bridgeId,
         channelConnector: _connectWithPingInterval,
         boundedJsonEncoder: BoundedJsonEncoder(
           chunkSize: BoundedJsonEncoder.defaultChunkSize,
           yieldTurn: BoundedJsonEncoder.eventLoopTurn,
         ),
         maxPlaintextMessageBytes: RelayProtocol.maxPlaintextMessageBytes,
       );

  @visibleForTesting
  new withChannelConnector({
    required String relayHost,
    required RelayCryptoService cryptoService,
    required RoomKeyStorage roomKeyStorage,
    required String? authToken,
    required String? bridgeId,
    required WebSocketChannel Function(Uri uri) channelConnector,
    required BoundedJsonEncoder? boundedJsonEncoder,
    required int maxPlaintextMessageBytes,
  }) : this._(
         relayHost: relayHost,
         cryptoService: cryptoService,
         roomKeyStorage: roomKeyStorage,
         authToken: authToken,
         bridgeId: bridgeId,
         channelConnector: channelConnector,
         boundedJsonEncoder:
             boundedJsonEncoder ??
             BoundedJsonEncoder(
               chunkSize: BoundedJsonEncoder.defaultChunkSize,
               yieldTurn: BoundedJsonEncoder.eventLoopTurn,
             ),
         maxPlaintextMessageBytes: maxPlaintextMessageBytes,
       );

  static WebSocketChannel _connectWithPingInterval(Uri uri) =>
      IOWebSocketChannel.connect(uri, pingInterval: _pingInterval);

  RelayClientConnectionState get connectionState => _connectionState;

  /// True only when the socket is up AND an end-to-end session is established.
  /// While the socket is held open with no bridge present (the bridge-absent
  /// park), there is no session encryptor, so this stays false and callers
  /// (e.g. RelayHttpApiClient) must not route requests through it.
  bool get isConnected => _connectionState == RelayClientConnectionState.connected && _sessionEncryptor != null;
  bool get didResume => _didResume;

  /// The bridge id carried by the relay's latest `bridge_connected` notice on
  /// this socket: the bridge the relay routes this phone to. `null` until a
  /// bridge is announced.
  String? get reportedBridgeId => _reportedBridgeId;
  @visibleForTesting
  int get pendingRequestCount => _pendingRequests.length;

  /// Stream of bridge online/offline events sent as text control frames by the relay.
  Stream<BridgeStatus> get bridgeStatus => _bridgeStatusController.stream;

  /// Account-wide notices that any of the account's bridges connected or
  /// disconnected, including bridges this socket is not routed to.
  Stream<BridgePresenceMessage> get bridgePresence => _bridgePresenceController.stream;

  /// Fires once when the underlying socket closes unexpectedly (not via an
  /// explicit [disconnect]). Used by ConnectionService to detect a dropped
  /// socket while parked in the bridge-offline state, where there is no SSE
  /// stream to surface the drop.
  Stream<void> get onSocketClosed => _socketClosedController.stream;

  /// Connects and authenticates to the relay. Returns normally whether or not a
  /// bridge is present — inspect [isConnected] afterwards: true means the E2E
  /// session with a bridge is established; false means the socket is held open
  /// but no bridge is in the account group yet (the relay pushes a
  /// bridge_connected control frame when one appears). Throws only on a genuine
  /// connection failure.
  Future<void> connect() async {
    if (_disposed) {
      throw StateError("RelayClient is disposed");
    }
    if (_connectionState == RelayClientConnectionState.connected) {
      return;
    }
    if (_connectionState == RelayClientConnectionState.connecting) {
      throw StateError("RelayClient is already connecting");
    }

    _connectionState = RelayClientConnectionState.connecting;
    _didResume = false;
    _lastCloseCode = null;
    _pendingHandshakeFrame = null;
    _lastBridgeStatus = null;
    _reportedBridgeId = null;
    final uri = Uri.parse("wss://$relayHost/ws");

    try {
      _channel = _channelConnector(uri);
      final channel = _channel;
      if (channel == null) {
        throw StateError("Failed to create relay WebSocket channel");
      }
      unawaited(
        channel.sink.done.catchError((Object error, StackTrace stackTrace) {
          logw("WebSocket sink closed with error (suppressed)", error, stackTrace);
        }),
      );

      _channelSubscription = channel.stream
          .asyncMap(_onSocketMessage)
          .listen(
            (data) {},
            onError: (Object error, StackTrace stackTrace) {
              loge("Relay socket stream error", error, stackTrace);
              _pendingHandshakeFrame = null;
              final firstBinaryMessage = _firstBinaryMessage;
              if (firstBinaryMessage != null && !firstBinaryMessage.isCompleted) {
                firstBinaryMessage.completeError(error, stackTrace);
              }
              _completeAllPendingWithError(
                RelayResponseLostException(message: "Relay socket stream error: ${error.toString()}"),
              );
            },
            onDone: _onSocketDone,
          );
      // Upgrade failures reach both the stream and `ready`: subscribe first to
      // drain channel closure, then await `ready` so this connect call owns the error.
      await channel.ready.timeout(
        _handshakeTimeout,
        onTimeout: () => throw TimeoutException(
          "Timed out waiting for relay WebSocket upgrade",
          _handshakeTimeout,
        ),
      );
      if (_disposed) return;
      _firstBinaryMessage = Completer<Uint8List>();

      // Auth token is sent before E2EE is established. This is intentional:
      // the relay requires a valid JWT to authenticate the WebSocket connection
      // and route it to the correct account group. Transport-level encryption
      // is provided by WSS (TLS). The relay cannot read E2EE application data.
      final token = authToken;
      if (token != null && token.isNotEmpty) {
        // For a phone, bridgeId names the computer to reach; null follows the
        // account's most recently connected bridge.
        final authMessage = RelayMessage.auth(
          token: token,
          role: RelayProtocol.rolePhone,
          bridgeId: bridgeId,
          connectionNotificationPolicy: null,
        );
        channel.sink.add(jsonEncode(authMessage.toJson()));
        logd("Relay auth message sent");
      }

      // Attempt resume with a stored room key before falling back to full DH exchange.
      final storedRoomKeyBytes = await _roomKeyStorage.getRoomKey();
      if (storedRoomKeyBytes != null) {
        final resumed = await _tryResume(storedRoomKeyBytes);
        if (resumed) {
          if (_disposed) return;
          _connectionState = RelayClientConnectionState.connected;
          _didResume = true;
          logd("Relay resumed with stored room key");
          return;
        }
        // Resume failed (rekey_required or decryption error); room key was cleared.
        // Reset the completer so the DH flow can capture the bridge's response.
        _firstBinaryMessage = Completer<Uint8List>();
      }

      // Fresh DH key exchange to obtain the room key from the bridge.
      await _performKeyExchange();

      if (_disposed) {
        return;
      }

      _connectionState = RelayClientConnectionState.connected;
      logd("Relay key exchange complete, room key persisted");
      return;
    } on _BridgeOfflineDuringHandshake {
      // The relay authenticated us and is holding the socket open, but no bridge
      // is in the account group yet, so the E2E key exchange cannot complete.
      // Keep the socket alive (do NOT tear it down): the transport state stays
      // `connected`, but with no session encryptor [isConnected] is false, so
      // ConnectionService parks in ConnectionBridgeOffline and the relay's
      // bridge_connected control frame drives recovery when a bridge appears.
      if (_disposed) return;
      _connectionState = RelayClientConnectionState.connected;
      // Clear the handshake completer: nothing awaits it while parked, and
      // recovery builds a fresh RelayClient, so it is never reused. Leaving it
      // armed would let a later bridge_disconnected or socket-close complete an
      // unobserved future, surfacing as an uncaught async error.
      _firstBinaryMessage = null;
      _pendingHandshakeFrame = null;
      logd("Relay connected but bridge is offline — holding socket open");
      return;
    } catch (error, stackTrace) {
      if (_disposed) return;
      loge("Failed to connect relay client", error, stackTrace);
      await _teardownChannelOnly();
      _connectionState = RelayClientConnectionState.disconnected;
      rethrow;
    }
  }

  /// Tries to resume the session using [storedRoomKeyBytes].
  /// Returns true if the bridge acknowledged the resume.
  /// Returns false and clears the stored key if a fresh key exchange is required.
  Future<bool> _tryResume(Uint8List storedRoomKeyBytes) async {
    try {
      final roomKeySecret = SecretKey(storedRoomKeyBytes.toList());
      final resumeEncryptor = _cryptoService.createSessionEncryptor(roomKeySecret);

      // Send encrypted resume message — binary frame, relay forwards to bridge.
      await _sendEncryptedMessageWithEncryptor(const RelayMessage.resume(), resumeEncryptor);

      final firstBinaryMessage = _firstBinaryMessage;
      if (firstBinaryMessage == null) {
        throw StateError("Binary message completer is null before resume");
      }
      final responseBytes = await firstBinaryMessage.future.timeout(
        _handshakeTimeout,
        onTimeout: () {
          throw TimeoutException("Timed out waiting for relay resume response", _handshakeTimeout);
        },
      );

      if (responseBytes.isEmpty) {
        throw const FormatException("Empty resume response from relay");
      }

      if (responseBytes.first == _messageVersion) {
        // Encrypted response — decrypt with room key and expect resume_ack.
        final responseMsg = await _decryptRelayMessage(responseBytes, resumeEncryptor);
        if (responseMsg is RelayResumeAck) {
          _sessionEncryptor = resumeEncryptor;
          return true;
        }
        throw StateError("Expected resume_ack, got ${responseMsg.runtimeType.toString()}");
      }

      if (responseBytes.first == RelayProtocol.jsonStartByte) {
        // Plaintext JSON from bridge — expect rekey_required.
        final decoded = jsonDecodeMap(utf8.decode(responseBytes));
        final msg = RelayMessage.fromJson(decoded);
        if (msg is RelayRekeyRequired) {
          logd("Relay rekey_required received, clearing stored room key");
          await _roomKeyStorage.clearRoomKey();
          return false;
        }
        throw StateError("Unexpected plaintext message during resume: ${msg.runtimeType.toString()}");
      }

      throw FormatException(
        "Unexpected first byte in resume response: 0x${responseBytes.first.toRadixString(16)}",
      );
    } on _BridgeOfflineDuringHandshake {
      // The bridge is offline (not a resume failure). Preserve the stored room
      // key — a later resume against the returning bridge may still succeed —
      // and let connect() resolve into the bridge-absent outcome.
      rethrow;
    } catch (error, stackTrace) {
      _pendingHandshakeFrame = null;
      loge("Resume failed, clearing room key and falling back to DH key exchange", error, stackTrace);
      await _roomKeyStorage.clearRoomKey();
      return false;
    }
  }

  /// Performs the initial DH key exchange with the bridge to receive the room key.
  Future<void> _performKeyExchange() async {
    final channel = _channel;
    if (channel == null) {
      throw StateError("WebSocket channel is null — connection was lost before key exchange");
    }
    final completer = _firstBinaryMessage;
    if (completer == null) {
      throw StateError("Binary message completer is null — connection was lost before key exchange");
    }

    final localKeyPair = await _cryptoService.generateKeyPair();
    final localPublicKey = await localKeyPair.extractPublicKey();
    final encodedPublicKey = await _cryptoService.encodePublicKey(localPublicKey);

    // Key exchange is sent as a binary frame (UTF-8 JSON bytes).
    // Text frames from phones are silently dropped by the relay phone handler.
    final keyExchange = RelayMessage.keyExchange(publicKey: encodedPublicKey, deviceKey: null, signature: null);
    final keyExchangeFrame = utf8.encode(jsonEncode(keyExchange.toJson()));
    _pendingHandshakeFrame = keyExchangeFrame;
    channel.sink.add(keyExchangeFrame);

    final firstEncryptedMessage = await completer.future.timeout(
      const Duration(seconds: 15),
      onTimeout: () => throw TimeoutException(
        "Bridge did not respond to key exchange within 15 seconds",
      ),
    );

    const x25519KeyLength = 32;
    if (firstEncryptedMessage.length < x25519KeyLength + 2) {
      throw FormatException(
        "Key exchange response too short: ${firstEncryptedMessage.length} bytes",
      );
    }
    final bridgePublicKeyBytes = firstEncryptedMessage.sublist(0, x25519KeyLength);
    final encryptedFrame = firstEncryptedMessage.sublist(x25519KeyLength);

    final peerPublicKey = _cryptoService.decodePublicKeyFromBytes(bridgePublicKeyBytes);
    final sharedSecret = await _cryptoService.deriveSharedSecret(localKeyPair, peerPublicKey: peerPublicKey);
    final encryptionKey = await _cryptoService.deriveEncryptionKey(sharedSecret);
    final ephemeralEncryptor = _cryptoService.createSessionEncryptor(encryptionKey);

    final readyMessage = await _decryptRelayMessage(encryptedFrame, ephemeralEncryptor);
    if (readyMessage is! RelayReady) {
      throw StateError("Expected ready message after key exchange, got ${readyMessage.runtimeType.toString()}");
    }

    // The ready message delivers the bridge's public key (confirmation) and the
    // shared room key. All subsequent sessions use the room key — the ephemeral
    // DH key is discarded after this point.
    final roomKeyBytes = base64Url.decode(base64Url.normalize(readyMessage.roomKey));
    if (roomKeyBytes.length != 32) {
      throw FormatException(
        "Invalid room key length: expected 32 bytes, got ${roomKeyBytes.length}",
      );
    }

    final roomKeyUint8 = Uint8List.fromList(roomKeyBytes);
    await _roomKeyStorage.saveRoomKey(roomKeyUint8);

    // Switch to room key for all subsequent messages.
    final roomKeySecret = SecretKey(roomKeyBytes);
    _sessionEncryptor = _cryptoService.createSessionEncryptor(roomKeySecret);
  }

  Future<RelayResponse> sendRequest({required RelayRequest request, required Duration timeout}) async {
    if (!isConnected || _sessionEncryptor == null || _channel == null) {
      throw StateError("RelayClient is not connected");
    }

    try {
      final prepared = await _prepareEncryptedMessage(request);
      final completer = Completer<RelayResponse>();
      _pendingRequests[request.id] = completer;
      _sendPreparedMessage(prepared);

      return await completer.future.timeout(
        timeout,
        onTimeout: () {
          _pendingRequests.remove(request.id);
          throw TimeoutException(
            "Relay request timed out: ${request.method} ${request.path}",
            timeout,
          );
        },
      );
    } catch (error, stackTrace) {
      _pendingRequests.remove(request.id);
      // Typed post-dispatch response losses are preserved by the transport and
      // surfaced as an explicit uncertain outcome; the rethrow is their
      // report, so only log genuinely unclassified failures here.
      if (error is! TimeoutException && error is! RelayResponseLostException) {
        loge("Failed to send relay request ${request.id}", error, stackTrace);
      }
      rethrow;
    }
  }

  Stream<RelaySseEvent> subscribeSse(String path) {
    if (!isConnected || _sessionEncryptor == null) {
      throw StateError("RelayClient is not connected");
    }

    final previousController = _sseController;
    if (previousController != null && !previousController.isClosed) {
      unawaited(
        _sendSseControlMessage(
          message: const RelayMessage.sseUnsubscribe(),
          context: "replacing subscription",
        ),
      );
      unawaited(previousController.close());
    }

    final controller = StreamController<RelaySseEvent>.broadcast();
    _sseController = controller;
    unawaited(
      _sendSseControlMessage(
        message: RelayMessage.sseSubscribe(
          path: path,
          attachmentDelivery: MessageAttachmentDelivery.storedReference,
          acceptsDeflatedEvents: true,
        ),
        context: "subscribing to $path",
      ),
    );
    return controller.stream;
  }

  /// Declares to the bridge which session this phone is currently viewing
  /// ([sessionId] == null when viewing nothing). Fire-and-forget control
  /// message; no-op when not connected.
  Future<void> sendSessionView({required String? sessionId}) async {
    if (!isConnected || _sessionEncryptor == null) return;
    try {
      await _sendEncryptedMessage(RelayMessage.sessionView(sessionId: sessionId));
    } on Object catch (error, stackTrace) {
      logw("sendSessionView failed: disconnect race", error, stackTrace);
    }
  }

  /// Reports that this exact app surface restored an E2E bridge connection.
  /// Plaintext metadata is bounded to the notification device ID; failures do
  /// not alter transport state.
  void sendBridgeConnectionObserved({required String deviceId}) {
    if (!isConnected) return;
    final channel = _channel;
    if (channel == null) return;
    try {
      channel.sink.add(jsonEncode(RelayMessage.bridgeConnectionObserved(deviceId: deviceId).toJson()));
    } on Object catch (error, stackTrace) {
      logw("Failed to report observed bridge connection", error, stackTrace);
    }
  }

  Future<void> disconnect() async {
    if (_disposed) {
      return;
    }

    _disposed = true;
    _connectionState = RelayClientConnectionState.disconnecting;

    // Socket teardown releases the bridge's SSE subscription through
    // phone_disconnected; encrypted messages are no longer valid after disposal.
    await _teardownChannelOnly();
    await _closeSseController();
    await _closeBridgeStatusController();
    await _closeController(controller: _bridgePresenceController, context: "relay bridge presence");
    await _closeSocketClosedController();
    _completeAllPendingWithError(const RelayResponseLostException(message: "Relay disconnected"));
    _sessionEncryptor = null;
    _connectionState = RelayClientConnectionState.disconnected;
  }

  // ignore: no_slop_linter/prefer_specific_type
  Future<void> _onSocketMessage(Object? message) async {
    if (_disposed) {
      return;
    }

    if (message is String) {
      _onTextFrame(message);
      return;
    }

    final bytes = _toBytes(message);
    if (bytes == null) {
      logw("Unsupported relay frame type: ${message.runtimeType.toString()}");
      return;
    }

    final encryptor = _sessionEncryptor;
    if (encryptor == null) {
      if (_firstBinaryMessage case final completer? when !completer.isCompleted) {
        _pendingHandshakeFrame = null;
        completer.complete(bytes);
      } else {
        logw("Received extra binary frame before relay key exchange completion");
      }
      return;
    }

    try {
      final relayMessage = await _decryptRelayMessage(bytes, encryptor);
      if (_disposed) return;

      if (relayMessage case final RelayResponse response) {
        final completer = _pendingRequests.remove(response.id);
        if (completer == null) {
          logw("No pending request for relay response id=${response.id}");
          return;
        }
        if (!completer.isCompleted) {
          completer.complete(response);
        }
        return;
      }

      if (relayMessage case final RelaySseEvent sseEvent) {
        final controller = _sseController;
        if (controller == null || controller.isClosed) {
          logw("Received relay SSE event without an active subscription");
          return;
        }
        controller.add(sseEvent);
        return;
      }

      logw("Unhandled relay message type: ${relayMessage.runtimeType.toString()}");
    } catch (error, stackTrace) {
      loge("Failed to route incoming relay message", error, stackTrace);
    }
  }

  void _onSocketDone() {
    final closeCode = _channel?.closeCode;
    _lastCloseCode = closeCode;

    final firstBinaryMessage = _firstBinaryMessage;
    if (firstBinaryMessage != null && !firstBinaryMessage.isCompleted) {
      _pendingHandshakeFrame = null;
      firstBinaryMessage.completeError(
        StateError("Relay socket closed before key exchange (code=$closeCode)"),
      );
    }

    _sessionEncryptor = null;
    _connectionState = RelayClientConnectionState.disconnected;
    final cutOffRequests = _pendingRequests.values.toList();
    _pendingRequests.clear();
    unawaited(_teardownChannelOnly());
    unawaited(_closeSseController());

    if (RelayCloseCodes.shouldReconnect(closeCode)) {
      logd("Relay socket closed (closeCode=$closeCode), reconnection handled by ConnectionService");
    } else {
      logw("Relay socket closed with terminal closeCode=$closeCode");
    }

    _notifySocketClosed();
    // ConnectionService reports the drop when the SSE stream ends or
    // [onSocketClosed] fires. The requests the close cut off fail only on the
    // next event-loop turn, after that report, so whoever listens for the drop
    // hears of it before any of these requests fails.
    final lost = RelayResponseLostException(message: "Relay socket closed (code=$closeCode)");
    Timer.run(() {
      for (final request in cutOffRequests) {
        request.completeError(lost);
      }
    });
  }

  Future<void> _sendEncryptedMessage(RelayMessage message) async {
    _sendPreparedMessage(await _prepareEncryptedMessage(message));
  }

  Future<void> _sendSseControlMessage({required RelayMessage message, required String context}) async {
    try {
      await _sendEncryptedMessage(message);
    } catch (error, stackTrace) {
      logw("Failed to send relay SSE control message while $context", error, stackTrace);
    }
  }

  Future<({WebSocketChannel channel, SessionEncryptor encryptor, Uint8List payload})> _prepareEncryptedMessage(
    RelayMessage message,
  ) async {
    final channel = _channel;
    final encryptor = _sessionEncryptor;
    if (_disposed || channel == null || encryptor == null) {
      throw StateError("RelayClient is not ready for encrypted messages");
    }

    final jsonBytes = message is RelayRequest
        ? await _boundedJsonEncoder.convert(value: message.toJson())
        : Uint8List.fromList(utf8.encode(jsonEncode(message.toJson())));
    if (_disposed || !identical(_channel, channel) || !identical(_sessionEncryptor, encryptor)) {
      throw StateError("RelayClient disconnected during message serialization");
    }
    if (jsonBytes.length > _maxPlaintextMessageBytes) {
      throw RelayMessageTooLargeException(
        plaintextBytes: jsonBytes.length,
        maxPlaintextBytes: _maxPlaintextMessageBytes,
      );
    }
    final payload = await frame(jsonBytes, encryptor: encryptor);
    if (_disposed || !identical(_channel, channel) || !identical(_sessionEncryptor, encryptor)) {
      throw StateError("RelayClient disconnected during message encryption");
    }
    return (channel: channel, encryptor: encryptor, payload: payload);
  }

  void _sendPreparedMessage(
    ({WebSocketChannel channel, SessionEncryptor encryptor, Uint8List payload}) prepared,
  ) {
    if (!isConnected ||
        _disposed ||
        !identical(_channel, prepared.channel) ||
        !identical(_sessionEncryptor, prepared.encryptor)) {
      throw StateError("RelayClient disconnected before message dispatch");
    }
    prepared.channel.sink.add(prepared.payload);
  }

  void _replayPendingHandshakeFrame() {
    final channel = _channel;
    final frame = _pendingHandshakeFrame;
    final response = _firstBinaryMessage;
    if (_disposed || channel == null || frame == null || response == null || response.isCompleted) {
      return;
    }

    channel.sink.add(frame);
    logd("Relay bridge changed during handshake; resent pending handshake frame");
  }

  /// Sends an encrypted message using the provided [encryptor] instead of
  /// [_sessionEncryptor]. Used during handshake before the session is established.
  // ignore: no_slop_linter/prefer_required_named_parameters, private handshake helper mirrors call sites
  Future<void> _sendEncryptedMessageWithEncryptor(
    RelayMessage message,
    SessionEncryptor encryptor,
  ) async {
    final channel = _channel;
    if (_disposed || channel == null) {
      throw StateError("RelayClient is not ready for encrypted messages");
    }

    final jsonBytes = utf8.encode(jsonEncode(message.toJson()));
    final payload = await frame(jsonBytes, encryptor: encryptor);
    _pendingHandshakeFrame = payload;
    channel.sink.add(payload);
  }

  // ignore: no_slop_linter/prefer_required_named_parameters, private decrypt helper mirrors call sites
  Future<RelayMessage> _decryptRelayMessage(Uint8List message, SessionEncryptor encryptor) async {
    if (message.isEmpty) {
      throw const FormatException("Relay message is empty");
    }

    final decryptedBytes = await unframe(message, encryptor: encryptor);
    if (relayPlaintextDecodesInBackground(plaintext: decryptedBytes)) {
      return await _decodeRelayPlaintextInBackground(plaintext: decryptedBytes);
    }
    return _decodeRelayPlaintext(plaintext: decryptedBytes);
  }

  // ignore: no_slop_linter/prefer_specific_type
  Uint8List? _toBytes(Object? message) {
    if (message is Uint8List) {
      return message;
    }
    if (message is List<int>) {
      return Uint8List.fromList(message);
    }
    if (message is ByteBuffer) {
      return message.asUint8List();
    }
    return null;
  }

  Future<void> _teardownChannelOnly() async {
    try {
      await _channelSubscription?.cancel();
    } catch (error, stackTrace) {
      loge("Failed to cancel relay socket subscription", error, stackTrace);
    }
    _channelSubscription = null;

    final channel = _channel;
    _channel = null;
    try {
      await channel?.sink.close().timeout(
        _channelCloseTimeout,
        onTimeout: () => throw TimeoutException(
          "Timed out closing relay WebSocket channel",
          _channelCloseTimeout,
        ),
      );
    } catch (error, stackTrace) {
      loge("Failed to close relay socket channel", error, stackTrace);
    }
    _firstBinaryMessage = null;
    _pendingHandshakeFrame = null;
    _lastBridgeStatus = null;
  }

  Future<void> _closeSseController() async {
    final controller = _sseController;
    _sseController = null;
    if (controller == null || controller.isClosed) {
      return;
    }

    await _closeController(controller: controller, context: "relay SSE stream");
  }

  Future<void> _closeBridgeStatusController() =>
      _closeController(controller: _bridgeStatusController, context: "relay bridge status");

  Future<void> _closeSocketClosedController() =>
      _closeController(controller: _socketClosedController, context: "relay socket-closed");

  Future<void> _closeController<T>({required StreamController<T> controller, required String context}) async {
    if (controller.isClosed) return;
    try {
      await controller.close();
    } catch (error, stackTrace) {
      loge("Failed to close $context controller", error, stackTrace);
    }
  }

  /// Emitted from [_onSocketDone] when the socket closes unexpectedly. A
  /// deliberate [disconnect] sets [_disposed] first and cancels the stream
  /// subscription, so this never fires for an intentional teardown.
  void _notifySocketClosed() {
    if (_disposed) return;
    if (_socketClosedController.isClosed) return;
    _socketClosedController.add(null);
  }

  /// Handles text frames from the relay. These are plaintext JSON control messages
  /// (not E2EE) sent by the relay itself, e.g. bridge_connected / bridge_disconnected.
  void _onTextFrame(String message) {
    try {
      final decoded = jsonDecodeMap(message);
      switch (RelayNoticeMessage.fromJson(decoded)) {
        case BridgeConnectedMessage(:final bridgeId):
          logd("Relay: bridge $bridgeId came online");
          _reportedBridgeId = bridgeId;
          // The first status describes the bridge present when this phone
          // joined. A later online status is a new bridge relay connection, so
          // replay any handshake frame that the prior connection may have lost.
          final hadKnownBridgeStatus = _lastBridgeStatus != null;
          _lastBridgeStatus = BridgeStatus.online;
          if (hadKnownBridgeStatus) {
            _replayPendingHandshakeFrame();
          }
          _bridgeStatusController.add(BridgeStatus.online);
        case BridgeDisconnectedMessage():
          logd("Relay: bridge went offline");
          _lastBridgeStatus = BridgeStatus.offline;
          final firstBinaryMessage = _firstBinaryMessage;
          if (firstBinaryMessage != null && !firstBinaryMessage.isCompleted) {
            // Bridge absent during the handshake. Signal a distinct, non-fatal
            // outcome so connect() keeps the socket open and waits for a later
            // bridge_connected instead of tearing the socket down.
            _pendingHandshakeFrame = null;
            firstBinaryMessage.completeError(const _BridgeOfflineDuringHandshake());
          }
          _bridgeStatusController.add(BridgeStatus.offline);
        case final BridgePresenceMessage presence:
          logd("Relay: bridge ${presence.bridgeId} presence online=${presence.online}");
          _bridgePresenceController.add(presence);
        case UnknownRelayNoticeMessage():
          logw("Relay: unknown text frame type: ${decoded["type"].toString()}");
      }
    } catch (error, stackTrace) {
      loge("Failed to parse relay text frame", error, stackTrace);
    }
  }

  void _completeAllPendingWithError(Object error) {
    final pending = Map<String, Completer<RelayResponse>>.from(_pendingRequests);
    _pendingRequests.clear();

    for (final entry in pending.entries) {
      if (!entry.value.isCompleted) {
        entry.value.completeError(error);
      }
    }
  }
}

/// Internal signal that the relay reported the bridge offline during the
/// initial handshake (no bridge in the account group yet). Distinct from a
/// fatal connection error so [RelayClient.connect] returns with
/// [RelayClient.isConnected] false and keeps the socket open instead of
/// tearing it down.
class const _BridgeOfflineDuringHandshake() implements Exception;

/// A request frame was sent (or may have been sent) but its response can no
/// longer arrive because the relay connection ended. Callers must treat the
/// outcome as uncertain rather than as proof the request never executed.
final class const RelayResponseLostException({required final String message}) implements Exception {
  @override
  String toString() => message;
}

/// Whether decrypted relay [plaintext] decodes on a short-lived isolate:
/// when it may hold about 256 KB of JSON or more. Measured AOT on macOS,
/// decoding costs the calling isolate about 11 ms per MB of JSON, so 256 KB
/// is about 3 ms, while the isolate adds about 2 ms of latency and blocks
/// nothing. Plain plaintext is judged by its own length. Deflated plaintext
/// uses a far smaller floor because transcript JSON compresses up to about
/// 60x: 2 KB covers 256 KB of JSON at up to 128x.
@visibleForTesting
bool relayPlaintextDecodesInBackground({required List<int> plaintext}) =>
    plaintext.length >= (_isDeflated(plaintext: plaintext) ? 2 * 1024 : 256 * 1024);

RelayMessage _decodeRelayPlaintext({required List<int> plaintext}) =>
    RelayMessage.fromJson(jsonDecodeMap(utf8.decode(_inflateIfDeflated(plaintext: plaintext))));

/// Top level so the isolate's closure captures only [plaintext], never the
/// client or its encryptor.
Future<RelayMessage> _decodeRelayPlaintextInBackground({required List<int> plaintext}) =>
    Isolate.run(() => _decodeRelayPlaintext(plaintext: plaintext));

/// A response to a request that set `acceptsDeflatedResponse`, or an event of
/// a subscription that set `acceptsDeflatedEvents`, may start with
/// [RelayProtocol.deflatedPlaintextMarker], followed by a raw deflate stream
/// of the JSON. Any other plaintext is the JSON itself.
List<int> _inflateIfDeflated({required List<int> plaintext}) {
  if (_isDeflated(plaintext: plaintext)) {
    return ZLibDecoder(raw: true).convert(plaintext.sublist(1));
  }
  return plaintext;
}

bool _isDeflated({required List<int> plaintext}) =>
    plaintext.isNotEmpty && plaintext.first == RelayProtocol.deflatedPlaintextMarker;
