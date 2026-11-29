import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_desktop_core/sesori_desktop_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

class _MockControlChannelServer() extends Mock implements ControlChannelServer;

class _MockDesktopUpdateService() extends Mock implements DesktopUpdateService;

class _RecordingControlChannelApi() implements ControlChannelApi {
  final List<ControlMessage> sent = <ControlMessage>[];
  bool helperGone = false;

  @override
  void send({required ControlMessage message}) {
    if (helperGone) throw const ControlHelperNotConnectedException();
    sent.add(message);
  }
}

const DesktopUpdateVersion _ready = DesktopUpdateVersion(version: "1.11.0", internalBuildNumber: 9);

void main() {
  late BehaviorSubject<bool> helperConnected;
  late BehaviorSubject<DesktopUpdateState> states;
  late _RecordingControlChannelApi api;
  late DesktopUpdateAvailabilityNotifier notifier;

  setUp(() {
    helperConnected = BehaviorSubject<bool>.seeded(false);
    states = BehaviorSubject<DesktopUpdateState>.seeded(const DesktopUpdateIdle());
    final server = _MockControlChannelServer();
    when(() => server.helperConnectionStream).thenAnswer((_) => helperConnected.stream);
    final updateService = _MockDesktopUpdateService();
    when(() => updateService.states).thenAnswer((_) => states.stream);
    api = _RecordingControlChannelApi();
    notifier = DesktopUpdateAvailabilityNotifier(
      server: server,
      updateService: updateService,
      repository: ControlCommandRepository(api: api),
    )..start();
    addTearDown(() async {
      await notifier.dispose();
      await helperConnected.close();
      await states.close();
    });
  });

  test("reports nothing while no helper is connected", () async {
    states.add(const DesktopUpdateReady(version: "1.11.0", internalBuildNumber: 9));
    await pumpEventQueue();

    expect(api.sent, isEmpty);
  });

  test("reports the current state when a helper connects and every change after", () async {
    states.add(const DesktopUpdateReady(version: "1.11.0", internalBuildNumber: 9));
    helperConnected.add(true);
    await pumpEventQueue();
    states.add(const DesktopUpdateManagedBySystem());
    await pumpEventQueue();

    expect(api.sent, const [
      ControlMessage.updateAvailability(ready: _ready),
      ControlMessage.updateAvailability(ready: null),
    ]);
  });

  test("a reconnecting helper hears the state again, and nothing is sent while it is away", () async {
    helperConnected.add(true);
    await pumpEventQueue();
    helperConnected.add(false);
    states.add(const DesktopUpdateReady(version: "1.11.0", internalBuildNumber: 9));
    await pumpEventQueue();
    expect(api.sent, const [ControlMessage.updateAvailability(ready: null)]);

    helperConnected.add(true);
    await pumpEventQueue();

    expect(api.sent.last, const ControlMessage.updateAvailability(ready: _ready));
  });

  test("a helper that drops before the send is logged and the notifier keeps working", () async {
    api.helperGone = true;
    helperConnected.add(true);
    await pumpEventQueue();
    expect(api.sent, isEmpty);

    api.helperGone = false;
    states.add(const DesktopUpdateReady(version: "1.11.0", internalBuildNumber: 9));
    await pumpEventQueue();

    expect(api.sent, const [ControlMessage.updateAvailability(ready: _ready)]);
  });
}
