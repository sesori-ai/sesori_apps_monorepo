import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:test/test.dart";

void main() {
  group("BridgeVersion", () {
    test("parses a plain release triple", () {
      expect(BridgeVersion.tryParse("2.0.3"), BridgeVersion.lossAwareRestart);
      expect(BridgeVersion.tryParse("2.1.0"), const BridgeVersion(major: 2, minor: 1, patch: 0));
    });

    test("ignores a pre-release or build suffix on the patch", () {
      expect(BridgeVersion.tryParse("2.0.3-internal.1556"), BridgeVersion.lossAwareRestart);
      expect(BridgeVersion.tryParse("2.0.3+42"), BridgeVersion.lossAwareRestart);
    });

    test("is null when it isn't three dotted numbers", () {
      expect(BridgeVersion.tryParse("2.0"), isNull);
      expect(BridgeVersion.tryParse("latest"), isNull);
      expect(BridgeVersion.tryParse("a.b.c"), isNull);
    });

    test("rejects trailing garbage or a fourth number instead of reading it as the patch", () {
      expect(BridgeVersion.tryParse("2.0.3oops"), isNull);
      expect(BridgeVersion.tryParse("2.0.3.4"), isNull);
    });

    test("compares by the release triple", () {
      const threshold = BridgeVersion.lossAwareRestart;
      expect(const BridgeVersion(major: 2, minor: 0, patch: 2) >= threshold, isFalse);
      expect(BridgeVersion.lossAwareRestart >= threshold, isTrue);
      expect(const BridgeVersion(major: 2, minor: 1, patch: 0) >= threshold, isTrue);
      expect(const BridgeVersion(major: 1, minor: 11, patch: 0) >= threshold, isFalse);
      expect(const BridgeVersion(major: 3, minor: 0, patch: 0) >= threshold, isTrue);
    });
  });
}
