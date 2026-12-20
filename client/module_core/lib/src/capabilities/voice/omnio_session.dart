import "dart:async";
import "dart:convert";

import "package:sesori_shared/sesori_shared.dart" show FailureReporter;

import "../../logging/logging.dart";
import "../../platform/omnio_transport.dart";
import "../../platform/voice_capture.dart";
import "omnio_protocol.dart";

/// One joined Omnio interaction, in typed messages. A message this client
/// can't use, malformed or of a type Soniox added later, is reported and
/// dropped here.
class OmnioSession({
  required final OmnioConnection _connection,
  required final FailureReporter _failureReporter,
  required final VoiceCapture _voiceCapture,
}) {
  bool _closed = false;

  /// Omnio's messages. It closes when the connection closes, from either side.
  late final Stream<OmnioServerMessage> messages = _connection.messages
      .map(_parse)
      .where((message) => message != null)
      .cast<OmnioServerMessage>();

  /// Sends [message]. A failed send is logged: the conversation goes on, and
  /// a lost connection ends it through [messages].
  void send({required OmnioClientMessage message}) {
    try {
      _connection.send(message: jsonEncode(message.toJson()));
    } on Object catch (error, stackTrace) {
      logw("Omnio voice: sending ${message.runtimeType} failed", error, stackTrace);
    }
  }

  /// Closes the connection and hands the audio session back to dictation.
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    await _connection.close();
    try {
      await _voiceCapture.prewarm();
    } on Object catch (error, stackTrace) {
      logw("Omnio voice: restoring the dictation audio session failed", error, stackTrace);
    }
  }

  OmnioServerMessage? _parse(String text) {
    final OmnioServerMessage message;
    try {
      message = OmnioServerMessage.parse(text: text);
    } on FormatException catch (error, stackTrace) {
      _report(error: error, stackTrace: stackTrace, identifier: "omnio_message_malformed", detail: null);
      return null;
    }
    if (message case OmnioUnknownMessage(:final $type)) {
      _report(
        error: FormatException("Unknown Omnio message type: ${$type}"),
        stackTrace: StackTrace.current,
        identifier: "omnio_message_unknown",
        detail: $type,
      );
      return null;
    }
    return message;
  }

  void _report({
    required Object error,
    required StackTrace stackTrace,
    required String identifier,
    required String? detail,
  }) {
    loge("Omnio voice: unusable Omnio message", error, stackTrace);
    unawaited(
      _failureReporter
          .recordFailure(
            error: error,
            stackTrace: stackTrace,
            uniqueIdentifier: identifier,
            fatal: false,
            reason: "Unusable Omnio message",
            information: [?detail],
          )
          .catchError((Object error, StackTrace stackTrace) {
            logw("Failed to record an unusable Omnio message", error, stackTrace);
          }),
    );
  }
}
