import "dart:async";

import "package:claude_plugin/claude_plugin.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

import "support/claude_stream_client_test_factory.dart";
import "support/fake_claude_process.dart";
import "support/fake_sesori_mcp_access.dart";
import "support/memory_host_json_store.dart";

void main() {
  late List<FakeClaudeProcess> spawned;
  late List<({FakeClaudeProcess process, String requestId})> usageRequests;
  late _FakeClock clock;
  late ClaudeSessionProcessRepository processes;
  late ClaudeWeeklyAllowanceService service;
  late ClaudeAccountTokenStorage accountTokens;

  setUp(() {
    spawned = [];
    usageRequests = [];
    clock = _FakeClock(DateTime.utc(2026, 12, 14, 12));
    accountTokens = ClaudeAccountTokenStorage(store: MemoryHostJsonStore());
    processes = ClaudeSessionProcessRepository(
      accountTokens: accountTokens,
      projectSettings: const ClaudeProjectSettingsApi(),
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

  Future<void> startSession({required String sessionId, String? accountId}) => processes.ensureResident(
    accountId: accountId,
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

  test("an added account's process is never asked about the computer's allowance", () async {
    await accountTokens.write(accountId: "account-a", token: "sk-ant-oat01-a");
    await startSession(sessionId: "11111111-1111-4111-8111-111111111111", accountId: "account-a");
    expect(spawned, hasLength(1));

    final reading = service.read();
    while (usageRequests.isEmpty) {
      await pump();
    }
    answer(request: usageRequests.single, utilization: 10);
    await reading;

    expect(spawned, hasLength(2), reason: "a probe on the computer's login answers instead");
    expect(usageRequests.single.process, same(spawned.last));
  });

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

  test("a Home read mid-turn on a CLI without get_usage keeps the turn's weekly event", () async {
    const sessionId = "11111111-1111-4111-8111-111111111111";
    await startSession(sessionId: sessionId);
    final published = <int>[];
    final subscription = service.readings.listen((reading) => published.add(reading.usedPercent));
    addTearDown(subscription.cancel);

    service.observeRateLimit(
      message: ClaudeRateLimitEventMessage(
        info: ClaudeRateLimitInfoDto(
          status: ClaudeRateLimitStatus.allowed,
          rateLimitType: ClaudeRateLimitType.sevenDay,
          rawRateLimitType: null,
          utilization: 0.42,
          resetsAt: DateTime.utc(2026, 12, 18, 9).millisecondsSinceEpoch ~/ 1000,
        ),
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

  group("the cache rule", () {
    // Each case: a first read gets `first` (null: the CLI refuses get_usage),
    // the clock moves on by `wait`, then a read and an immediate retry run,
    // and a read that reaches the CLI gets `later`.
    final cases = [
      (
        name: "a reading under 60 s old answers without a read",
        first: 42.0,
        resetsAt: null,
        wait: const Duration(seconds: 59),
        later: null,
        reads: 1,
        expected: 42,
      ),
      (
        name: "a reading 60 s old or more is read again, once",
        first: 42.0,
        resetsAt: null,
        wait: const Duration(seconds: 61),
        later: 50.0,
        reads: 2,
        expected: 50,
      ),
      (
        name: "a reading past its reset is absent",
        first: 100.0,
        resetsAt: "2026-12-14T12:00:30Z",
        wait: const Duration(seconds: 31),
        later: null,
        reads: 2,
        expected: null,
      ),
      (
        name: "an empty answer under 60 s old starts no probe, retries included",
        first: null,
        resetsAt: null,
        wait: const Duration(seconds: 59),
        later: 42.0,
        reads: 1,
        expected: null,
      ),
      (
        name: "an empty answer 60 s old or more lets one probe start",
        first: null,
        resetsAt: null,
        wait: const Duration(seconds: 61),
        later: 42.0,
        reads: 2,
        expected: 42,
      ),
      (
        name: "an empty answer never replaces a real reading",
        first: 42.0,
        resetsAt: null,
        wait: const Duration(seconds: 61),
        later: null,
        reads: 2,
        expected: 42,
      ),
    ];
    for (final testCase in cases) {
      test(testCase.name, () async {
        Future<PluginWeeklyAllowance?> readAnswering({required double? utilization, String? resetsAt}) async {
          final before = usageRequests.length;
          var done = false;
          final reading = service.read().whenComplete(() => done = true);
          while (!done && usageRequests.length == before) {
            await pump();
          }
          if (usageRequests.length > before) {
            final request = usageRequests.last;
            switch (utilization) {
              case final utilization?:
                answer(request: request, utilization: utilization, resetsAt: resetsAt ?? "2026-12-18T09:00:00Z");
              case null:
                refuse(request: request);
            }
          }
          return await reading;
        }

        await readAnswering(utilization: testCase.first, resetsAt: testCase.resetsAt);
        clock.current = clock.current.add(testCase.wait);
        await readAnswering(utilization: testCase.later);
        final retried = await readAnswering(utilization: testCase.later);

        expect(usageRequests, hasLength(testCase.reads));
        expect(retried?.usedPercent, testCase.expected);
      });
    }
  });
}

void refuse({required ({FakeClaudeProcess process, String requestId}) request}) => request.process.emitControlError(
  requestId: request.requestId,
  error: "Unsupported control request subtype: get_usage",
);

void answer({
  required ({FakeClaudeProcess process, String requestId}) request,
  required double utilization,
  String resetsAt = "2026-12-18T09:00:00Z",
}) => request.process.emitControlResponse(
  requestId: request.requestId,
  payload: {
    "rate_limits_available": true,
    "rate_limits": {
      "seven_day": {"utilization": utilization, "resets_at": resetsAt},
    },
  },
);

final class _FakeClock(var DateTime current) implements ServerClock {
  @override
  DateTime now() => current;

  @override
  Future<void> delay({required Duration duration}) async {}
}
