import "dart:convert";

import "../repositories/models/output_redactor.dart";
import "../repositories/models/stored_secret.dart";

/// Hides a secret in the output of a command run with it: its raw value and
/// the common encodings a command might print it in.
class const SecretOutputMasker() {
  static const String hidden = "[secret hidden]";

  /// [text] with every form of [value] replaced by [hidden]. A login's
  /// username is not a secret, so only its password and its HTTP Basic
  /// credentials are hidden.
  /// A form is also found wrapped over several lines, as `base64` prints
  /// long values: line breaks are left out of the search, and a form found
  /// across them is hidden with the breaks inside it.
  ///
  /// No RegExp: one built from a secret of a few KB overflows the matcher's
  /// stack.
  String mask({required String text, required SecretValue value}) => _hide(
    text: text,
    spans: _spans(text: text, value: value),
  );

  /// [text], the output so far of a stream that goes on, split where no
  /// form of [value] that later output completes can start before: its
  /// start, [masked] as [mask] does, and the [rest], kept as it is, to mask
  /// with what comes next. A form found across the split is hidden whole in
  /// the start.
  ({String masked, String rest}) maskStreaming({required String text, required SecretValue value}) {
    final all = forms(value: value);
    // Room for a line break of up to two characters after each character
    // of a wrapped form.
    final hold = all.isEmpty ? 0 : all.first.length * 3;
    final spans = _spans(text: text, value: value);
    var split = text.length > hold ? text.length - hold : 0;
    for (final span in spans) {
      if (span.start < split && span.end > split) split = span.end;
    }
    return (
      masked: _hide(
        text: text.substring(0, split),
        spans: [
          for (final span in spans)
            if (span.end <= split) span,
        ],
      ),
      rest: text.substring(split),
    );
  }

  /// Where the forms of [value] stand in [text], in order, overlapping ones
  /// joined.
  List<({int start, int end})> _spans({required String text, required SecretValue value}) {
    final unwrapped = _Unwrapped.of(text: text);
    final spans = <({int start, int end})>[];
    for (final form in forms(value: value)) {
      final needle = _Unwrapped.of(text: form).text;
      if (needle.isEmpty) continue;
      for (var at = unwrapped.text.indexOf(needle); at >= 0; at = unwrapped.text.indexOf(needle, at + 1)) {
        spans.add(unwrapped.span(start: at, length: needle.length));
      }
    }
    spans.sort((a, b) => a.start.compareTo(b.start));
    final joined = <({int start, int end})>[];
    for (final span in spans) {
      if (joined.lastOrNull case final last? when span.start < last.end) {
        if (span.end > last.end) joined[joined.length - 1] = (start: last.start, end: span.end);
      } else {
        joined.add(span);
      }
    }
    return joined;
  }

  /// [text] with each of [spans], in order and apart, replaced by [hidden].
  static String _hide({required String text, required List<({int start, int end})> spans}) {
    if (spans.isEmpty) return text;
    final masked = StringBuffer();
    var shownFrom = 0;
    for (final span in spans) {
      masked
        ..write(text.substring(shownFrom, span.start))
        ..write(hidden);
      shownFrom = span.end;
    }
    masked.write(text.substring(shownFrom));
    return masked.toString();
  }

  /// [text] masked as [mask] does, for a text cut off after its end: once
  /// whole forms are hidden, its last characters, which could start a form of
  /// [value], are dropped.
  String maskCut({required String text, required SecretValue value}) {
    final all = forms(value: value);
    final masked = mask(text: text, value: value);
    // Twice the longest form, less one: room for a line break after each
    // character of a wrapped one.
    final tail = all.isEmpty ? 0 : all.first.length * 2 - 1;
    return masked.substring(0, masked.length > tail ? masked.length - tail : 0);
  }

  /// Each form of [value] to hide, longest first, so a longer form is hidden
  /// whole before a shorter one inside it.
  List<String> forms({required SecretValue value}) {
    final forms = <String>{
      ...switch (value) {
        SecretKeyValue(:final key) => _encodings(text: key),
        SecretLoginValue(:final username, :final password) => {
          ..._encodings(text: password),
          ..._base64(text: "$username:$password"),
        },
      },
    }..removeWhere((form) => form.isEmpty);
    return forms.toList()..sort((a, b) => b.length.compareTo(a.length));
  }

