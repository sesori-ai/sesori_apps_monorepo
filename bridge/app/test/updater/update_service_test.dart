import 'dart:async';
import 'dart:io';

import 'package:fake_async/fake_async.dart';
import 'package:sesori_bridge/src/runtime/bridge_runtime_runner.dart';
import 'package:sesori_bridge/src/runtime/bridge_shutdown_coordinator.dart';
import 'package:sesori_bridge/src/updater/formatters/update_message_formatter.dart';
import 'package:sesori_bridge/src/updater/formatters/update_output_formatter.dart';
import 'package:sesori_bridge/src/updater/foundation/github_rate_limit_exception.dart';
import 'package:sesori_bridge/src/updater/models/release_info.dart';
import 'package:sesori_bridge/src/updater/models/update_apply_outcome.dart';
import 'package:sesori_bridge/src/updater/models/update_cycle_outcome.dart';
import 'package:sesori_bridge/src/updater/models/update_install_result.dart';
import 'package:sesori_bridge/src/updater/models/update_resolution.dart';
import 'package:sesori_bridge/src/updater/models/update_result.dart';
import 'package:sesori_bridge/src/updater/repositories/release_repository.dart';
import 'package:sesori_bridge/src/updater/repositories/update_log_repository.dart';
import 'package:sesori_bridge/src/updater/services/update_apply_service.dart';
import 'package:sesori_bridge/src/updater/services/update_install_service.dart';
import 'package:sesori_bridge/src/updater/services/update_service.dart';
import 'package:sesori_plugin_interface/plugin_interface_testing.dart';
import 'package:sesori_plugin_interface/sesori_plugin_interface.dart' show StartAbortSignal;
import 'package:test/test.dart';

import '../helpers/log_capture.dart';

const String _managedPath = '/usr/local/bin/sesori-bridge';

class _FakeReleaseRepository() implements ReleaseRepository {
  int checkCount = 0;
  Future<ReleaseInfo?> Function()? onCheck;
  final List<String> advancedBaselines = <String>[];

  @override
  Future<ReleaseInfo?> checkForNewerRelease() async {
    checkCount++;
    if (onCheck case final check?) return await check();
    return null;
  }

  /// A user check's fresh resolution; falls back to [onCheck] when unset.
  int freshCheckCount = 0;
  Future<ReleaseInfo?> Function()? onFetch;

  @override
  Future<ReleaseInfo?> fetchNewerRelease() async {
    freshCheckCount++;
    if (onFetch ?? onCheck case final fetch?) return await fetch();
    return null;
  }

  @override
  void advanceBaselineTo({required String version}) => advancedBaselines.add(version);

  @override
  Future<UpdateResolution> resolveUpdate() => throw UnimplementedError();
}

class _FakeInstallService() implements UpdateInstallService {
  UpdateInstallResult result = const UpdateInstallStaged(stagingPath: '/tmp/staging');
  int stageCount = 0;

  /// When set, staging stays in flight until this completes.
  Completer<void>? hold;

  @override
  Future<UpdateInstallResult> stageUpdate({required ReleaseInfo release, required String installRoot}) async {
    stageCount++;
    if (hold case final hold?) await hold.future;
    return result;
  }
}

class _FakeApplyService() implements UpdateApplyService {
  final List<String> appliedVersions = <String>[];
  UpdateApplyOutcome Function(ReleaseInfo release)? onApply;

  /// When set, an apply stays in flight until this completes.
  Completer<void>? hold;

  @override
  bool supportsInSessionChaining = true;

  @override
  Future<UpdateApplyOutcome> apply({required ReleaseInfo release, required String stagingPath}) async {
    appliedVersions.add(release.version);
    if (hold case final hold?) await hold.future;
    return onApply?.call(release) ?? UpdateApplied(version: release.version, durablyRecorded: true);
  }
}

class _FakeLogRepository() implements UpdateLogRepository {
  final List<String> messages = <String>[];

  @override
  String get logPath => '/tmp/.sesori-bridge-update.log';

