import "dart:convert";

import "package:sesori_bridge/src/repositories/models/stored_secret.dart";
import "package:sesori_bridge/src/services/secret_output_masker.dart";
import "package:test/test.dart";

// Characters that encode differently in each form: `/`, `+`-making bytes,
// a quote, a backslash and a space.
const _key = r'sk-FAKE/7f3a9c+"q\ x?';
const _masker = SecretOutputMasker();
const _hidden = SecretOutputMasker.hidden;

void main() {
  group("a key", () {
    const value = SecretKeyValue(key: _key);
    final json = jsonEncode(_key);
    final cases = {
      "raw": _key,
      "base64": base64.encode(utf8.encode(_key)),
      "base64 unpadded": base64.encode(utf8.encode(_key)).replaceAll("=", ""),
      "base64url": base64Url.encode(utf8.encode(_key)),
      "percent": Uri.encodeComponent(_key),
      "percent in a query": Uri.encodeQueryComponent(_key),
      "JSON-escaped": json.substring(1, json.length - 1),
    };
    for (final MapEntry(key: name, value: form) in cases.entries) {
      test("is hidden $name", () {
        if (name != "raw") expect(form, isNot(_key), reason: "the case must test another form");
        final masked = _masker.mask(text: "before $form after", value: value);
        expect(masked, "before $_hidden after");
      });
    }

    test("a cut text drops a tail that could start the key", () {
      final kept = "ok " * 40;
      final masked = _masker.maskCut(text: "$kept${_key.substring(0, 6)}", value: value);
      expect(masked, isNot(contains(_key.substring(0, 6))));
      expect(masked, startsWith("ok ok"));
    });
  });

  group("a login", () {
    const value = SecretLoginValue(username: "alice", password: "p@ss/word+1");

    test("hides the password but not the username", () {
      expect(_masker.mask(text: "alice p@ss/word+1", value: value), "alice $_hidden");
    });

    test("hides HTTP Basic credentials", () {
      final basic = base64.encode(utf8.encode("alice:p@ss/word+1"));
      expect(_masker.mask(text: "Authorization: Basic $basic", value: value), "Authorization: Basic $_hidden");
    });

    test("hides the percent-encoded password", () {
      expect(_masker.mask(text: "pw=${Uri.encodeQueryComponent("p@ss/word+1")}", value: value), "pw=$_hidden");
    });
  });
}
