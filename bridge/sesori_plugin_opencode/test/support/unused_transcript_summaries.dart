import "package:opencode_plugin/src/repositories/open_code_transcript_summary_repository.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

/// Summaries for tests that never ask for one: any process start fails.
OpenCodeTranscriptSummaryRepository unusedTranscriptSummaries() =>
    OpenCodeTranscriptSummaryRepository(processes: _UnusedProcesses(), executable: null, environment: const {});

class _UnusedProcesses() implements HostProcessService {
  @override
  dynamic noSuchMethod(Invocation invocation) => throw StateError("no process in this test");
}