  /// The shortest base64 run of part of a value hidden on its own: shorter
  /// runs would hide unrelated output.
  static const int _minCoreLength = 8;

  static Set<String> _encodings({required String text}) {
    final json = jsonEncode(text);
    final bytes = utf8.encode(text);
    final strict = _percent(bytes: bytes);
    final hex = [for (final byte in bytes) byte.toRadixString(16).padLeft(2, "0")].join();
    return {
      text,
      ..._base64(text: text),
      ..._base64Cores(bytes: bytes),
      Uri.encodeComponent(text),
      Uri.encodeComponent(text).replaceAllMapped(_hexEscape, _lowerHex),
      Uri.encodeQueryComponent(text),
      strict,
      strict.replaceAllMapped(_hexEscape, _lowerHex),
      hex,
      hex.toUpperCase(),
      json.substring(1, json.length - 1),
    };
  }

  static final RegExp _hexEscape = RegExp("%[0-9A-F]{2}");
  static final RegExp _unreserved = RegExp("[A-Za-z0-9._~-]");

  /// A percent escape in lowercase hex, as some encoders write them.
  static String _lowerHex(Match match) => (match.group(0) ?? "").toLowerCase();

  /// RFC 3986 percent-encoding: every byte but `A-Za-z0-9-._~`.
  static String _percent({required List<int> bytes}) {
    final buffer = StringBuffer();
    for (final byte in bytes) {
      final char = String.fromCharCode(byte);
      if (byte < 0x80 && _unreserved.hasMatch(char)) {
        buffer.write(char);
      } else {
        buffer.write("%${byte.toRadixString(16).toUpperCase().padLeft(2, "0")}");
      }
    }
    return buffer.toString();
  }

  static Set<String> _base64({required String text}) {
    final bytes = utf8.encode(text);
    final standard = base64.encode(bytes);
    final url = base64Url.encode(bytes);
    return {standard, standard.replaceAll("=", ""), url, url.replaceAll("=", "")};
  }

  /// The base64 of the value's whole 3-byte groups from each byte offset:
  /// what any base64 text holding the value shows of it, whatever comes
  /// before or after it, as in `echo "$SESORI_SECRET" | base64`.
  static Set<String> _base64Cores({required List<int> bytes}) {
    return {
      for (var offset = 0; offset < 3; offset++)
        if (bytes.length - offset >= 3)
          for (final codec in [base64, base64Url])
            codec.encode(bytes.sublist(offset, offset + (bytes.length - offset) ~/ 3 * 3)),
    }..removeWhere((core) => core.length < _minCoreLength);
  }
}

/// A text without its line breaks, with where each of its characters stands
/// in the original text.
final class const _Unwrapped._({
  required final String text,

  /// The index in the original text of each character of [text].
  required final List<int> _origins,
}) {
  static const int _carriageReturn = 0x0D;
  static const int _lineFeed = 0x0A;

  static _Unwrapped of({required String text}) {
    final kept = StringBuffer();
    final origins = <int>[];
    for (var index = 0; index < text.length; index++) {
      final unit = text.codeUnitAt(index);
      if (unit == _carriageReturn || unit == _lineFeed) continue;
      kept.writeCharCode(unit);
      origins.add(index);
    }
    return _Unwrapped._(text: kept.toString(), origins: origins);
  }

  /// Where the [length] characters at [start] of [text] stand in the
  /// original text, line breaks between them included.
  ({int start, int end}) span({required int start, required int length}) =>
      (start: _origins[start], end: _origins[start + length - 1] + 1);
}

/// Hides the secret [_value] in a command's output as it streams, before
/// anything writes or keeps it.
final class const SecretOutputRedactor({required final SecretValue _value}) implements OutputRedactor {
  static const SecretOutputMasker _masker = SecretOutputMasker();

  @override
  ({String masked, String rest}) redactChunk({required String text}) =>
      _masker.maskStreaming(text: text, value: _value);

  @override
  String redactEnd({required String text, required bool cut}) =>
      cut ? _masker.maskCut(text: text, value: _value) : _masker.mask(text: text, value: _value);
}
