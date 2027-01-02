/// Wire protocol constants shared with relay and bridge.
abstract final class RelayProtocol() {
  // Auth message fields
  static const typeAuth = "auth";
  static const rolePhone = "phone";

  // Payload type detection
  static const int versionByte = 0x01;
  static const int jsonStartByte = 0x7B;

  /// First byte of a decrypted plaintext that holds a deflated message.
  ///
  /// The layout is this marker followed by a raw deflate stream (no zlib
  /// header) of the UTF-8 JSON message. A plain plaintext always starts with
  /// [jsonStartByte], so the reader needs no other signal. The bridge uses it
  /// only when the app asked: for a response to a `RelayRequest` whose
  /// `acceptsDeflatedResponse` is true, and for every event of an SSE
  /// subscription whose `acceptsDeflatedEvents` is true. The outer frame and
  /// [versionByte] are unchanged.
  static const int deflatedPlaintextMarker = 0x00;

  /// Relay WebSocket messages are capped at 64 MiB by the relay server.
  static const int maxMessageBytes = 64 * 1024 * 1024;

  /// One protocol-version byte, a 24-byte XChaCha20 nonce, and a 16-byte tag.
  static const int encryptedMessageOverheadBytes = 1 + 24 + 16;
  static const int maxPlaintextMessageBytes = maxMessageBytes - encryptedMessageOverheadBytes;
}

/// Sesori Desktop sets this to `1` for its bridge when it could not read the
/// user's shell profile, or only its PATH, so a variable the user exports there
/// may be missing.
// COMPATIBILITY 2027-01-02 (v2.0.4): older Desktop versions never set it.
const String shellEnvironmentIncompleteVariable = "SESORI_SHELL_ENVIRONMENT_INCOMPLETE";
