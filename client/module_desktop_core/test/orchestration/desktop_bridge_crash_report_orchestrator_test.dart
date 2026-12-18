import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_desktop_core/sesori_desktop_core.dart";
import "package:test/test.dart";

void main() {
  late BehaviorSubject<BridgeProcessState> states;
  late _MockBridgeProcessService processService;
  late _CountingCrashReportService crashReportService;
  late DesktopBridgeCrashReportOrchestrator orchestrator;

  setUp(() {
    states = BehaviorSubject<BridgeProcessState>.seeded(const BridgeProcessStopped());
    processService = _MockBridgeProcessService();
    when(() => processService.states).thenAnswer((_) => states.stream);
    crashReportService = _CountingCrashReportService();
    orchestrator = DesktopBridgeCrashReportOrchestrator(
      processService: processService,
      crashReportService: crashReportService,
    );
  });

  tearDown(() async {
    await orchestrator.dispose();
    await states.close();
  });

  test("checks for a crash record at start-up", () async {
    orchestrator.start();
    await pumpEventQueue();

    expect(crashReportService.checks, 1);
  });

  test("checks again after the bridge exits, never while it runs", () async {
    orchestrator.start();
    await pumpEventQueue();

    states
      ..add(const BridgeProcessStarting())
      ..add(const BridgeProcessRunning(pid: 42));
    await pumpEventQueue();
    expect(crashReportService.checks, 1);

    states.add(const BridgeProcessCrashRetryScheduled(exitCode: 255, crashCount: 1, delay: Duration(seconds: 1)));
    await pumpEventQueue();
    expect(crashReportService.checks, 2);
  });
}

class _MockBridgeProcessService() extends Mock implements BridgeProcessService;

class _CountingCrashReportService() implements BridgeCrashReportService {
  int checks = 0;

  @override
  Future<void> reportPendingCrash() async {
    checks++;
  }
}
