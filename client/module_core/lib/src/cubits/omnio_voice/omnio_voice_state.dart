import "../../capabilities/voice/omnio_protocol.dart";

/// Where one Omnio voice session stands.
sealed class const OmnioVoiceState();

/// Not started yet.
final class const OmnioVoiceIdle() extends OmnioVoiceState;

/// Reading the chat, creating the interaction and connecting to it.
final class const OmnioVoiceConnecting() extends OmnioVoiceState;

/// The conversation runs. [caption] is what Omnio is saying, or last said;
/// null before it first speaks, or when the user heard none of a cut-off
/// reply.
final class const OmnioVoiceLive({required final String? caption}) extends OmnioVoiceState;

/// The session is over, for [endReason].
final class const OmnioVoiceEnded({
  required final OmnioVoiceMetrics metrics,
  required final OmnioVoiceEndReason endReason,
}) extends OmnioVoiceState;

/// Timings from the voice tap, for the latency test. A step the session never
/// reached is null.
final class const OmnioVoiceMetrics({
  /// Reading the chat primer from the bridge.
  required final Duration? primerFetch,

  /// Until the auth server returned the interaction.
  required final Duration? interactionCreated,

  /// Until Omnio sent `interaction_ready`.
  required final Duration? ready,
});

/// Why a voice session ended.
sealed class const OmnioVoiceEndReason();

/// Omnio ended the interaction, for [reason]. A stop the user asked for ends
/// as [OmnioEndReason.clientStop].
final class const OmnioVoiceInteractionEnded({required final OmnioEndReason reason}) extends OmnioVoiceEndReason;

/// Omnio reported a fatal [errorType] and closed the connection.
final class const OmnioVoiceServerError({required final String errorType}) extends OmnioVoiceEndReason;

/// The auth server refused or failed to create the interaction.
final class const OmnioVoiceCreateFailed() extends OmnioVoiceEndReason;

/// The peer connection could not be set up.
final class const OmnioVoiceConnectFailed() extends OmnioVoiceEndReason;

/// Omnio did not confirm a stop in time, so the app closed the connection.
final class const OmnioVoiceStopUnconfirmed() extends OmnioVoiceEndReason;

/// The connection closed without Omnio saying why.
final class const OmnioVoiceConnectionLost() extends OmnioVoiceEndReason;

/// The app left the screen, so the call ended rather than keep the
/// microphone open unseen.
final class const OmnioVoiceBackgrounded() extends OmnioVoiceEndReason;

/// The connection opened but Omnio never sent `interaction_ready`.
final class const OmnioVoiceReadyTimeout() extends OmnioVoiceEndReason;
