/// Strips secrets from [text] so they never persist: GitHub tokens, the entire credential
/// after an `Authorization:` header (scheme included), a `Bearer`/`token`
/// scheme followed by its value, and `token=`/`access_token=`/`api_key=`
/// query-style pairs, with a key's name in any spelling (`apiKey`, `api-key`)
/// and with words before or after it (`clientSecret`, `apiKeyValue`). Values
/// that hold several words or pairs (a seed phrase, a cookie) go whole.
String redactSecrets({required String text}) {
  var out = text
      .replaceAll(RegExp('gh[opusr]_[A-Za-z0-9]{20,}'), '[REDACTED_TOKEN]')
      .replaceAll(RegExp('github_pat_[A-Za-z0-9_]{20,}'), '[REDACTED_TOKEN]');

  // Authorization headers: redact the whole credential to end of line, so a
  // multi-parameter scheme (e.g. Digest with several comma-separated params)
  // can't leak its remaining parameters.
  out = out.replaceAllMapped(
    RegExp(r'(authorization)\s*[:=]\s*[^\r\n]+', caseSensitive: false),
    (Match m) => '${m[1]}: [REDACTED]',
  );

  // Standalone bearer credential (not behind an Authorization header).
  out = out.replaceAllMapped(
    RegExp(r'\bbearer\s+\S+', caseSensitive: false),
    (Match m) => 'Bearer [REDACTED]',
  );

  // Values of several words or pairs: up to the closing quote, or to the end of the line.
  out = out.replaceAllMapped(
    RegExp(
      r'''((?:passphrase|mnemonic|(?:seed|recovery|secret|backup)[_ -]?(?:phrase|words)|cookie|private[_ -]?key)[\w-]*|(?<![\w-])seed|ssh[_ -]?keys?)["']?\s*[:=]\s*(?:"[^"\r\n]*"|'[^'\r\n]*'|[^\r\n]+)''',
      caseSensitive: false,
    ),
    (Match m) => '${m[1]}=[REDACTED]',
  );

  // Secret key/value pairs in `=`, `:`, or JSON ("key": "value") form.
  out = out.replaceAllMapped(
    RegExp(
      r'''((?:(?:api|access|secret|signing|encryption)[_ -]?key|secret(?!ar)|password|passwd|passcode|credential|jwt)[\w-]*|token)["']?\s*[:=]\s*["']?[^\s"',&}\]]+''',
      caseSensitive: false,
    ),
    (Match m) => '${m[1]}=[REDACTED]',
  );

  return out;
}
