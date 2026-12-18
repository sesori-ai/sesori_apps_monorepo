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
      "percent, lowercase hex": Uri.encodeComponent(_key).toLowerCase().replaceAll("sk-fake", "sk-FAKE"),
      "RFC 3986 percent": _rfc3986(_key),
      "hex": [for (final b in utf8.encode(_key)) b.toRadixString(16).padLeft(2, "0")].join(),
      "HEX": [for (final b in utf8.encode(_key)) b.toRadixString(16).padLeft(2, "0")].join().toUpperCase(),
    };
    for (final MapEntry(key: name, value: form) in cases.entries) {
      test("is hidden $name", () {
        if (name != "raw") expect(form, isNot(_key), reason: "the case must test another form");
        final masked = _masker.mask(text: "before $form after", value: value);
        expect(masked, "before $_hidden after");
      });
    }

    test("base64 of the key inside a longer value hides all but its edges", () {
      // As `echo "$SESORI_SECRET" | base64` prints it.
      final encoded = base64.encode(utf8.encode("$_key\n"));
      final masked = _masker.mask(text: encoded, value: value);
      expect(masked, contains(_hidden));
      expect(masked.length, lessThan(_hidden.length + 8));
    });

    test("base64 wrapped over lines is hidden", () {
      final long = "k" * 120;
      final encoded = base64.encode(utf8.encode(long));
      final wrapped = [
        for (var i = 0; i < encoded.length; i += 76)
          encoded.substring(i, i + 76 < encoded.length ? i + 76 : encoded.length),
      ].join("\n");
      expect(wrapped, contains("\n"));
      expect(
        _masker.mask(
          text: "a\n$wrapped\nb",
          value: SecretKeyValue(key: long),
        ),
        "a\n$_hidden\nb",
      );
    });

    test("a key of several KB is hidden in long output, plain and wrapped", () {
      // A fake key file: 8 KB over lines, as a PEM or key file holds it.
      final longKey = [
        for (var line = 0; line < 128; line++) "FAKE-${"$line".padLeft(3, "0")}-${"x0y1z2" * 10}",
      ].join("\n");
      expect(longKey.length, greaterThan(8000));
      final encoded = base64.encode(utf8.encode(longKey));
      final wrapped = [
        for (var i = 0; i < encoded.length; i += 76)
          encoded.substring(i, i + 76 < encoded.length ? i + 76 : encoded.length),
      ].join("\n");
      final filler = "some output line\n" * 2000;
      final text = "$filler$longKey\n$filler$wrapped\n$filler";

      final masked = _masker.mask(
        text: text,
        value: SecretKeyValue(key: longKey),
      );

      expect(masked, "$filler$_hidden\n$filler$_hidden\n$filler");
    });

    test("a cut text hides a whole key before dropping its tail", () {
      final masked = _masker.maskCut(text: "${"ok " * 40}$_key${"x" * 3}", value: value);
      expect(masked, isNot(contains(_key.substring(0, 6))));
      expect(masked, startsWith("ok ok"));
    });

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

String _rfc3986(String text) => [
  for (final byte in utf8.encode(text))
    RegExp("[A-Za-z0-9._~-]").hasMatch(String.fromCharCode(byte)) && byte < 0x80
        ? String.fromCharCode(byte)
        : "%${byte.toRadixString(16).toUpperCase().padLeft(2, "0")}",
].join();
