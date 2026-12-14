import "dart:async";

import "package:claude_plugin/claude_plugin.dart";
import "package:test/test.dart";

import "support/claude_stream_client_test_factory.dart";
import "support/fake_claude_process.dart";
import "support/fake_sesori_mcp_access.dart";

void main() {
  test("a read that starts while a probe is running joins it", () async {
    final spawned = <FakeClaudeProcess>[];
    final usageRequests = <String>[];
    final processes = ClaudeSessionProcessRepository(
      supportsMcpAuthentication: true,
      processFactory: (spec) async {
        final process = FakeClaudeProcess();
        process.onWrite((frame) {
          if (frame["type"] != "control_request") return;
          final requestId = frame.field<String>("request_id");
          final subtype = frame.field<Map<String, Object?>>("request")["subtype"];
          if (subtype == "get_usage") {
            // Answered by the test, once the second read has started.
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
    final service = ClaudeWeeklyAllowanceService(
      processes: processes,
      generateProbeSessionId: () => "00000000-0000-4000-8000-000000000001",
      probeDirectory: "/tmp/claude-state",
    );

    final first = service.read();
    while (usageRequests.isEmpty) {
      await pump();
    }
    // The probe is resident now, and its get_usage is outstanding.
    final second = service.read();
    await pump();
    expect(usageRequests, hasLength(1));

    spawned.single.emitControlResponse(
      requestId: usageRequests.single,
      payload: {
        "rate_limits_available": true,
        "rate_limits": {
          "seven_day": {"utilization": 42.0, "resets_at": "2026-12-18T09:00:00Z"},
        },
      },
    );
    final readings = await Future.wait([first, second]);
    expect(readings.map((reading) => reading?.usedPercent), [42, 42]);

    await service.dispose();
    await processes.dispose();
    for (final process in spawned) {
      await process.close();
    }
  });
}
