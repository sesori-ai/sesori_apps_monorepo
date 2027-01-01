import "dart:convert";

import "secret_redaction.dart";

/// What an approval of a tool call says: `server: tool`, or [tool] alone
/// without a [server], then one line for each of the [arguments]. Later lines
/// of a name or value are indented, so they can't pass for an argument. The
/// lines belong in one Markdown code block.
List<String> approvalToolCallLines({
  required String? server,
  required String tool,
  required Map<String, Object?> arguments,
}) => [
  if (server == null) tool else _indented("$server: $tool"),
  for (final MapEntry(:key, :value) in arguments.entries)
    _line(
      name: key,
      value: _masked(name: key, value: value),
    ),
];

String _line({required String name, required Object? value}) {
  final text = value is String ? value : const JsonEncoder.withIndent("  ").convert(value);
  return _indented("$name: $text");
}

String _indented(String text) => text.replaceAll("\n", "\n  ");

/// Hides only an argument whose own name says it is a secret. Text is never cut:
/// it can be a command, and the user must see all of it.
Object? _masked({required String name, required Object? value}) {
  if (redactSecrets(text: "$name: x") != "$name: x") return "[REDACTED]";
  return switch (value) {
    final Map<dynamic, dynamic> map => {
      for (final MapEntry(:key, :value) in map.entries) "$key": _masked(name: "$key", value: value),
    },
    final List<dynamic> list => [for (final item in list) _masked(name: "", value: item)],
    _ => value,
  };
}
