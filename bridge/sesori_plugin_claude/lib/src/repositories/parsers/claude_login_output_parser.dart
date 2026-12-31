import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart";

import "../../models/claude_authentication_exception.dart";

/// What one stdout line of `claude auth login` says about the sign-in URL.
sealed class const ClaudeLoginOutput();

/// The line has no HTTPS token.
final class const ClaudeLoginOutputNone() extends ClaudeLoginOutput;

final class const ClaudeLoginOutputUrl({required final Uri authorizationUri}) extends ClaudeLoginOutput;

/// The line has an HTTPS token that is too long or has no parsable host. Only
/// its length is kept, so logs never carry the token.
final class const ClaudeLoginOutputInvalidUrl({required final int length}) extends ClaudeLoginOutput;

/// Finds the sign-in URL in `claude auth login` output.
///
/// The CLI wraps the URL in an OSC 8 terminal hyperlink, so escape sequences
/// are removed before the first HTTPS token is read. Prose is ignored, so
/// wording changes across CLI versions do not matter.
final class const ClaudeLoginOutputParser() {
  static const int maxUrlLength = 16384;

  static final RegExp _httpsToken = RegExp(r"https://\S+");
  static final RegExp _oauthToken = RegExp("sk-ant-oat([0-9]+)-[A-Za-z0-9_-]+");
  static final RegExp _tokenCharacters = RegExp(r"^[A-Za-z0-9_-]+$");

  ClaudeLoginOutput parseLine({required String line}) {
    final token = _httpsToken.firstMatch(stripAnsi(value: line))?.group(0);
    if (token == null) return const ClaudeLoginOutputNone();
    final uri = token.length > maxUrlLength ? null : Uri.tryParse(token);
    if (uri == null || uri.host.isEmpty) {
      return ClaudeLoginOutputInvalidUrl(length: token.length);
    }
    return ClaudeLoginOutputUrl(authorizationUri: uri);
  }

  /// The `claude setup-token` OAuth token on [line], or null. Only its prefix
  /// is matched, so the surrounding wording may change freely. Throws
  /// [ClaudeAuthenticationException] for a token form this build does not know.
  String? parseOAuthToken({required String line}) {
    final match = _oauthToken.firstMatch(stripAnsi(value: line));
    if (match == null) return null;
    return switch (match.group(1)) {
      "01" || "02" => match.group(0),
      _ => throw ClaudeAuthenticationException(
        message: "Claude Code printed a sign-in token of a form this Sesori version does not know",
      ),
    };
  }

  /// [line] as the rest of a wrapped token, or null when it holds anything
  /// else, a blank line included.
  String? parseTokenContinuation({required String line}) {
    final trimmed = stripAnsi(value: line).trim();
    return _tokenCharacters.hasMatch(trimmed) ? trimmed : null;
  }

  /// Whether [line] shows nothing. A terminal ends each row with "\r\r\n",
  /// which line splitting reads as an extra blank line after every row.
  bool isBlank({required String line}) => stripAnsi(value: line).trim().isEmpty;

  /// [line] without escape sequences, HTTPS tokens or OAuth tokens, for local
  /// logs.
  String redactLine({required String line}) =>
      stripAnsi(value: line).replaceAll(_httpsToken, "<url>").replaceAll(_oauthToken, "<token>");
}
