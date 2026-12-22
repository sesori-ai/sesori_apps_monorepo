import "dart:io";

import "../process/process_identity.dart";
import "../process/signal_result.dart";

enum ProcessSpawnOutcome() {
  succeeded,
  failed,
}

/// Whether a process spawned through [HostProcessService.spawn] may outlive
/// the bridge.
sealed class const ProcessLifetime() {
  const factory endsWithBridge({required Set<String> sharedHelperArguments}) = ProcessEndsWithBridge;

  const factory mayOutliveBridge() = ProcessMayOutliveBridge;
}

/// The process should end with the bridge. On Windows the host starts it
/// inside a kill-on-close job object, so it and its descendants end with the
/// bridge, crash included, unless a descendant explicitly breaks away with
/// `CREATE_BREAKAWAY_FROM_JOB`. If that start fails, the host logs it, starts
/// the process normally and binds it right after; anything the process started
/// before the bind, and the process itself when the bind fails too, stays
/// outside the job. Other hosts bind nothing; they record the process until it
/// exits, and when the bridge dies without stopping it, the next bridge start
/// ends it with its descendants. Signalling a running process
/// spawned this way also signals the descendants it has at that moment,
/// including detached ones. When that snapshot fails, only the process itself
/// is signalled.
///
/// [sharedHelperArguments] are command-line arguments that mark a descendant
/// as a helper the process shares with others the bridge does not own, such
/// as a harness's per-user daemon. A signal skips a descendant whose
/// arguments include one of them, and everything below it: the helper manages
/// its own lifetime. On Windows a process that declares any starts outside the
/// job object, so neither it nor its descendants end when the bridge crashes,
/// and a signal force-kills it and each descendant one by one instead of
/// through `taskkill /T`.
final class const ProcessEndsWithBridge({required final Set<String> sharedHelperArguments}) extends ProcessLifetime;

/// The process, or something it starts, may keep running after the bridge
/// exits. Short commands use this: `opencode service start` detaches a shared
/// service that must survive the bridge.
final class const ProcessMayOutliveBridge() extends ProcessLifetime;

/// Process management offered by the bridge to plugins.
///
/// Backed by the bridge's platform-aware process layer: identity capture
/// uses the POSIX `ps` start-time marker where available, with documented
/// Windows fallbacks (no start marker, image-name-only command lines).
abstract class HostProcessService() {
  /// Spawns a child process and captures its identity.
  ///
  /// The returned [SpawnedProcess] exposes stdio — including [SpawnedProcess.stdin],
  /// which stdio-speaking plugins (e.g. ACP agents) drive directly. The
  /// plugin owns the child: it must consume (or explicitly drain) stdout and
  /// stderr so the child cannot block on a full pipe, and it must stop the
  /// child during its own `shutdown()`.
  ///
  /// [includeParentEnvironment] explicitly chooses whether [environment] is
  /// merged over the OS parent environment or is the child's entire environment.
  /// [lifetime] declares whether the child may outlive the bridge.
  Future<SpawnedProcess> spawn({
    required String executable,
    required List<String> arguments,
    required Map<String, String>? environment,
    required String? workingDirectory,
    required bool runInShell,
    required bool includeParentEnvironment,
    required ProcessLifetime lifetime,
  });

  /// Captures the identity of the process [pid], or `null` when no such
  /// process is running.
  Future<ProcessIdentity?> inspect({required int pid});

  /// Sends the platform's graceful-stop signal to [pid] (SIGTERM on POSIX;
  /// Windows has no graceful signal and delivers a kill instead — the
  /// returned [SignalResult] records what was actually sent). A running child
  /// spawned with [ProcessLifetime.endsWithBridge] is signalled with its
  /// descendants except its shared helpers. Otherwise Windows signals the
  /// whole tree and POSIX only [pid]. The result describes [pid].
  Future<SignalResult> signalGraceful({required int pid});

  /// Forcibly kills [pid] (SIGKILL or platform equivalent), reaching the same
  /// descendants as [signalGraceful].
  Future<SignalResult> signalForce({required int pid});
}

/// A child process spawned through [HostProcessService.spawn].
abstract class SpawnedProcess() {
  /// The child's process id.
  int get pid;

  /// The child's identity, captured on a best-effort basis around spawn
  /// time. May be partial (`startMarker` null, command line approximate) —
  /// always on Windows, and on POSIX when the child exits (or the process
  /// table races) before the post-spawn inspection. Consumers must tolerate
  /// partial identities, as [ProcessIdentity.hasSameIdentityAs] does.
  ProcessIdentity get identity;

  /// The child's standard input. Drives stdio protocols (ACP agents).
  IOSink get stdin;

  /// The child's standard output. Single subscription; the plugin must
  /// listen or explicitly drain it.
  Stream<List<int>> get stdout;

  /// The child's standard error. Single subscription; the plugin must
  /// listen or explicitly drain it.
  Stream<List<int>> get stderr;

  /// Completes with the child's exit code when it exits.
  Future<int> get exitCode;
}
