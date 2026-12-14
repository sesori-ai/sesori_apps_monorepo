import "dart:async";

import "package:claude_plugin/claude_plugin.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

import "support/claude_stream_client_test_factory.dart";
import "support/fake_claude_process.dart";
import "support/fake_sesori_mcp_access.dart";

void main() {
  late List<FakeClaudeProcess> spawned;
  late List<({FakeClaudeProcess process, String requestId})> usageRequests;
  late _FakeClock clock;
  late ClaudeSessionProcessRepository processes;
  late ClaudeWeeklyAllowanceService service;

  setUp(() {
    spawned = [];
    usageRequests = [];
    clock = _FakeClock(DateTime.utc(2026, 12, 14, 12));
    processes = ClaudeSessionProcessRepository(
      supportsMcpAuthentication: true,
      processFactory: (spec) async {
        final process = FakeClaudeProcess();
        process.onWrite((frame) {
          if (frame["type"] != "control_request") return;
          final requestId = frame.field<String>("request_id");
          final subtype = frame.field<Map<String, Object?>>("request")["subtype"];
          if (subtype == "get_usage") {
            // Answered by the test.
            usageRequests.add((process: process, requestId: requestId));
            return;
          }
          scheduleMicrotask(() => process.emitControlResponse(requestId: requestId, payload: sampleHandshake));
        });
        spawned.add(process);
        return process;
      },
      binaryPath: "claude",
      transcriptsDirectory: "/tmp/sesori/transcripts",
      uploadsDirectory: "/tmp/sesori/uploads",
      sesoriMcp: FakeSesoriMcpAccess(),
      sesoriMcpConfig: ClaudeSesoriMcpConfigApi(directory: "/tmp/sesori/state"),
      environment: const {},
    );
    var probes = 0;
    service = ClaudeWeeklyAllowanceService(
      processes: processes,
      generateProbeSessionId: () => "00000000-0000-4000-8000-${(++probes).toString().padLeft(12, "0")}",
      probeDirectory: "/tmp/claude-state",
      clock: clock,
    );
  });

  tearDown(() async {
    await service.dispose();
    await processes.dispose();
    for (final process in spawned) {
      await process.close();
    }
  });

  Future<void> answerUsage({required double utilization}) async {
    while (usageRequests.length <= spawned.length - 1) {
      await pump();
    }
    answer(request: usageRequests.last, utilization: utilization);
  }

  Future<void> startSession({required String sessionId}) => processes.ensureResident(
    sessionId: sessionId,
    directory: "/tmp/project",
    createNew: true,
    purpose: ClaudeProcessPurpose.session,
    model: null,
    effort: null,
    permissionMode: null,
    fastMode: false,
    allowedTools: const [],
  );

  test("a read that starts while a probe is running joins it", () async {
    final first = service.read();
    while (usageRequests.isEmpty) {
      await pump();
    }
    // The probe is resident now, and its get_usage is outstanding.
    final second = service.read();
    await pump();
    expect(usageRequests, hasLength(1));

    await answerUsage(utilization: 42);
    final readings = await Future.wait([first, second]);
    expect(readings.map((reading) => reading?.usedPercent), [42, 42]);
  });

  test("a reading younger than a minute answers later reads without another probe", () async {
    final first = service.read();
    await answerUsage(utilization: 42);
    expect((await first)?.usedPercent, 42);

    clock.current = clock.current.add(const Duration(seconds: 59));
    expect((await service.read())?.usedPercent, 42);
    expect(spawned, hasLength(1));

    clock.current = clock.current.add(const Duration(seconds: 2));
    final third = service.read();
    await answerUsage(utilization: 50);
    expect((await third)?.usedPercent, 50);
    expect(spawned, hasLength(2));
  });

  test("a slow read does not replace a reading whose read started later", () async {
    const sessionId = "11111111-1111-4111-8111-111111111111";
    await startSession(sessionId: sessionId);

    final slowRead = service.read();
    while (usageRequests.isEmpty) {
      await pump();
    }
    clock.current = clock.current.add(const Duration(seconds: 1));
    final turn = service.refreshAfterTurn(sessionId: sessionId);
    while (usageRequests.length < 2) {
      await pump();
    }
    answer(request: usageRequests[1], utilization: 50);
    await turn;
    answer(request: usageRequests[0], utilization: 42);
    // The read answers with the newest reading, not its own older one.
    expect((await slowRead)?.usedPercent, 50);

    expect((await service.read())?.usedPercent, 50);
    expect(usageRequests, hasLength(2));
  });

  test("two sessions' turn readings finishing out of order publish and keep the later-started one", () async {
    const first = "11111111-1111-4111-8111-111111111111";
    const second = "22222222-2222-4222-8222-222222222222";
    await startSession(sessionId: first);
    await startSession(sessionId: second);
    final published = <int>[];
    final subscription = service.readings.listen((reading) => published.add(reading.usedPercent));
    addTearDown(subscription.cancel);

    final firstTurn = service.refreshAfterTurn(sessionId: first);
    while (usageRequests.isEmpty) {
      await pump();
    }
    clock.current = clock.current.add(const Duration(seconds: 1));
    final secondTurn = service.refreshAfterTurn(sessionId: second);
    while (usageRequests.length < 2) {
      await pump();
    }
    answer(request: usageRequests[1], utilization: 50);
    await secondTurn;
    answer(request: usageRequests[0], utilization: 42);
    await firstTurn;
    await pump();

    expect(published, [50]);
    expect((await service.read())?.usedPercent, 50);
  });

  test("a miss from a later read never hides a real reading", () async {
    final first = service.read();
    await answerUsage(utilization: 42);
    expect((await first)?.usedPercent, 42);

    // Past the cache age, a probe whose CLI refuses get_usage reads nothing.
    clock.current = clock.current.add(const Duration(seconds: 61));
    final second = service.read();
    while (usageRequests.length < 2) {
      await pump();
    }
    refuse(request: usageRequests.last);
    expect((await second)?.usedPercent, 42);
  });

  test("a Home read mid-turn on a CLI without get_usage keeps the turn's weekly event", () async {
    const sessionId = "11111111-1111-4111-8111-111111111111";
    await startSession(sessionId: sessionId);
    final published = <int>[];
    final subscription = service.readings.listen((reading) => published.add(reading.usedPercent));
    addTearDown(subscription.cancel);

    service.observeRateLimit(
      message: ClaudeRateLimitEventMessage(
        rateLimitType: ClaudeRateLimitType.sevenDay,
        utilization: 0.42,
        resetsAt: DateTime.utc(2026, 12, 18, 9),
        sessionId: sessionId,
        uuid: "u",
      ),
    );
    clock.current = clock.current.add(const Duration(seconds: 1));
    final homeRead = service.read();
    while (usageRequests.isEmpty) {
      await pump();
    }
    refuse(request: usageRequests.last);
    expect(await homeRead, isNull);

    final turn = service.refreshAfterTurn(sessionId: sessionId);
    while (usageRequests.length < 2) {
      await pump();
    }
    refuse(request: usageRequests.last);
    await turn;
    await pump();

    expect(published, [42]);
    expect((await service.read())?.usedPercent, 42);
  });
}

void refuse({required ({FakeClaudeProcess process, String requestId}) request}) => request.process.emitControlError(
  requestId: request.requestId,
  error: "Unsupported control request subtype: get_usage",
);

void answer({required ({FakeClaudeProcess process, String requestId}) request, required double utilization}) =>
    request.process.emitControlResponse(
      requestId: request.requestId,
      payload: {
        "rate_limits_available": true,
        "rate_limits": {
          "seven_day": {"utilization": utilization, "resets_at": "2026-12-18T09:00:00Z"},
        },
      },
    );

final class _FakeClock(var DateTime current) implements ServerClock {
  @override
  DateTime now() => current;

  @override
  Future<void> delay({required Duration duration}) async {}
}