  @override
  Future<void> logAttemptHeader({required String fromVersion, required String toVersion}) async {}

  @override
  Future<void> log({required String message}) async => messages.add(message);
}

ReleaseInfo _release({String version = '2.0.0'}) => ReleaseInfo(
  version: version,
  assetUrl: 'https://example.com/bridge.tar.gz',
  checksumsUrl: 'https://example.com/checksums.txt',
);

void main() {
  late _FakeReleaseRepository release;
  late _FakeInstallService install;
  late _FakeApplyService apply;
  late _FakeLogRepository logs;
  late List<String> infoMessages;
  late List<String> errors;
  late BufferingStdout logOutput;

  UpdateService buildService({
    String executablePath = _managedPath,
    Map<String, String> environment = const {},
    bool isSupervised = false,
  }) {
    const plainFormatter = UpdateOutputFormatter(color: false, unicode: false);
    final service = UpdateService(
      releaseRepository: release,
      updateInstallService: install,
      updateApplyService: apply,
      logRepository: logs,
      messageFormatter: UpdateMessageFormatter(outFormatter: plainFormatter, errFormatter: plainFormatter),
      installRoot: '/tmp/install',
      executablePath: executablePath,
      managedExecutablePath: _managedPath,
      environment: environment,
      isSupervised: isSupervised,
      emitLine: (line) => (line.isError ? errors : infoMessages).add(line.text),
    );
    return service;
  }

  setUp(() {
    release = _FakeReleaseRepository();
    install = _FakeInstallService();
    apply = _FakeApplyService();
    logs = _FakeLogRepository();
    infoMessages = <String>[];
    errors = <String>[];
    logOutput = captureLogOutput();
  });

  void runStarted(UpdateService service, void Function(FakeAsync async) body) {
    fakeAsync((async) {
      service.start();
      async.flushMicrotasks();
      body(async);
      service.dispose();
      async.flushMicrotasks();
    });
  }

  test('newer release is staged and applied on the initial cycle', () {
    release.onCheck = () async => _release(version: '2.0.0');

    runStarted(buildService(), (async) {
      expect(release.checkCount, 1);
      expect(install.stageCount, 1);
      expect(apply.appliedVersions, equals(['2.0.0']));
      expect(infoMessages, isNotEmpty);
      expect(infoMessages.first, contains('2.0.0'));
      expect(errors, isEmpty);
    });
  });

  test('a successful apply advances the release baseline and keeps polling', () {
    release.onCheck = () async => _release(version: '2.0.0');

    runStarted(buildService(), (async) {
      expect(apply.appliedVersions, equals(['2.0.0']));
      // The cycle advanced the comparison baseline instead of stopping.
      expect(release.advancedBaselines, equals(['2.0.0']));
    });
  });

  test('further releases published in-session are chained without a restart', () {
    // The fake repository stands in for the real baseline advance: after a
    // version is staged, only strictly-newer releases surface on later cycles.
    final available = <String>['2.0.0', '2.1.0'];
    release.onCheck = () async => available.isEmpty ? null : _release(version: available.first);
    final service = buildService();

    fakeAsync((async) {
      service.start();
      async.flushMicrotasks();

      // Cycle 1 applies 2.0.0 and advances the baseline.
      expect(apply.appliedVersions, equals(['2.0.0']));
      expect(release.advancedBaselines, equals(['2.0.0']));
      available.removeAt(0); // 2.0.0 is no longer "newer" than the baseline.

      // Cycle 2 fires after the poll interval and applies 2.1.0 — no restart.
      async.elapse(const Duration(hours: 4));
      async.flushMicrotasks();
      expect(apply.appliedVersions, equals(['2.0.0', '2.1.0']));
      expect(release.advancedBaselines, equals(['2.0.0', '2.1.0']));

      // With nothing newer left, later cycles do not re-apply anything.
      available.removeAt(0);
      async.elapse(const Duration(hours: 4));
      async.flushMicrotasks();
      expect(apply.appliedVersions, equals(['2.0.0', '2.1.0']));

      service.dispose();
      async.flushMicrotasks();
    });
  });

  test('a not-durably-recorded apply stops polling even when chaining is supported', () {
    // The manifest bump failed, so the next launch depends on this version's
    // pending-activation record. Chaining would overwrite it — so we stop and
    // let the restart reconcile instead.
    var version = 2;
    release.onCheck = () async => _release(version: '$version.0.0');
    apply.onApply = (release) => UpdateApplied(version: release.version, durablyRecorded: false);

    runStarted(buildService(), (async) {
      expect(apply.appliedVersions, equals(['2.0.0']));
      expect(release.advancedBaselines, isEmpty);

      version = 3;
      async.elapse(const Duration(hours: 8));
      async.flushMicrotasks();
      expect(apply.appliedVersions, equals(['2.0.0']));
    });
  });

  test('when the applier cannot chain in-session, polling stops after one apply', () {
    // Windows keeps the displaced backup locked until a restart, so a second
    // in-session apply would collide with it. The updater must stop instead.
    apply.supportsInSessionChaining = false;
    var version = 2;
    release.onCheck = () async => _release(version: '$version.0.0');

    runStarted(buildService(), (async) {
      expect(apply.appliedVersions, equals(['2.0.0']));
      expect(release.advancedBaselines, isEmpty);

      // Even with a newer release available, no further cycle runs.
      version = 3;
      async.elapse(const Duration(hours: 8));
      async.flushMicrotasks();
      expect(apply.appliedVersions, equals(['2.0.0']));
    });
  });

  test('an apply failure surfaces an error and stays quiet on success output', () {
    release.onCheck = () async => _release(version: '2.0.0');
    apply.onApply = (_) => const UpdateApplyFailed(reason: 'disk full', logPath: '/tmp/.sesori-bridge-update.log');

    runStarted(buildService(), (async) {
      expect(apply.appliedVersions, equals(['2.0.0']));
      expect(errors, isNotEmpty);
      expect(errors.join('\n'), contains('disk full'));
      expect(errors.join('\n'), contains('https://sesori.com/'));
      expect(infoMessages, isEmpty);
    });
  });

  test('apply lock contention stays quiet', () {
    release.onCheck = () async => _release(version: '2.0.0');
    apply.onApply = (_) => const UpdateApplyLockBusy();

    runStarted(buildService(), (async) {
      expect(apply.appliedVersions, equals(['2.0.0']));
      expect(errors, isEmpty);
      expect(infoMessages, isEmpty);
    });
  });

  test('no newer release does not stage or apply', () {
    runStarted(buildService(), (async) {
      expect(release.checkCount, 1);
      expect(install.stageCount, 0);
      expect(apply.appliedVersions, isEmpty);
    });
  });

  test('a genuine stage failure surfaces an error and does not apply', () {
    release.onCheck = () async => _release();
    install.result = const UpdateInstallStageFailed(result: UpdateResult.checksumFailed);

    runStarted(buildService(), (async) {
      expect(apply.appliedVersions, isEmpty);
      expect(errors, isNotEmpty);
      expect(errors.join('\n'), contains('https://sesori.com/'));
      expect(logs.messages, isNotEmpty);
    });
  });

  test('a transient stage failure stays quiet', () {
    release.onCheck = () async => _release();
    install.result = const UpdateInstallStageFailed(result: UpdateResult.networkError);

    runStarted(buildService(), (async) {
      expect(apply.appliedVersions, isEmpty);
      expect(errors, isEmpty);
      expect(logOutput.text, contains('Skipping update to 2.0.0: networkError'));
    });
  });

  test('a rate limit is benign: a warning, not an error', () {
    release.onCheck = () async => throw GitHubRateLimitException(resetAt: DateTime(2030), authenticated: false);

    runStarted(buildService(), (async) {
      expect(logOutput.text, contains('GitHub API rate limit reached'));
      expect(errors, isEmpty);
      expect(install.stageCount, 0);
    });
  });

  test('dispose during the release check prevents staging and applying', () {
    late UpdateService service;
    release.onCheck = () async {
      // Tear down the subsystem while the awaited release check is in flight.
      await service.dispose();
      return _release(version: '2.0.0'); // a newer release that would otherwise apply
    };
    service = buildService();

    fakeAsync((async) {
      service.start();
      async.flushMicrotasks();

      expect(release.checkCount, 1);
      // The disposed cycle bailed before any destructive work.
      expect(install.stageCount, 0);
      expect(apply.appliedVersions, isEmpty);
    });
  });

  group('dispose', () {
    // ponytail: these drive the cycle through runNow; the background cycle runs the same apply.
    test('waits for an apply in flight to finish', () {
      release.onCheck = () async => _release(version: '2.0.0');
      final service = buildService();

      fakeAsync((async) {
        apply.hold = Completer<void>();
        // runNow drives the same cycle without the poll schedule, whose
        // cancel never completes under fakeAsync.
        unawaited(service.runNow());
        async.flushMicrotasks();
        expect(apply.appliedVersions, equals(['2.0.0']));

        var disposed = false;
        unawaited(service.dispose().then((_) => disposed = true));
        async.elapse(const Duration(seconds: 5));
        expect(disposed, isFalse);

        apply.hold?.complete();
        async.flushMicrotasks();
        expect(disposed, isTrue);
        expect(infoMessages.join('\n'), contains('2.0.0'));
      });
    });

    test('returns at once when no apply is in flight', () {
      final service = buildService();

      fakeAsync((async) {
        // runNow drives the same cycle without the poll schedule, whose
        // cancel never completes under fakeAsync.
        unawaited(service.runNow());
        async.flushMicrotasks();

        var disposed = false;
        unawaited(service.dispose().then((_) => disposed = true));
        async.flushMicrotasks();
        expect(disposed, isTrue);
      });
    });

    test('stops waiting for a stuck apply after applyShutdownWait', () {
      release.onCheck = () async => _release(version: '2.0.0');
      final service = buildService();

      fakeAsync((async) {
        apply.hold = Completer<void>();
        // runNow drives the same cycle without the poll schedule, whose
        // cancel never completes under fakeAsync.
        unawaited(service.runNow());
        async.flushMicrotasks();

        var disposed = false;
        unawaited(service.dispose().then((_) => disposed = true));
        async.elapse(UpdateService.applyShutdownWait - const Duration(milliseconds: 1));
        expect(disposed, isFalse);

        async.elapse(const Duration(milliseconds: 1));
        expect(disposed, isTrue);
        expect(logOutput.text, contains('still installing'));
      });
    });
  });

  test('a swap reached late in shutdown is never cut off by the backstop', () {
    // Every budgeted phase runs 9 of its 10s and the drain 5s, so the shared
    // phase starts at 41s. Staging finishes at 40.9s; a swap then would still
    // be running at the 50s backstop.
    release.onCheck = () async => _release(version: '2.0.0');
    final service = buildService();

    fakeAsync((async) {
      install.hold = Completer<void>();
      final exits = <int>[];
      final coordinator = BridgeShutdownCoordinator(
        startAbortSignal: StartAbortSignal.never,
        backstopExitCode: () => 1,
        emergencyDisposal: () async {},
        exitProcess: exits.add,
      );
      Future<void> slow(Duration duration) => Future<void>.delayed(duration);
      const budget = Duration(seconds: 10);
      coordinator.addPhase(
        phase: BridgeShutdownPhase.signal,
        action: () => slow(const Duration(seconds: 9)),
        budget: budget,
      );
      coordinator.addPhase(phase: BridgeShutdownPhase.drain, action: () => slow(const Duration(seconds: 5)));
      for (final phase in [
        BridgeShutdownPhase.pluginDispose,
        BridgeShutdownPhase.lifecycle,
        BridgeShutdownPhase.runtimeDispose,
      ]) {
        coordinator.addPhase(phase: phase, action: () => slow(const Duration(seconds: 9)), budget: budget);
      }
      registerUpdaterShutdown(coordinator: coordinator, dispose: service.dispose);

      unawaited(service.runNow());
      async.flushMicrotasks();
      var finished = false;
      unawaited(coordinator.shutdown().then((_) => finished = true));
      async.elapse(const Duration(milliseconds: 40900));
      apply.hold = Completer<void>();
      Timer(const Duration(milliseconds: 9300), () => apply.hold?.complete());
      install.hold?.complete();
      async.elapse(const Duration(seconds: 20));

      expect(exits, isEmpty);
      expect(finished, isTrue);
      expect(apply.appliedVersions, isEmpty);
    });
  });

  group('gating', () {
    test('CI environment disables the pipeline', () {
      runStarted(buildService(environment: const {'CI': 'true'}), (async) {
        async.elapse(const Duration(hours: 8));
        async.flushMicrotasks();
        expect(release.checkCount, 0);
      });
    });

    test('npm install disables the pipeline', () {
      runStarted(buildService(executablePath: '/tmp/node_modules/.bin/sesori-bridge'), (async) {
        expect(release.checkCount, 0);
      });
    });

    test('SESORI_NO_UPDATE disables the pipeline', () {
      runStarted(buildService(environment: const {'SESORI_NO_UPDATE': '1'}), (async) {
        expect(release.checkCount, 0);
      });
    });

    test('an unmanaged executable path disables the pipeline', () {
      runStarted(buildService(executablePath: '/somewhere/else/sesori-bridge'), (async) {
        expect(release.checkCount, 0);
      });
    });

    test('supervised mode disables the pipeline even on the managed install', () {
      runStarted(buildService(isSupervised: true), (async) {
        async.elapse(const Duration(hours: 8));
        async.flushMicrotasks();
        expect(release.checkCount, 0);
      });
    });
  });

  group('runNow', () {
    UpdateCycleOutcome? runNowIn(FakeAsync async, UpdateService service) {
      UpdateCycleOutcome? outcome;
      unawaited(service.runNow().then((value) => outcome = value));
      async.flushMicrotasks();
      return outcome;
    }

    test('applies a newer release even where background updates are disabled', () {
      release.onCheck = () async => _release(version: '2.0.0');
      final service = buildService(environment: const {'SESORI_NO_UPDATE': '1', 'CI': 'true'});

      fakeAsync((async) {
        expect(runNowIn(async, service), const UpdateCycleApplied(version: '2.0.0'));
        expect(apply.appliedVersions, equals(['2.0.0']));
        // The same bookkeeping as a background apply: the baseline advances.
        expect(release.advancedBaselines, equals(['2.0.0']));
      });
    });

    test('resolves fresh when a warm cache says up to date', () {
      release.onCheck = () async => null;
      release.onFetch = () async => _release(version: '2.0.0');
      final service = buildService();

      fakeAsync((async) {
        service.start();
        async.flushMicrotasks();
        expect(apply.appliedVersions, isEmpty);

        expect(runNowIn(async, service), const UpdateCycleApplied(version: '2.0.0'));
        expect(release.freshCheckCount, 1);
        expect(apply.appliedVersions, equals(['2.0.0']));
        service.dispose();
        async.flushMicrotasks();
      });
    });

    test('after a swap whose record write failed, runs nothing and reports the installed version', () {
      release.onCheck = () async => _release(version: '2.0.0');
      apply.onApply = (release) => UpdateApplied(version: release.version, durablyRecorded: false);
      final service = buildService();

      fakeAsync((async) {
        service.start();
        async.flushMicrotasks();
        expect(apply.appliedVersions, equals(['2.0.0']));

        expect(runNowIn(async, service), const UpdateCycleApplied(version: '2.0.0'));
        expect(runNowIn(async, service), const UpdateCycleApplied(version: '2.0.0'));
        expect(apply.appliedVersions, equals(['2.0.0']), reason: 'no second swap');
        expect(release.freshCheckCount, 0);
        expect(service.installedVersion, '2.0.0');
        service.dispose();
        async.flushMicrotasks();
      });
    });

    test('reports no newer release', () {
      fakeAsync((async) {
        expect(runNowIn(async, buildService()), const UpdateCycleNoNewerRelease());
        expect(install.stageCount, 0);
      });
    });

    test('reports a transient network error explicitly while staying off stderr', () {
      release.onCheck = () async => throw const SocketException('offline');

      fakeAsync((async) {
        final outcome = runNowIn(async, buildService());
        expect(outcome, isA<UpdateCycleTransientFailure>());
        expect(errors, isEmpty);
      });
    });

    test('reports a rate limit explicitly', () {
      release.onCheck = () async => throw GitHubRateLimitException(resetAt: DateTime(2030), authenticated: false);

      fakeAsync((async) {
        expect(
          runNowIn(async, buildService()),
          isA<UpdateCycleTransientFailure>().having((outcome) => outcome.reason, 'reason', contains('rate limit')),
        );
      });
    });

    test('reports a transient stage failure explicitly', () {
      release.onCheck = () async => _release(version: '2.0.0');
      install.result = const UpdateInstallStageFailed(result: UpdateResult.networkError);

      fakeAsync((async) {
        expect(
          runNowIn(async, buildService()),
          UpdateCycleTransientFailure(reason: UpdateResult.networkError.userFacingReason),
        );
      });
    });

    test('reports disposal mid-cycle as cancelled', () {
      late UpdateService service;
      release.onCheck = () async {
        await service.dispose();
        return _release(version: '2.0.0');
      };
      service = buildService();

      fakeAsync((async) {
        expect(runNowIn(async, service), const UpdateCycleCancelled());
        expect(apply.appliedVersions, isEmpty);
      });
    });

    test('publishes every outcome, background cycles included', () {
      release.onCheck = () async => _release(version: '2.0.0');
      final service = buildService();
      final published = <UpdateCycleOutcome>[];

      fakeAsync((async) {
        service.outcomes.listen(published.add);
        service.start();
        async.flushMicrotasks();

        expect(published, [const UpdateCycleApplied(version: '2.0.0')]);
        service.dispose();
        async.flushMicrotasks();
      });
    });

    test('reports a stage failure with its reason', () {
      release.onCheck = () async => _release(version: '2.0.0');
      install.result = const UpdateInstallStageFailed(result: UpdateResult.checksumFailed);

      fakeAsync((async) {
        expect(
          runNowIn(async, buildService()),
          UpdateCycleFailed(reason: UpdateResult.checksumFailed.userFacingReason),
        );
      });
    });

    test('reports an apply failure with its reason', () {
      release.onCheck = () async => _release(version: '2.0.0');
      apply.onApply = (_) => const UpdateApplyFailed(reason: 'disk full', logPath: '/tmp/.sesori-bridge-update.log');

      fakeAsync((async) {
        expect(runNowIn(async, buildService()), const UpdateCycleFailed(reason: 'disk full'));
      });
    });

    test('reports lock contention', () {
      release.onCheck = () async => _release(version: '2.0.0');
      apply.onApply = (_) => const UpdateApplyLockBusy();

      fakeAsync((async) {
        expect(runNowIn(async, buildService()), const UpdateCycleLockBusy());
      });
    });

    test('joins a running background cycle instead of starting another', () {
      final service = buildService();

      fakeAsync((async) {
        final releaseCheck = Completer<ReleaseInfo?>();
        release.onCheck = () => releaseCheck.future;
        service.start();
        async.flushMicrotasks();
        expect(release.checkCount, 1);

        final outcome = runNowIn(async, service);
        expect(outcome, isNull);
        expect(release.checkCount, 1);

        UpdateCycleOutcome? joined;
        unawaited(service.runNow().then((value) => joined = value));
        releaseCheck.complete(_release(version: '2.0.0'));
        async.flushMicrotasks();

        expect(joined, const UpdateCycleApplied(version: '2.0.0'));
        expect(release.checkCount, 1);
        // The background cycle installed 2.0.0, so the user check runs nothing more.
        expect(release.freshCheckCount, 0);
        expect(apply.appliedVersions, equals(['2.0.0']));
        service.dispose();
        async.flushMicrotasks();
      });
    });
  });
}
