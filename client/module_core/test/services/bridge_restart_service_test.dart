import "package:fake_async/fake_async.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:test/test.dart";

void main() {
  test("holds a started restart until it ends", () {
    final service = BridgeRestartService();
    addTearDown(service.dispose);
    expect(service.restart.value, isNull);

    service.markStarted(bridgeId: "studio", app: RestartingApp.sesoriDesktop);
    expect(
      service.restart.value,
      const BridgeRestart(bridgeId: "studio", app: RestartingApp.sesoriDesktop, slow: false),
    );

    service.markEnded(bridgeId: "studio");
    expect(service.restart.value, isNull);
  });

  test("turns slow after a minute, and an end before that never does", () {
    fakeAsync((async) {
      final service = BridgeRestartService();
      service.markStarted(bridgeId: "studio", app: RestartingApp.bridge);

      async.elapse(BridgeRestartService.slowAfter - const Duration(seconds: 1));
      expect(service.restart.value?.slow, isFalse);
      async.elapse(const Duration(seconds: 1));
      expect(
        service.restart.value,
        const BridgeRestart(bridgeId: "studio", app: RestartingApp.bridge, slow: true),
      );

      service.markEnded(bridgeId: "studio");
      service.markStarted(bridgeId: "studio", app: RestartingApp.bridge);
      async.elapse(const Duration(seconds: 30));
      service.markEnded(bridgeId: "studio");
      async.elapse(BridgeRestartService.slowAfter);
      expect(service.restart.value, isNull);
      service.dispose();
    });
  });

  test("an end for another computer leaves the restart alone", () {
    final service = BridgeRestartService();
    addTearDown(service.dispose);
    service.markStarted(bridgeId: "studio", app: RestartingApp.sesoriDesktop);

    service.markEnded(bridgeId: "laptop");

    expect(service.restart.value?.bridgeId, "studio");
  });
}
