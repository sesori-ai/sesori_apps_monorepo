import "dart:async";

import "package:claude_plugin/claude_plugin.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

import "support/claude_stream_client_test_factory.dart";
import "support/fake_claude_process.dart";
import "support/fake_sesori_mcp_access.dart";

void main() {
  late List<FakeClaudeProcess> spawned;
  late List<String> usageRequests;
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
            usageRequests.add(requestId);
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
    spawned.last.emitControlResponse(
      requestId: usageRequests.last,
      payload: {
        "rate_limits_available": true,
        "rate_limits": {
          "seven_day": {"utilization": utilization, "resets_at": "2026-12-18T09:00:00Z"},
        },
      },
    );
  }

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

  test("a slow read does not replace a newer turn's reading in the cache", () async {
    await processes.ensureResident(
      sessionId: "11111111-1111-4111-8111-111111111111",
      directory: "/tmp/project",
      createNew: true,
      purpose: ClaudeProcessPurpose.session,
      model: null,
      effort: null,
      permissionMode: null,
      fastMode: false,
      allowedTools: const [],
    );
    Map<String, Object?> used(double utilization) => {
      "rate_limits_available": true,
      "rate_limits": {
        "seven_day": {"utilization": utilization, "resets_at": "2026-12-18T09:00:00Z"},
      },
    };

    final slowRead = service.read();
    while (usageRequests.isEmpty) {
      await pump();
    }
    final turn = service.refreshAfterTurn(sessionId: "11111111-1111-4111-8111-111111111111");
    while (usageRequests.length < 2) {
      await pump();
    }
    spawned.single.emitControlResponse(requestId: usageRequests[1], payload: used(50));
    await turn;
    spawned.single.emitControlResponse(requestId: usageRequests[0], payload: used(42));
    expect((await slowRead)?.usedPercent, 42);

    expect((await service.read())?.usedPercent, 50);
    expect(usageRequests, hasLength(2));
  });
}

final class _FakeClock(var DateTime current) implements ServerClock {
  @override
  DateTime now() => current;

  @override
  Future<void> delay({required Duration duration}) async {}
}
