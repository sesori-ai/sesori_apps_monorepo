/// Strips secrets from [text] so they never persist: GitHub tokens, the entire credential
/// after an `Authorization:` header (scheme included), a `Bearer`/`token`
/// scheme followed by its value, and `token=`/`access_token=`/`api_key=`
/// query-style pairs, with a key's name in any spelling (`apiKey`, `api-key`)
/// and with words before or after it (`clientSecret`, `apiKeyValue`). Values
/// that hold several words or pairs (a seed phrase, a cookie) go whole. So does
/// the value after a command-line option with such a name.
String redactSecrets({required String text}) {
  var out = text
      // A private key's block goes first, whatever name it has.
      .replaceAll(RegExp(r'-----BEGIN [A-Z ]*PRIVATE KEY[\s\S]*?(?:-----END [A-Z ]*-----|$)'), '[REDACTED]')
      .replaceAll(RegExp('gh[opusr]_[A-Za-z0-9]{20,}'), '[REDACTED_TOKEN]')
      .replaceAll(RegExp('github_pat_[A-Za-z0-9_]{20,}'), '[REDACTED_TOKEN]');

  // Authorization headers: redact the whole credential to end of line, so a
  // multi-parameter scheme (e.g. Digest with several comma-separated params)
  // can't leak its remaining parameters.
  out = out.replaceAllMapped(
    RegExp(r'''(authorization)\\*["']?\s*[:=]\s*[^\r\n]+''', caseSensitive: false),
    (Match m) => '${m[1]}: [REDACTED]',
  );

  // Standalone bearer credential (not behind an Authorization header).
  out = out.replaceAllMapped(
    RegExp(r'\bbearer\s+\S+', caseSensitive: false),
    (Match m) => 'Bearer [REDACTED]',
  );

  // Values of several words or pairs: an unquoted one goes to the end of the line,
  // and on through indented lines that start no pair of their own.
  out = out.replaceAllMapped(
    RegExp('$_wholeValueName$_separator(?:$_enclosedValue|$_unquotedLines)', caseSensitive: false),
    (Match m) => '${m[1]}=[REDACTED]',
  );

  // Secret key/value pairs in `=`, `:`, or JSON ("key": "value") form.
  out = out.replaceAllMapped(
    RegExp(
      '$_singleValueName$_separator(?:$_enclosedValue|[{\\[][^\\r\\n]*|["\']?[^\\s"\',&}\\]]+)',
      caseSensitive: false,
    ),
    (Match m) => '${m[1]}=[REDACTED]',
  );

  // Command-line options followed by their value (`--name value`), also as a list.
  out = out.replaceAllMapped(
    RegExp('$_optionName$_optionSeparator(?:$_enclosedValue|$_optionValue)', caseSensitive: false),
    (Match m) => '${m[1]} [REDACTED]',
  );

  return out;
}

/// The rest of a name after the matched word, limited to keep long text fast.
const _nameEnd = r'[\w-]{0,40}';

const _wholeValueName =
    r'((?:passphrase|password|passwd|passcode|mnemonic|cookie(?!s:\s\d+\sstored)|private[_\s-]{0,3}key|'
    r'(?:seed|recovery|secret|backup)[_\s-]{0,3}(?:phrase|words))'
    '$_nameEnd|'
    r'(?<![\w-])(?:wallet[_-]?|master[_-]?)?seed|ssh[_\s-]{0,3}keys?)';

const _singleValueName =
    r'((?:(?:api|access|secret|signing|encryption)[_\s-]{0,3}key|secret(?!ar)|credential|jwt)'
    '$_nameEnd|token)';

/// Ends a name, whose closing quote is escaped when JSON is inside a string.
const _separator = r'''\\*["']?\s*[:=][ \t]*''';

const _optionName = '((?<![\\w-])--?[\\w-]{0,40}?(?:$_wholeValueName|$_singleValueName))';

/// Between an option and its value, which can be the next item of a list.
const _optionSeparator = r'''(?:\\*["']?,[ \t]*|[ \t]+)(?!-)''';

const _optionValue = r'''(?:\\[^\r\n]|[^\s"'\\])+''';

/// A value with its own end: quoted, quoted inside a string, a flat object or
/// list, or the lines below the name.
const _enclosedValue =
    r'''"[^"\\]*(?:\\[\s\S][^"\\]*)*"|'[^'\\]*(?:\\[\s\S][^'\\]*)*[']'''
    r'''|\\"(?:[^"\\\r\n]|\\\\(?:\\.|[^\\\r\n]))*\\"'''
    r'''|(?:\{[^{}]*\}|\[[^\[\]]*\])(?=[\x20\t]*(?:[\r\n,;&"'\\}\]]|$))'''
    r'''|(?:[|>][+-]?)?(?:[ \t]*\r?\n)+[^\r\n]+(?:\r?\n[ \t]+[^\r\n]*)*''';

const _unquotedLines = r'[^\r\n]+(?:\r?\n[ \t]+[^\r\n:=]+(?![^\r\n]))*';
