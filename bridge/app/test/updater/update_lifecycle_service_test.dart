import 'package:sesori_bridge/src/updater/api/update_attempt_api.dart';
import 'package:sesori_bridge/src/updater/models/update_attempt.dart';
import 'package:sesori_bridge/src/updater/models/update_cycle_outcome.dart';
import 'package:sesori_bridge/src/updater/repositories/update_attempt_repository.dart';
import 'package:sesori_bridge/src/updater/services/update_lifecycle_service.dart';
import 'package:sesori_bridge/src/updater/services/update_reconciliation_service.dart';
import 'package:sesori_bridge/src/updater/services/update_service.dart';
import 'package:sesori_bridge_foundation/sesori_bridge_foundation.dart' show SemanticVersion;
import 'package:test/test.dart';

void main() {
  test('delegates reconcile/start and cascades dispose to the update service', () async {
    final updateService = _RecordingUpdateService();
    final reconciliationService = _RecordingReconciliationService();
    final lifecycle = UpdateLifecycleService(
      updateService: updateService,
      reconciliationService: reconciliationService,
      attemptRepository: UpdateAttemptRepository(api: _FakeAttemptApi()),
      currentVersion: SemanticVersion.tryParse(value: '1.0.0'),
    );

    await lifecycle.reconcile();
    lifecycle.start();
    await lifecycle.dispose();

    expect(reconciliationService.reconcileCount, 1);
    expect(updateService.startCount, 1);
    // The single owner tears down the update service — callers never reach into
    // the underlying service to dispose it.
    expect(updateService.disposeCount, 1);
  });

  group('pendingInstallVersion', () {
    UpdateAttempt attempt({required UpdateAttemptStatus status, String toVersion = '1.1.0'}) => UpdateAttempt(
      fromVersion: '1.0.0',
      toVersion: toVersion,
      startedAt: DateTime(2026, 12, 20),
      status: status,
      reason: null,
    );

    UpdateLifecycleService lifecycleWith({String? installedVersion, UpdateAttempt? attempt, Object? readError}) =>
        UpdateLifecycleService(
          updateService: _RecordingUpdateService()..installedVersion = installedVersion,
          reconciliationService: _RecordingReconciliationService(),
          attemptRepository: UpdateAttemptRepository(
            api: _FakeAttemptApi(attempt: attempt, readError: readError),
          ),
          currentVersion: SemanticVersion.tryParse(value: '1.0.0'),
        );

    test('prefers the version this process swapped in, even without a record', () async {
      expect(await lifecycleWith(installedVersion: '1.2.0').pendingInstallVersion(), '1.2.0');
    });

    test('reads a newer pending activation from the attempt record', () async {
      final lifecycle = lifecycleWith(attempt: attempt(status: UpdateAttemptStatus.appliedPendingActivation));

      expect(await lifecycle.pendingInstallVersion(), '1.1.0');
    });

    test('ignores a record that is not a newer pending activation', () async {
      expect(await lifecycleWith().pendingInstallVersion(), isNull);
      for (final status in [UpdateAttemptStatus.inFlight, UpdateAttemptStatus.failed]) {
        expect(await lifecycleWith(attempt: attempt(status: status)).pendingInstallVersion(), isNull);
      }
      final activated = attempt(status: UpdateAttemptStatus.appliedPendingActivation, toVersion: '1.0.0');
      expect(await lifecycleWith(attempt: activated).pendingInstallVersion(), isNull);
    });

    test('treats an unreadable record as none', () async {
      expect(await lifecycleWith(readError: StateError('corrupt')).pendingInstallVersion(), isNull);
    });
  });

  test('runNow delegates to the update service', () async {
    final updateService = _RecordingUpdateService();
    final lifecycle = UpdateLifecycleService(
      updateService: updateService,
      reconciliationService: _RecordingReconciliationService(),
      attemptRepository: UpdateAttemptRepository(api: _FakeAttemptApi()),
      currentVersion: SemanticVersion.tryParse(value: '1.0.0'),
    );

    expect(await lifecycle.runNow(), const UpdateCycleNoNewerRelease());
  });
}

class _FakeAttemptApi({final UpdateAttempt? attempt, final Object? readError}) implements UpdateAttemptApi {
  @override
  Future<UpdateAttempt?> read() async {
    if (readError case final error?) throw error;
    return attempt;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _RecordingUpdateService() implements UpdateService {
  int startCount = 0;
  int disposeCount = 0;

  @override
  String? installedVersion;

  @override
  Future<UpdateCycleOutcome> runNow() async => const UpdateCycleNoNewerRelease();

  @override
  void start() => startCount++;

  @override
  Future<void> dispose() async => disposeCount++;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _RecordingReconciliationService() implements UpdateReconciliationService {
  int reconcileCount = 0;

  @override
  Future<void> reconcile() async => reconcileCount++;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
