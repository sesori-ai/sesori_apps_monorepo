import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

HealthResponse _health({required String version}) =>
    HealthResponse(healthy: true, version: version, filesystemAccessDegraded: false);

void main() {
  group("BridgeCapabilities.fromHealth", () {
    test("a bridge at or past the loss-aware release reports the capability", () {
      expect(BridgeCapabilities.fromHealth(health: _health(version: "2.0.3")).lossAwareRestart, isTrue);
      expect(BridgeCapabilities.fromHealth(health: _health(version: "2.1.0")).lossAwareRestart, isTrue);
      expect(BridgeCapabilities.fromHealth(health: _health(version: "2.0.3-internal.1")).lossAwareRestart, isTrue);
    });

    test("an earlier bridge does not", () {
      expect(BridgeCapabilities.fromHealth(health: _health(version: "2.0.2")).lossAwareRestart, isFalse);
      expect(BridgeCapabilities.fromHealth(health: _health(version: "1.11.0")).lossAwareRestart, isFalse);
    });

    test("an unreadable version falls back to the oldest supported bridge", () {
      expect(BridgeCapabilities.fromHealth(health: _health(version: "latest")).lossAwareRestart, isFalse);
      expect(BridgeCapabilities.fromHealth(health: _health(version: "2.0.3oops")).lossAwareRestart, isFalse);
    });
  });
}
