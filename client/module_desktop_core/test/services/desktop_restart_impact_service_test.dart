import "package:mocktail/mocktail.dart";
import "package:sesori_dart_core/sesori_dart_core.dart" show ComposerDraftRepository;
import "package:sesori_desktop_core/sesori_desktop_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

void main() {
  test("a waiting restart is asked for and withdrawn, and says when no bridge is connected", () {
    final api = _FakeControlChannelApi();
    final service = DesktopRestartImpactService(
      controlCommands: ControlCommandRepository(api: api),
      drafts: _MockComposerDraftRepository(),
    );

    expect(service.restartWhenIdle(), isTrue);
    expect(service.cancelScheduledRestart(), isTrue);
    expect(api.sent, const [ControlMessage.restartWhenIdle(), ControlMessage.cancelScheduledRestart()]);

    api.connected = false;
    expect(service.restartWhenIdle(), isFalse);
    expect(service.cancelScheduledRestart(), isFalse);
  });
}

class _FakeControlChannelApi() implements ControlChannelApi {
  final List<ControlMessage> sent = [];
  bool connected = true;

  @override
  void send({required ControlMessage message}) {
    if (!connected) throw const ControlHelperNotConnectedException();
    sent.add(message);
  }
}

class _MockComposerDraftRepository() extends Mock implements ComposerDraftRepository;
