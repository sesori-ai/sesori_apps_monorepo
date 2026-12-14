import "dart:convert";

import "../repositories/models/stored_secret.dart";

/// Hides a secret in the output of a command run with it: its raw value and
/// the common encodings a command might print it in.
class const SecretOutputMasker() {
  static const String hidden = "[secret hidden]";

  /// [text] with every form of [value] replaced by [hidden]. A login's
  /// username is not a secret, so only its password and its HTTP Basic
  /// credentials are hidden.
  String mask({required String text, required SecretValue value}) {
    var masked = text;
    for (final form in forms(value: value)) {
      masked = masked.replaceAll(form, hidden);
    }
    return masked;
  }

  /// [text] masked as [mask] does, for a text cut off after its end: its
  /// last characters, which could start a form of [value], are dropped first.
  String maskCut({required String text, required SecretValue value}) {
    final all = forms(value: value);
    final tail = all.isEmpty ? 0 : all.first.length - 1;
    return mask(text: text.substring(0, text.length > tail ? text.length - tail : 0), value: value);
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

  static Set<String> _encodings({required String text}) {
    final json = jsonEncode(text);
    return {
      text,
      ..._base64(text: text),
      Uri.encodeComponent(text),
      Uri.encodeQueryComponent(text),
      json.substring(1, json.length - 1),
    };
  }

  static Set<String> _base64({required String text}) {
    final bytes = utf8.encode(text);
    final standard = base64.encode(bytes);
    final url = base64Url.encode(bytes);
    return {standard, standard.replaceAll("=", ""), url, url.replaceAll("=", "")};
  }
}
