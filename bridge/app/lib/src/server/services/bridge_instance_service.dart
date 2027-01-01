import 'package:sesori_plugin_interface/sesori_plugin_interface.dart';
import 'package:sesori_shared/sesori_shared.dart' show OtherBridgesExitCode;

import '../foundation/bridge_replace_prompt.dart';
import '../foundation/process_match.dart';
import '../foundation/terminal_prompt_decision.dart';
import '../models/bridge_startup_lock.dart';
import '../repositories/bridge_instance_repository.dart';
import '../repositories/process_repository.dart';

const Duration _bridgeShutdownWait = Duration(seconds: 5);

enum BridgeInstanceResolutionStatus() {
  allowed,
  declined,
  nonInteractive,
}

class const BridgeInstanceResolution({
  required final BridgeInstanceResolutionStatus status,
  required final List<ProcessIdentity> existingBridges,
  required final List<ProcessIdentity> terminatedBridges,
});

class BridgeInstanceService({
  required final BridgeInstanceRepository _bridgeInstanceRepository,
  required final BridgeReplacePrompt _replacePrompt,
  required final ProcessRepository _processRepository,
  required final ServerClock _clock,
}) {
  Future<BridgeInstanceResolution> enforceSingleLiveBridge({required int currentPid}) async {
    final existingBridges = await _bridgeInstanceRepository.listLiveBridgeCandidates(currentPid: currentPid);
    if (existingBridges.isEmpty) {
      return const BridgeInstanceResolution(
        status: BridgeInstanceResolutionStatus.allowed,
        existingBridges: <ProcessIdentity>[],
        terminatedBridges: <ProcessIdentity>[],
      );
    }

    final decision = await _replacePrompt.askReplaceExistingBridge(bridgeCount: existingBridges.length);
    switch (decision) {
      case TerminalPromptDecision.nonInteractive:
        return BridgeInstanceResolution(
          status: BridgeInstanceResolutionStatus.nonInteractive,
          existingBridges: existingBridges,
          terminatedBridges: const <ProcessIdentity>[],
        );
      case TerminalPromptDecision.decline:
        return BridgeInstanceResolution(
          status: BridgeInstanceResolutionStatus.declined,
          existingBridges: existingBridges,
          terminatedBridges: const <ProcessIdentity>[],
        );
      case TerminalPromptDecision.replace:
        final terminatedBridges = await terminateBridges(
          currentPid: currentPid,
          existingBridges: existingBridges,
        );
        return BridgeInstanceResolution(
          status:
              await _anyStillRuns(
                bridges: existingBridges.where((bridge) => !terminatedBridges.contains(bridge)),
                currentPid: currentPid,
              )
              ? BridgeInstanceResolutionStatus.declined
              : BridgeInstanceResolutionStatus.allowed,
          existingBridges: existingBridges,
          terminatedBridges: terminatedBridges,
        );
    }
  }

  /// Whether one of [bridges], which were asked to quit, is still the same
  /// process. Another process that got its pid meanwhile is not.
  Future<bool> _anyStillRuns({required Iterable<ProcessIdentity> bridges, required int currentPid}) async {
    if (bridges.isEmpty) return false;
    final live = await _bridgeInstanceRepository.listLiveBridgeCandidates(currentPid: currentPid);
    return bridges.any((bridge) => _containsSameIdentity(candidates: live, bridge: bridge));
  }

  Future<BridgeInstanceResolutionStatus> resolveStartupLockContention({
    required BridgeStartupLock lock,
    required ProcessMatch holder,
    required int currentPid,
  }) async {
    if (lock.bridgePid == currentPid) {
      return BridgeInstanceResolutionStatus.allowed;
    }

    final decision = await _replacePrompt.askReplaceStartingBridge(holderPid: holder.identity.pid);
    switch (decision) {
      case TerminalPromptDecision.nonInteractive:
        return BridgeInstanceResolutionStatus.nonInteractive;
      case TerminalPromptDecision.decline:
        return BridgeInstanceResolutionStatus.declined;
      case TerminalPromptDecision.replace:
        final revalidated = await _processRepository.inspectProcessMatch(pid: lock.bridgePid);
        if (revalidated == null) {
          return BridgeInstanceResolutionStatus.allowed;
        }
        if (!_matchesLockedBridge(lock: lock, match: revalidated)) {
          Log.w(
            'Startup lock holder pid ${lock.bridgePid} no longer matches the recorded Sesori bridge; treating the lock as stale without signaling.',
          );
          return BridgeInstanceResolutionStatus.allowed;
        }

        try {
          await _processRepository.sendGracefulSignal(pid: lock.bridgePid);
        } on Object catch (err, st) {
          Log.w('Failed to send graceful signal to startup lock holder pid ${lock.bridgePid}', err, st);
        }
        await _clock.delay(duration: _bridgeShutdownWait);

        final afterGraceful = await _processRepository.inspectProcessMatch(pid: lock.bridgePid);
        if (afterGraceful == null || !_matchesLockedBridge(lock: lock, match: afterGraceful)) {
          return BridgeInstanceResolutionStatus.allowed;
        }

        try {
          await _processRepository.sendForceSignal(pid: lock.bridgePid);
        } on Object catch (err, st) {
          Log.w('Failed to send force signal to startup lock holder pid ${lock.bridgePid}', err, st);
        }
        await _clock.delay(duration: const Duration(seconds: 1));

        final afterForce = await _processRepository.inspectProcessMatch(pid: lock.bridgePid);
        if (afterForce == null || !_matchesLockedBridge(lock: lock, match: afterForce)) {
          return BridgeInstanceResolutionStatus.allowed;
        }

        Log.e('Failed to kill Sesori bridge startup lock holder pid ${lock.bridgePid}');
        return BridgeInstanceResolutionStatus.declined;
    }
  }

  /// Looks for other bridges on this computer and, only with [end], ends them.
  Future<OtherBridgesExitCode> checkOtherBridges({required int currentPid, required bool end}) async {
    final before = await _bridgeInstanceRepository.listLiveBridgeCandidates(currentPid: currentPid);
    if (before.isEmpty) return OtherBridgesExitCode.none;
    if (!end) return OtherBridgesExitCode.running;

    await terminateBridges(currentPid: currentPid, existingBridges: before);
    final after = await _bridgeInstanceRepository.listLiveBridgeCandidates(currentPid: currentPid);
    if (after.isEmpty) return OtherBridgesExitCode.none;
    return before.any((bridge) => _containsSameIdentity(candidates: after, bridge: bridge))
        ? OtherBridgesExitCode.survived
        : OtherBridgesExitCode.running;
  }

  Future<List<ProcessIdentity>> terminateBridges({
    required int currentPid,
    required List<ProcessIdentity> existingBridges,
  }) async {
    if (existingBridges.isEmpty) {
      // early exit ; nothing to stop
      return existingBridges;
    }

    final terminatedBridges = <ProcessIdentity>[];

    // send graceful termination for all bridges
    try {
      await Future.wait(
        existingBridges.map((bridge) => _processRepository.sendGracefulSignal(pid: bridge.pid)),
      ).timeout(_bridgeShutdownWait);
    } catch (err, st) {
      Log.w("Failed to gracefully stop existing bridge(s)", err, st);
    }

    // Always wait for graceful shutdown, even if some signals failed.
    await _clock.delay(duration: _bridgeShutdownWait);

    final bridgesThatSurvivedGracefulShutdown = await _bridgeInstanceRepository.listLiveBridgeCandidates(
      currentPid: currentPid,
    );

    if (bridgesThatSurvivedGracefulShutdown.isEmpty) {
      // All bridges shutdown
      return existingBridges;
    }

    // some bridges did not gracefully terminate so we need to force kill them
    var forceSignalsSent = false;
    for (final bridge in existingBridges) {
      if (_containsSameIdentity(candidates: bridgesThatSurvivedGracefulShutdown, bridge: bridge)) {
        forceSignalsSent = true;
        try {
          await _processRepository.sendForceSignal(pid: bridge.pid).timeout(_bridgeShutdownWait);
        } catch (err, st) {
          Log.w("Failed to force kill existing bridge", err, st);
        }
      }
    }

    if (forceSignalsSent) {
      // A process that is just ending is no survivor.
      await _clock.delay(duration: const Duration(seconds: 1));
    }

    final bridgesThatSurvivedForcedShutdown = forceSignalsSent
        ? await _bridgeInstanceRepository.listLiveBridgeCandidates(currentPid: currentPid)
        : bridgesThatSurvivedGracefulShutdown;

    final List<ProcessIdentity> bridgesThatSurvivedAllKillAttempts = [];
    for (final bridge in existingBridges) {
      if (!_containsPid(candidates: bridgesThatSurvivedForcedShutdown, pid: bridge.pid)) {
        terminatedBridges.add(bridge);
      } else {
        bridgesThatSurvivedAllKillAttempts.add(bridge);
      }
    }

    if (bridgesThatSurvivedAllKillAttempts.isNotEmpty) {
      Log.e("Failed to kill ${bridgesThatSurvivedAllKillAttempts.length} running bridges");
    }

    return terminatedBridges;
  }

  bool _containsSameIdentity({
    required List<ProcessIdentity> candidates,
    required ProcessIdentity bridge,
  }) => candidates.any(bridge.hasSameIdentityAs);

  bool _containsPid({
    required List<ProcessIdentity> candidates,
    required int pid,
  }) {
    return candidates.any((candidate) => candidate.pid == pid);
  }

  bool _matchesLockedBridge({
    required BridgeStartupLock lock,
    required ProcessMatch match,
  }) {
    if (match.kind != ProcessMatchKind.sesoriBridge || !match.isCurrentUserProcess) {
      return false;
    }

    return lock.matchesStartMarkerOf(identity: match.identity);
  }
}
