import "issue_report_redaction_context.dart";

/// Removes what could identify the reporter or leak a credential from issue
/// report text. Pure: the bridge runs it when an agent files a draft, and the
/// app runs it again on the final text when the user taps Send.
///
/// Rules apply in this order:
/// 1. Credentials, then email addresses. A known value inside one (a user name
///    in an email address or a URL credential) would otherwise break the
///    pattern and leave the rest of the secret in the text.
/// 2. The context's known values, longest first, so a project root under the
///    home directory becomes `<project-N>` rather than `~/...`, and a host name
///    that contains the user name becomes `<host>`.
/// 3. Any remaining home directory (`/Users/<x>`, `/home/<x>`, `C:\Users\<x>`)
///    becomes `~`.
///
/// Known names (user and host names, project names, remote slugs) match
/// case-insensitively and only as whole words. A name shorter than 3
/// characters, or one of a few common words such as "app" or "dev", is left
/// alone: replacing it would garble ordinary prose, and its paths are still
/// covered by the project root and home rules.
///
/// Placeholders never match a rule, so redacting twice changes nothing.
///
/// Accepted gaps: an unquoted password or key value of fewer than 8
/// characters, or one made only of letters, stays in the text after
/// `password=` (a quoted one is always redacted); so does a credential in a
/// format none of the patterns knows.
class IssueReportRedactor({required IssueReportRedactionContext context}) {
  final List<_Rule> _knownValueRules = _knownValueRulesFor(context: context);

  String redact({required String text}) {
    var redacted = text;
    for (final rule in [..._credentialRules, ..._knownValueRules, ..._homeDirectoryRules]) {
      redacted = redacted.replaceAllMapped(rule.pattern, rule.replace);
    }
    return redacted;
  }
}

typedef _Rule = ({RegExp pattern, String Function(Match match) replace});

const String _secret = "<secret>";

String _replaceWithSecret(Match match) => _secret;

/// A key, token, secret or password name and its `:` or `=`, as group 1.
const String _secretNameAndSeparator =
    r"""\b([A-Za-z0-9_.-]*(?:key|token|secret|password|passwd|pwd)[A-Za-z0-9_-]*["']?[ \t]*[:=][ \t]*)""";

/// A non-empty double- or single-quoted string, as group 2. One cut off before
/// its closing quote, as in a truncated excerpt, runs to the end of the line.
const String _quotedValue = r"""("(?:\\.|[^"\\\r\n])+(?:"|(?=[\r\n])|$)|'(?:\\.|[^'\\\r\n])+(?:'|(?=[\r\n])|$))""";

/// An unquoted run of 8+ characters with a digit or symbol in it.
const String _unquotedSecretLikeValue = r"""(?!["'])(?=[^\s"'<>,;&}\]]*[^A-Za-z\s"'<>,;&}\]])[^\s"'<>,;&}\]]{8,}""";

/// Keeps group 1 and the quotes of the quoted value in group 2.
String _replaceQuotedValueWithSecret(Match match) {
  final quote = match[2]?.substring(0, 1) ?? "";
  return "${match[1] ?? ""}$quote$_secret$quote";
}

final List<_Rule> _credentialRules = [
  // PEM private-key blocks; one cut off before its END line runs to the end.
  (
    pattern: RegExp(r"-----BEGIN [A-Z ]*PRIVATE KEY-----[\s\S]*?(?:-----END [A-Z ]*PRIVATE KEY-----|$)"),
    replace: _replaceWithSecret,
  ),
  // URL credentials: the scheme stays, so the reader still sees a URL.
  (
    pattern: RegExp(r"\b([A-Za-z][A-Za-z0-9+.-]*://)[^\s/:@<>]+:[^\s/@<>]+@"),
    replace: (match) => "${match[1] ?? ""}$_secret@",
  ),
  // Quoted Authorization headers, as in JSON or a dict, whatever the scheme:
  // the value up to its closing quote, so the fields beside it stay.
  (
    pattern: RegExp("""(["'](?:proxy-)?authorization["'][ \t]*[:=][ \t]*)$_quotedValue""", caseSensitive: false),
    replace: _replaceQuotedValueWithSecret,
  ),
  // Other Authorization headers, to the end of the line, whatever the scheme.
  (
    pattern: RegExp(r"\b((?:proxy-)?authorization)[ \t]*[:=][ \t]*[^\r\n]+", caseSensitive: false),
    replace: (match) => "${match[1] ?? ""}: $_secret",
  ),
  // A bearer token has a digit; "bearer" in prose is followed by a word.
  (
    pattern: RegExp(r"\bbearer[ \t]+(?=[A-Za-z0-9._~+/=-]*[0-9])[A-Za-z0-9._~+/=-]{12,}", caseSensitive: false),
    replace: (match) => "Bearer $_secret",
  ),
  // JWTs.
  (pattern: RegExp(r"\beyJ[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{8,}"), replace: _replaceWithSecret),
  // GitHub tokens.
  (pattern: RegExp(r"\b(?:gh[opusr]_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,})"), replace: _replaceWithSecret),
  // OpenAI and Anthropic keys (`sk-...`, `sk-ant-...`, `sk-proj-...`).
  (pattern: RegExp(r"\bsk-[A-Za-z0-9_-]{20,}"), replace: _replaceWithSecret),
  // Slack tokens.
  (pattern: RegExp(r"\bxox[abposr]-[A-Za-z0-9-]{10,}"), replace: _replaceWithSecret),
  // AWS access key ids.
  (pattern: RegExp(r"\b(?:AKIA|ASIA)[A-Z0-9]{16}\b"), replace: _replaceWithSecret),
  // Any quoted value after a key, token, secret or password name, through its
  // closing quote: `"password": "..."`, `token = '...'`.
  (
    pattern: RegExp(
      "$_secretNameAndSeparator$_quotedValue",
      caseSensitive: false,
    ),
    replace: _replaceQuotedValueWithSecret,
  ),
  // An unquoted value of 8+ characters with a digit or symbol after such a
  // name: `API_KEY=...`, `password: ...`.
  (
    pattern: RegExp(
      "$_secretNameAndSeparator$_unquotedSecretLikeValue",
      caseSensitive: false,
    ),
    replace: (match) => "${match[1] ?? ""}$_secret",
  ),
  // Email addresses; `git@host` in an SSH remote is not one.
  (
    pattern: RegExp(
      r"(?<![A-Za-z0-9._%+-])(?!git@)[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+(?:\.[A-Za-z0-9-]+)*\.[A-Za-z]{2,}\b",
    ),
    replace: (match) => "<email>",
  ),
];

