import "package:injectable/injectable.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart" show BridgeCrashRecord, FailureReporter;

import "../foundation/bridge_crash.dart";
import "../repositories/bridge_crash_record_repository.dart";

/// Layer-3 hand-off of the bridge's crash record to the crash sweep.
///
/// Called once at desktop startup, for a crash while the desktop was not
/// running or before it attached, and after every bridge exit. One record is
/// one crash and one report.
@lazySingleton
class BridgeCrashReportService({
  required final BridgeCrashRecordRepository _repository,
  required final FailureReporter _failureReporter,
}) {
  Future<void> _queue = Future<void>.value();

  /// Reports the pending crash record, if any. Calls run one after another,
  /// so the same record is never read twice.
  Future<void> reportPendingCrash() => _queue = _queue.then((_) => _reportPendingCrash());

  Future<void> _reportPendingCrash() async {
    try {
      final BridgeCrashRecord? record = await _repository.take();
      if (record == null) return;
      await _failureReporter.recordFailure(
        error: BridgeCrash(type: record.type),
        stackTrace: StackTrace.fromString(record.frames.join("\n")),
        // Unique per record: the reporter's once-per-id rule must not merge
        // separate crashes.
        uniqueIdentifier: "bridge_crash:${record.at.toIso8601String()}",
        fatal: false,
        reason: "Bridge ${record.bridgeVersion} crashed at ${record.at.toIso8601String()}",
        information: const <Object>[],
      );
    } on Object catch (error, stackTrace) {
      logw("Failed to report a bridge crash", error, stackTrace);
    }
  }
}
