import "dart:async";

import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_persistence/sesori_persistence.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../api/session_api.dart";
import "../../foundation/persistence/persistence_keys.dart";
import "../../logging/logging.dart";
import "../../platform/omnio_transport.dart";
import "../server_connection/request_computer.dart";
import "omnio_api.dart";
import "omnio_primer.dart";
import "omnio_session.dart";

/// How many transcript messages the primer is chosen from. Tool-only turns
/// carry no text, so this reads more than the primer keeps.
const int _primerSourceMessages = 20;

/// The Omnio voice test's data: whether the account may use it, the local
/// developer switch, the chat primer, the interaction the auth server creates
/// and the connection to it. Only the phone resolves it: the desktop app
/// registers no [OmnioTransport].
@lazySingleton
class OmnioRepository({
  required final OmnioApi _api,
  required final SessionApi _sessionApi,
  required final PersisterRepository _persister,
  required final OmnioTransport _transport,
  required final FailureReporter _failureReporter,
}) {
  final StreamController<bool> _switchChanges = StreamController<bool>.broadcast();

  /// Whether the auth server lets this account use the voice test. A failed
  /// check counts as not allowed: the switch then stays hidden.
  Future<bool> isAllowed() async {
    switch (await _api.access()) {
      case SuccessResponse(:final data):
        return data.allowed;
      case ErrorResponse(:final error):
        logw("Omnio voice access check failed", error);
        return false;
    }
  }

  /// The switch's stored value first, then every change.
  Stream<bool> watchEnabled() async* {
    yield await _persister.readBoolOrDefault(key: BoolPreferenceKey.voiceOmnioEnabled, defaultValue: false);
    yield* _switchChanges.stream;
  }

  Future<void> setEnabled({required bool enabled}) async {
    _switchChanges.add(enabled);
    try {
      await _persister.writeBool(key: BoolPreferenceKey.voiceOmnioEnabled, value: enabled);
    } on Object catch (error, stackTrace) {
      logw("Failed to persist the Omnio voice switch", error, stackTrace);
    }
  }

  /// The primer for [sessionId]'s chat, from the bridge's stored transcript.
  /// Throws the [ApiError] when the bridge can't serve it.
  Future<List<OmnioPrimerMessage>> readPrimer({required String sessionId}) async {
    final response = await _sessionApi.getMessages(
      computer: const ConnectedComputer(),
      sessionId: sessionId,
      limit: _primerSourceMessages,
      before: null,
      storedOnly: true,
    );
    return switch (response) {
      SuccessResponse(:final data) => buildOmnioPrimer(messages: data.messages),
      ErrorResponse(:final error) => throw error,
    };
  }

  /// Has the auth server create an interaction seeded with [primer]. Throws
  /// the [ApiError] when it refuses or fails.
  Future<OmnioInteractionResponse> createInteraction({required List<OmnioPrimerMessage> primer}) async {
    final response = await _api.createInteraction(request: OmnioInteractionRequest(primer: primer));
    return switch (response) {
      SuccessResponse(:final data) => data,
      ErrorResponse(:final error) => throw error,
    };
  }

  /// Joins [interaction]. Its temporary key admits one connection, so a
  /// retry needs a new interaction. Throws an [OmnioConnectException] when the
  /// connection fails, and [OmnioConnectCancelled] once [cancel] fires.
  Future<OmnioSession> connect({
    required OmnioInteractionResponse interaction,
    required OmnioConnectCancel cancel,
  }) async {
    final connection = await _transport.connect(
      webrtcUrl: interaction.webrtcUrl,
      iceServers: interaction.iceServers,
      tempApiKey: interaction.tempApiKey,
      cancel: cancel,
    );
    return OmnioSession(connection: connection, failureReporter: _failureReporter);
  }
}