/// The user-name segment of a home directory, up to the next separator or space.
/// macOS and Linux account names have no spaces.
const String _homeDirectoryOwner = r"""[^/\\\s"'`,;:)\]]+""";

/// A Windows profile folder may hold spaces (`C:\Users\Jane Smith\...`): taken
/// up to the next `\` or `/` when one follows, else as [_homeDirectoryOwner].
const String _windowsSpacedHomeDirectoryOwner = r"""[^/\\\r\n"'`,;:()\[\]<>]+(?=[\\/])""";

final List<_Rule> _homeDirectoryRules = [
  (
    pattern: RegExp(
      "(?<![A-Za-z0-9_])[A-Za-z]:[\\\\/]Users[\\\\/](?:$_windowsSpacedHomeDirectoryOwner|$_homeDirectoryOwner)",
      caseSensitive: false,
    ),
    replace: (match) => "~",
  ),
  // After the drive-qualified rule, so `C:/Users/...` is not read as `/Users/...`.
  // Not inside a URL path such as `example.com/home/page`.
  (pattern: RegExp("(?<![A-Za-z0-9_.-])/(?:Users|home)/$_homeDirectoryOwner"), replace: (match) => "~"),
];

/// Known values this short or this common are not replaced; see [IssueReportRedactor].
const int _minimumKnownValueLength = 3;

/// Words a project, user or host may be called that also appear in ordinary
/// reports, including the placeholders' own words so a second pass cannot
/// change a placeholder.
const Set<String> _commonWords = {
  "admin",
  "api",
  "app",
  "apps",
  "bridge",
  "client",
  "code",
  "demo",
  "dev",
  "docs",
  "email",
  "home",
  "host",
  "lib",
  "main",
  "mobile",
  "project",
  "repo",
  "root",
  "secret",
  "server",
  "sesori",
  "src",
  "test",
  "tests",
  "user",
  "users",
  "web",
};

enum _KnownValueKind() {
  /// Matched case-sensitively, up to a path boundary: `/a/b` does not match in `/a/bc`.
  path,

  /// Matched case-insensitively, as a whole word.
  name,
}

typedef _KnownValue = ({String value, String placeholder, _KnownValueKind kind});

List<_Rule> _knownValueRulesFor({required IssueReportRedactionContext context}) {
  final values = <_KnownValue>[
    for (final (index, project) in context.projects.indexed) ...[
      (value: _withoutTrailingSeparators(path: project.root), placeholder: "<project-${index + 1}>", kind: .path),
      if (project.name case final name?) (value: name, placeholder: "<project-${index + 1}>", kind: .name),
    ],
    for (final (index, slug) in context.repositorySlugs.indexed)
      (value: slug, placeholder: "<repo-${index + 1}>", kind: .name),
    if (context.homeDirectory case final home?)
      (value: _withoutTrailingSeparators(path: home), placeholder: "~", kind: .path),
    for (final userName in context.userNames) (value: userName, placeholder: "<user>", kind: .name),
    if (context.hostName case final host?) ...[
      (value: host, placeholder: "<host>", kind: .name),
      (value: host.split(".").first, placeholder: "<host>", kind: .name),
    ],
  ].map((known) => (value: known.value.trim(), placeholder: known.placeholder, kind: known.kind)).where(_isSpecific);

  // Longest first; equal lengths keep the order above, so a project root that
  // is also the home directory reads `<project-N>`.
  final ordered = values.indexed.toList()
    ..sort((a, b) {
      final byLength = b.$2.value.length.compareTo(a.$2.value.length);
      return byLength != 0 ? byLength : a.$1.compareTo(b.$1);
    });
  return [
    for (final (_, known) in ordered) (pattern: _patternFor(known: known), replace: (match) => known.placeholder),
  ];
}

bool _isSpecific(_KnownValue known) =>
    known.value.length >= _minimumKnownValueLength &&
    (known.kind == .path || !_commonWords.contains(known.value.toLowerCase()));

String _withoutTrailingSeparators({required String path}) => path.trim().replaceFirst(RegExp(r"[/\\]+$"), "");

RegExp _patternFor({required _KnownValue known}) {
  final escaped = RegExp.escape(known.value);
  return switch (known.kind) {
    .path => RegExp("$escaped(?![\\p{L}\\p{N}_-])", unicode: true),
    .name => RegExp("(?<![\\p{L}\\p{N}_])$escaped(?![\\p{L}\\p{N}_])", unicode: true, caseSensitive: false),
  };
}
